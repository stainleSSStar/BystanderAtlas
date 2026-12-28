"""Czyta tabele danych z plikow Lua jako tekst. Niczego nie wykonuje.

Rozumie tylko to, z czego skladaja sie pliki danych Atlasa i AtlasLoota: tabele, napisy, liczby,
laczenie napisow (..), nazwy w rodzaju BabbleBoss["X"] i proste wywolania, np. GetSpellInfo(2259).
"""
import re

TOKEN = re.compile(r"""
    (?P<skip>\s+|--\[(?P<eq>=*)\[.*?\](?P=eq)\]|--[^\n]*)
  | (?P<long>\[\[.*?\]\])
  | (?P<str>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')
  | (?P<num>0x[0-9a-fA-F]+|\d+(?:\.\d+)?)
  | (?P<name>[A-Za-z_]\w*)
  | (?P<op>\.\.\.|\.\.|==|~=|<=|>=|[-+*/%^\#<>=(){}\[\];:,.])
""", re.X | re.S)
ESC = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'"}


def unquote(s):
    return re.sub(r"\\(\d{1,3}|.)", lambda m: chr(int(m[1])) if m[1].isdigit() else ESC.get(m[1], m[1]), s[1:-1])


def tokens(text):
    out, at = [], 0
    while at < len(text):
        m = TOKEN.match(text, at)
        if not m: raise SyntaxError(f"znak {text[at]!r} w linii {text.count(chr(10), 0, at) + 1}")
        if m.lastgroup != "skip" and not m["skip"]:
            kind = "long" if m["long"] else "str" if m["str"] else "num" if m["num"] else "name" if m["name"] else "op"
            out.append((kind, m[0], at))
        at = m.end()
    return out


class Reader:
    """names: wartosci zmiennych; index(nazwa, klucz) i call(nazwa, argumenty) daja wartosci pozostalych."""
    def __init__(self, text, names=None, index=None, call=None):
        self.text, self.t, self.i = text, tokens(text), 0
        self.names, self.index, self.call = names or {}, index or (lambda n, k: k), call or (lambda n, a: None)

    def peek(self, n=0): return self.t[self.i + n][1] if self.i + n < len(self.t) else None

    def take(self, want=None):
        kind, s, at = self.t[self.i]
        if want and s != want: raise SyntaxError(f"oczekiwano {want}, jest {s} w linii {self.text.count(chr(10), 0, at) + 1}")
        self.i += 1
        return s

    def value(self):
        left = self.unit()
        while self.peek() in ("..", "or", "and", "*", "+", "-"):
            op, right = self.take(), None
            right = self.unit()
            if op == "..": left = f"{'' if left is None else left}{'' if right is None else right}"
            elif op == "or": left = left if left else right
            elif op == "and": left = right if left else left
            else: left = {"*": left * right, "+": left + right, "-": left - right}[op]
        return left

    def unit(self):
        kind, s, _ = self.t[self.i]
        if s == "{": return self.table()
        if s == "-":
            self.take()
            return -self.unit()
        if s == "(":
            self.take()
            v = self.value()
            self.take(")")
            return v
        self.take()
        if kind == "str": return unquote(s)
        if kind == "long": return s[2:-2]
        if kind == "num": return float(s) if "." in s else int(s, 0)
        if s in ("true", "false", "nil"): return {"true": True, "false": False, "nil": None}[s]
        if kind != "name": raise SyntaxError(f"nieznany zapis {s}")
        name, v = s, self.names.get(s, s)
        while self.peek() in ("[", ".", "(", ":"):
            op = self.take()
            if op == "[":
                key = self.value()
                self.take("]")
                v = self.index(name, key)
            elif op == "(":
                args = []
                while self.peek() != ")":
                    args.append(self.value())
                    if self.peek() == ",": self.take()
                self.take(")")
                v = self.call(name, args)
            else:
                name = f"{name}.{self.take()}"
                v = self.names.get(name, name)
        return v

    def table(self):
        """Tabela jako slownik; pozycje bez klucza numerowane od 1, jak w Lua."""
        self.take("{")
        out, n = {}, 0
        while self.peek() != "}":
            if self.peek() == "[" and self.t[self.i][0] == "op":
                self.take()
                key = self.value()
                self.take("]")
                self.take("=")
                out[key] = self.value()
            elif self.t[self.i][0] == "name" and self.peek(1) == "=":
                key = self.take()
                self.take("=")
                out[key] = self.value()
            else:
                n += 1
                v = self.value()
                if v is not None: out[n] = v
            if self.peek() in (",", ";"): self.take()
        self.take("}")
        return out


def assignments(text, target, **kw):
    """Wartosci przypisan  target["klucz"] = ...  oraz  target = ...  (klucz None). target moze miec kropke: db.Maps."""
    r, want = Reader(text, **kw), re.findall(r"\w+|\.", target)
    words = [t[1] for t in r.t]
    for i in range(len(words) - len(want) - 1):
        if words[i:i + len(want)] != want or i and words[i - 1] in (".", ":"): continue
        key, j = None, i + len(want)
        if words[j] == "[" and r.t[j + 1][0] == "str" and words[j + 2] == "]":
            key, j = unquote(words[j + 1]), j + 3
        if j >= len(words) or words[j] != "=": continue
        r.i = j + 1
        yield key, r.value()
