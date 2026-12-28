"""Sklada dane dodatku z pakietow Atlasa (mapy, legendy, znaczniki) i AtlasLoota 5.11.04 (loot).

    python -I tools/build.py <katalog ze zrodlami>

W katalogu maja lezec klony: Atlas-Kalimdor-and-Eastern-Kingdoms, Atlas-BurningCrusade, Atlas-WrathoftheLichKing
(github.com/AtlasMods) oraz tc = Atlas i AtlasLoot z github.com/TrinityCore/wow_335a_addons.
Pliki Lua sa tylko czytane jako tekst. Powstaja data/Loot.lua, data/Maps.lua i maps/*.blp.
"""
import json
import re
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import findmarks
from findmarks import B, K, W, read
from instances import INSTANCES
from luadata import assignments

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "BystanderAtlas"
LOOT_FILES = [f"AtlasLoot_{a}/{a.lower()}.lua" for a in ("OriginalWoW", "BurningCrusade", "WrathoftheLichKing", "WorldEvents", "Crafting")]
SPELLS = {2259: "Alchemy", 2018: "Blacksmithing", 9788: "Armorsmith", 9787: "Weaponsmith", 17041: "Master Axesmith", 17040: "Master Hammersmith",
          17039: "Master Swordsmith", 2550: "Cooking", 7411: "Enchanting", 4036: "Engineering", 20220: "Gnomish Engineering", 20219: "Gnomish Engineering",
          20221: "Goblin Engineering", 20222: "Goblin Engineering", 3273: "First Aid", 63275: "Fishing", 7620: "Fishing", 45357: "Inscription",
          25229: "Jewelcrafting", 2108: "Leatherworking", 10656: "Dragonscale Leatherworking", 10658: "Elemental Leatherworking",
          10660: "Tribal Leatherworking", 2575: "Mining", 3908: "Tailoring", 26798: "Mooncloth Tailoring", 26801: "Shadoweave Tailoring", 26797: "Spellfire Tailoring", 61177: "Northrend Inscription Research", 61288: "Minor Inscription Research"}
CLASSES = {"DRUID": "Druid", "HUNTER": "Hunter", "MAGE": "Mage", "PALADIN": "Paladin", "PRIEST": "Priest", "ROGUE": "Rogue", "SHAMAN": "Shaman",
           "WARLOCK": "Warlock", "WARRIOR": "Warrior", "DEATHKNIGHT": "Death Knight"}
# nazwa w nowej legendzie -> nazwa w starej (po uproszczeniu), gdy same sie nie spotkaja
SAME = {"c thun": "eye of c thun", "daakara": "zul jin", "vazruden the herald": "vazruden", "opera hall": "opera event", "chess event": "dust covered chest",
        "skarvald dalronn": "dalronn the controller", "tribunal of ages": "tribunal chest", "ley guardian eregos": "cache of eregos", "ick krick": "krick and ick",
        "escape from arthas": "captain s chest", "icecrown gunship battle": "gunship battle", "bug family": "vem", "twin emperors": "emperor vek lor",
        "malor the zealous": "malor s strongbox", "grand crusader dathrohan": "balnazzar", "fel steed": "felsteed"}
# loot, ktorego stara legenda nie wiaze z wierszem
LINK = {("CL_DireMaulEast", "pusillin"): "DMEPusillin", ("CL_BlackrockDepths", "ring of law"): "BRDArena"}
NAMES = {"Daakara": "Zul'jin", "Skarvold & Dalronn": "Skarvald & Dalronn"}
LEGEND = {"SLASH": " / ", "COLON": ": ", "COMMA": ", ", "L_PAREN": " (", "R_PAREN": ")", "HYPHEN": " - ", "ENTRANCE": "Entrance", "EXIT": "Exit", "CONNECTION": "Connection",
          "RARE": "Rare", "SUMMON": "Summon", "VARIES": "Varies", "WANDERS": "Wanders", "RANDOM": "Random", "OPTIONAL": "Optional", "UPPER": "Upper", "LOWER": "Lower",
          "FACTION_ALLIANCE": "Alliance", "FACTION_HORDE": "Horde", "REPUTATION": "Reputation", "INDENT": "", "HEROIC": "Heroic", **CLASSES}
KINDS = dict(BLUE="gate", WHIT="boss", GREY="npc", GREN="misc", LBLU="misc", _RED="npc", ORNG="info", PINK="npc", PURP="info", YLOW="misc")


def plain(s):
    """Nazwa do porownan: bez numeru, nawiasow, tytulu <...> i znakow."""
    s = re.sub(r"^\s*[A-Z0-9]+'?(\s*-\s*[A-Z0-9]+'?)?\)", "", s)
    s = re.sub(r"\(.*?\)|<.*?>", "", s).lower()
    return re.sub(r"[^a-z0-9]+", " ", re.sub(r"^\s*(the|lord|lady|high priest(ess)?)\s+", "", s)).strip()


def quote(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


# ---------------------------------------------------------------- AtlasLoot
class Loot:
    def __init__(self, src):
        base = src / "tc" / "AtlasLoot"
        loc = {}
        for k, v in re.findall(r'^\s*AL\["(.*?)"\]\s*=\s*"(.*?)"', read(base / "AtlasLoot/Locales/constants.en.lua"), re.M): loc[k] = v

        def index(name, key):
            if name == "AL": return loc.get(key, key)
            return CLASSES.get(key, key) if name.startswith("LOCALIZED") else key

        def call(name, args):
            if name == "GetSpellInfo": return SPELLS[args[0]]

        kw = dict(index=index, call=call, names={"ALCHEMY": "Alchemy", **{k: k.title() for k in "BLACKSMITHING ARMORSMITH WEAPONSMITH COOKING ENCHANTING ENGINEERING FISHING INSCRIPTION JEWELCRAFTING LEATHERWORKING MINING TAILORING JOURNEYMAN EXPERT ARTISAN MASTER APPRENTICE".split()},
                  "AXESMITH": "Master Axesmith", "HAMMERSMITH": "Master Hammersmith", "SWORDSMITH": "Master Swordsmith", "GNOMISH": "Gnomish Engineering", "GOBLIN": "Goblin Engineering", "FIRSTAID": "First Aid",
                  "DRAGONSCALE": "Dragonscale Leatherworking", "ELEMENTAL": "Elemental Leatherworking", "TRIBAL": "Tribal Leatherworking", "MOONCLOTH": "Mooncloth Tailoring", "SHADOWEAVE": "Shadoweave Tailoring", "SPELLFIRE": "Spellfire Tailoring"})
        self.words, self.icons = {}, {}
        for tok, value in re.findall(r'gsub\(text, "(#\w+#)", (.*?)\);', read(base / "AtlasLoot/Core/TextParsing.lua")):
            m = re.search(r"\[\"(.*?)\"\]|GetSpellInfo\((\d+)\)", value)
            icon = re.match(r'"\|T(.*?):', value)
            if icon: self.icons.setdefault(tok, icon[1].replace("\\\\", "\\"))
            elif m: self.words[tok] = index("LOCALIZED" if value.startswith("LOCALIZED") else "AL" if value.startswith("AL") else "", m[1]) if m[1] else SPELLS[int(m[2])]
        self.data = {}
        for f in sorted((base / "AtlasLoot/Menus").glob("*.lua")) + [base / f for f in LOOT_FILES]:
            for k, v in assignments(read(f), "AtlasLoot_Data", **kw):
                if k: self.data[k] = v
        self.titles = {k: v.get(1) for k, v in assignments(read(base / "AtlasLoot/TableRegister/loottables.en.lua"), "AtlasLoot_TableNames", **kw) if k}
        self.layout = next(assignments(read(base / "AtlasLoot/AtlasLayout/instances.en.lua"), "AtlasLootNewBossButtons", **kw))[1]
        subs = next(v for k, v in assignments(read(base / "AtlasLoot/DefaultFrame/DewDropDown.lua"), "AtlasLoot_DewDropDown_SubTables", **kw) if k is None)
        self.world = subs["WorldBosses"]
        self.missing = Counter()
        self.merge()

    def merge(self):
        """Strony tej samej tabeli (X1, X2, ...) sklejane w jedna; self.page: stara nazwa -> tabela."""
        self.page, self.rows = {}, {}
        prev = {t["Next"]: k for k, t in self.data.items() if t.get("Next") in self.data}
        nxt = lambda k: self.data[k].get("Next")

        def follows(a, b):
            if not a or not b: return False
            x, y = re.match(r"(.*?)(\d?)((?:25Man)?(?:HEROIC)?(?:_[AH])?)$", a), re.match(r"(.*?)(\d?)((?:25Man)?(?:HEROIC)?(?:_[AH])?)$", b)
            return x[1] == y[1] and x[3] == y[3] and (x[1] != "") and abs(int(y[2] or 1) - int(x[2] or 1)) == 1 and b in self.data

        for k in self.data:
            if follows(prev.get(k), k): continue
            chain = [k]
            while follows(chain[-1], nxt(chain[-1])) and nxt(chain[-1]) not in chain: chain.append(nxt(chain[-1]))
            for c in chain: self.page[c] = k
            self.rows[k] = [r for c in chain for r in self.table(c)]
        for k in self.data: assert k in self.page, k

    def table(self, k):
        t, last, out = self.data[k], None, []
        for i, r in sorted(((r.get(1, i), r) for i, r in t.items() if isinstance(i, int)), key=lambda v: v[0]):
            if not r.get(2) and not r.get(4): continue
            if last and (i > last + 1 or i == 16): out.append(None)         # przerwa miedzy grupami
            out.append(self.row(r))
            last = i
        return out + [None]

    def text(self, s, price=False):
        s = str(s or "").replace("=ds#e12#=", "=ds=#e12#").replace("#s19#", "Waist").replace("#n123#", "Balzaphon")     # literowki w zrodle

        def word(m):
            if m[0] in self.words: return self.words[m[0]]
            if m[0] in self.icons and price: return m[0]
            self.missing[m[0]] += 1
            return m[0].strip("#")
        s = re.sub(r"#\w+#", word, s)
        s = re.sub(r"^=(q\d|ds|ec1)=", "", s)
        s = re.sub(r"(^|[:,/(])\s*=(q\d|ds|ec1)=\s*", r"\1 ", s)
        return re.sub(r"\s*=(q\d|ds|ec1)=\s*", " - ", s).strip()

    def row(self, r):
        key, icon, name = r.get(2), r.get(3), re.sub(r"^-q(\d)-", r"=q\1=", str(r.get(4) or ""))
        q = re.match(r"=q(\d)=", name)
        key = f">{key}" if isinstance(key, str) and not re.fullmatch(r"s\d+", key) else str(key or 0)
        drop = str(r.get(7) or "")
        desc, price = r.get(5), r.get(6)
        if not price and any(t in self.icons and t not in self.words for t in re.findall(r"#\w+#", str(desc))): desc, price = "", desc      # cena wpisana w opis
        return dict(id=key, q=q[1] if q else "", name=self.text(name), desc=self.text(desc), price=self.text(price, True), drop=drop, icon=str(icon or ""))

    def sections(self, key):
        """Tabela wspolna dla calej instancji dzielona po naglowkach: [(naglowek albo None, wiersze)]."""
        out = []
        head = False
        for r in self.rows[key]:
            if r is None: head = False
            elif r["id"] == "0": out.append((r, [])); head = True
            elif head: out[-1][1].append(r)
            else: out.append((None, [r])); head = True
        return out


# ---------------------------------------------------------------- legendy i znaczniki
def legends(src):
    names = {c: "{" + c + "}" for c in KINDS} | LEGEND
    kw = dict(names=names, call=lambda n, a: a[0] if a else None)
    maps, marks = {}, {}
    for d, f in ((K, "Data-ClassicTBC.lua"), (B, "Data-ClassicTBC.lua"), (W, "Data-ClassicProgression.lua")):
        t = read(src / d / "Data" / f)
        for k, v in next(assignments(t, "db.AtlasMaps", **kw))[1].items(): maps[k] = v
        for k, v in next(assignments(t, "db.AtlasMaps_NPC_DB", **kw), (0, {}))[1].items():
            if v: marks[k] = [(str(r[1]), r[3], r[4], r[2]) for r in v.values()]
    old = next(assignments(read(src / "tc/Atlas/Atlas/AtlasMaps.lua"), "AtlasMaps", **(kw | dict(names={c: "" for c in KINDS} | {"INDENT": ""}))))[1]
    return maps, marks, old


def lines(m):
    """Wiersze legendy: { oznaczenia, tekst, rodzaj }. Wiersz bez oznaczenia nalezy do poprzedniego."""
    out = []
    for i in sorted(i for i in m if isinstance(i, int)):
        raw = str(m[i].get(1) or "")
        ref = m[i].get(2)
        col = re.match(r"\{(\w+)\}", raw)
        text = re.sub(r"\{\w+\}", "", raw).strip()
        if not text: continue
        if isinstance(ref, str) and ref.startswith("ac="):
            out.append(dict(labels=[], text=text, kind="ach", ach=int(ref[3:])))
            continue
        labs = findmarks.labels({1: {1: text}})
        g = re.match(r"[A-Z0-9]+'?(?:\s*-\s*[A-Z0-9]+'?)?\)\s*", text) if labs else None
        out.append(dict(labels=labs, ref=ref, show=g[0].strip().rstrip(")") if g else "", text=NAMES.get(text[g.end():] if g else text, text[g.end():] if g else text), kind=KINDS[col[1]] if col else "npc"))
    return [x for x in out if not (x["kind"] == "misc" and x["text"].rstrip(": ").lower() == "achievements")]


# wejscie do Caverns of Time: wspolrzedne w zrodle sa od innego obrazka, te odczytane z mapy
COT = {"A": (410, 161), "B": (133, 56), "C": (18, 146), "D": (58, 437), "E": (276, 399), "1'": (441, 160), "2'": (465, 150), "3'": (352, 137),
       "4'": (325, 288), "5'": (319, 318), "6'": (175, 265), "7'": (199, 146), "8'": (165, 206), "9'": (119, 307)}


def center(img, marks):
    """Wspolrzedne z Atlasu wskazuja lewy gorny rog okolicy numeru, a kolko ma go zakryc. Mierzymy, gdzie numery sa naprawde narysowane."""
    import numpy as np
    from PIL import Image
    a = np.asarray(Image.open(img).convert("RGB"), int)
    off = []
    for l, x, y in (m[:3] for m in marks):
        x, y = int(x), int(y)
        if not l.isdigit() or not (12 <= x < 484 and 12 <= y < 484): continue
        p = a[y - 12:y + 24, x - 12:x + 24].min(-1) > 225
        left, box = {(int(b), int(c)) for b, c in zip(*np.nonzero(p))}, []
        while left:                                     # skupiska bialych punktow wielkosci cyfry
            todo, part = [left.pop()], []
            while todo:
                b, c = todo.pop()
                part.append((b, c))
                near = {(b + i, c + j) for i in (-1, 0, 1) for j in (-1, 0, 1)} & left
                left -= near
                todo += near
            t, w = [v[0] for v in part], [v[1] for v in part]
            if 8 <= max(t) - min(t) + 1 <= 15 and 2 <= max(w) - min(w) + 1 <= 12 and len(part) > 10: box.append((min(w), min(t), max(w), max(t)))
        if len(box) != len(l): continue
        off.append(((min(b[0] for b in box) + max(b[2] for b in box)) / 2 - 12 - 4 * (len(l) - 1), (min(b[1] for b in box) + max(b[3] for b in box)) / 2 - 12))
    dx, dy = (float(np.median([o[i] for o in off])) for i in (0, 1)) if len(off) > 1 else (5, 6)
    return [(m[0], round(m[1] + dx + 4 * (len(m[0]) - 1) * m[0].isdigit()), round(m[2] + dy), *m[3:]) for m in marks], (round(dx, 1), round(dy, 1), len(off))


def dxt1(path, target):
    """Kopia BLP2 jako DXT1 (kolory bez zmian): przezroczystosci mapy nie maja, a plik jest o polowe mniejszy."""
    import numpy as np
    raw = path.read_bytes()
    assert raw[:4] == b"BLP2" and raw[8] == 2, path
    if not raw[9]: return target.write_bytes(raw)
    word = lambda at: int.from_bytes(raw[at:at + 4], "little")
    offs, sizes, body = [], [], b""
    for i in range(16):                                 # kolejne pomniejszenia
        off, size = word(20 + 4 * i), word(84 + 4 * i)
        if not size:
            offs.append(0)
            sizes.append(0)
            continue
        size = max(1, (512 >> i) // 4) ** 2 * 16
        part = raw[off:off + size].ljust(size, b"\0")   # w kilku plikach ostatni blok jest uciety
        a = np.frombuffer(part, "<u2").reshape(-1, 8)[:, 4:].copy()                     # DXT3/5: kolory w drugiej polowie bloku
        c0, c1 = a[:, 0].copy(), a[:, 1].copy()
        swap, same = c0 < c1, c0 == c1
        a[swap, 0], a[swap, 1] = c1[swap], c0[swap]
        a[swap, 2:] ^= 0x5555                           # zamiana kolorow: indeksy 0-1 i 2-3
        a[same, 2:] = 0
        offs.append(148 + 1024 + len(body))
        body += a.astype("<u2").tobytes()
        sizes.append(size // 2)
    head = raw[:8] + bytes([2, 0, 0, raw[11]]) + raw[12:20] + b"".join(v.to_bytes(4, "little") for v in offs + sizes) + bytes(1024)
    target.write_bytes(head + body)


# ---------------------------------------------------------------- calosc
def variants(loot, key):
    """Odmiany tabeli: [(nazwa, klucz Alliance, klucz Horde)]."""
    side = re.search(r"_[AH]$", key)
    base = key[:-2] if side else key
    out = []
    for suf in ("", "25Man", "HEROIC", "25ManHEROIC"):
        a, h = (base + suf + "_A", base + suf + "_H") if side else (base + suf, base + suf)
        if a in loot.page: out.append((suf, loot.page[a], loot.page[h if h in loot.page else a]))
    raid = any(s.startswith("25") for s, _, _ in out)
    lab = {"": "10" if raid else "Normal", "25Man": "25", "HEROIC": "10 HC" if raid else "Heroic", "25ManHEROIC": "25 HC"}
    return [(lab[s], a, h) for s, a, h in out]


def main(src):
    loot = Loot(src)
    maps, marks, old = legends(src)
    found = {k: v["marks"] for k, v in json.loads((ROOT / "tools/marks.json").read_text()).items()}
    imgs = {}
    for d in (K, B, W):
        for p in (src / d / "Images").glob("*.blp"): imgs[p.stem] = p
    # poprawki numeracji w legendach (na obrazku jest inaczej)
    for i, r in maps["CL_CFRTheSteamvault"].items():
        if isinstance(i, int): r[1] = r[1].replace(" 4)", " 3)").replace(" 5)", " 4)") if "Meh" not in r[1] else r[1]
    for r in maps["CL_SMCathedral"].values():
        if isinstance(r, dict) and " 3)" in str(r.get(1)): r[1] = r[1].replace(" 3)", " ")

    marks["TheNexus"] = [("1'", *m[1:]) if m[:3] == ("1", 378, 348) else m for m in marks["TheNexus"]]

    used, extra, sect, report, shift = {}, {}, {}, [], {}
    out = ["-- Wygenerowane przez tools/build.py. Mapy, legendy i znaczniki: Atlas (GPL v2+); polaczenia z lootem: AtlasLoot (GPL v2).", "local _, ns = ...", "", "ns.maps = {"]
    index = ["ns.instances = {"]
    boss = Counter()
    for name, exp, kind, sheets, zones in INSTANCES:
        level = place = ""
        done, refs = set(), []
        everyone = {SAME.get(plain(r["text"]), plain(r["text"])) for s in sheets for r in lines(maps[s.split("|")[0]])}     # wiersze wszystkich map tej instancji
        for s in sheets:
            key, okey, tab = s.split("|")
            refs.append((key, tab))
            o = old.get(okey, {})
            if not level and tab != "Wejscie": level, place = str(o.get("LevelRange", "")), str(o.get("Location", {}).get(1, ""))
            if key in done: continue
            done.add(key)
            if key in used: continue
            used[key] = name
            rows = lines(maps[key])
            # stara legenda: nazwa -> (loot, npc)
            lay, orows = loot.layout.get(okey, {}), [o[i] for i in sorted(i for i in o if isinstance(i, int))]
            info, order = {}, []
            for n, r in enumerate(orows, 1):
                t = plain(str(r.get(1, "")))
                link = lay.get(n) or ""
                npc = r.get(3) if r.get(2) == "NPC" else None
                info.setdefault(t, (link, npc))
                order.append((t, link, str(r.get(1, ""))))
            tail = [v for n, v in sorted(lay.items()) if n > len(orows) and v]
            shared = Counter(loot.page[v] for v in lay.values() if v and v in loot.page)
            split = {}
            for tk in shared:
                sec = loot.sections(tk)
                heads = {plain(h["name"]) for h, _ in sec if h}
                if shared[tk] > 1 and len(heads & everyone) > 1 and len(heads) > 2: split[tk] = sec
            taken = set()

            def table_for(link, t):
                """Klucz lootu dla wiersza: cala tabela albo jej czesc z nazwa bossa."""
                k = loot.page.get(link)
                if not k: return ""
                if k in split:
                    for h, body in split[k]:
                        if h and plain(h["name"]) == t:
                            sid = f"{k}#{h['name']}"
                            sect[sid] = (h["name"], body)
                            taken.add(sid)
                            return sid
                    return ""
                return link

            for r in rows:
                t = plain(r["text"])
                r["loot"], r["npc"] = "", None
                for t in dict.fromkeys((t, SAME.get(t, t))):
                    link, npc = info.get(t, ("", None))
                    link = link or LINK.get((key, t), "")
                    if r["loot"]: break
                    r["loot"], r["npc"] = table_for(link, t) if link else "", npc or r["npc"]
                    if link: taken.add(link)
                    for k in split: r["loot"] = r["loot"] or table_for(k, t)
                if r["kind"] == "boss" and not r["loot"]: r["kind"] = "npc"
                elif r["loot"] and r["npc"] and r["loot"] != "LunarFestival1" and (r["kind"] == "npc" or r["labels"]): r["kind"] = "boss"
                if not r["loot"] and not r["labels"] and re.search(r"(Quarter|Frostwyrm Lair)$", r["text"]): r["kind"] = "head"
                boss[r["kind"]] += 1
            names = everyone
            for t, link, full in order:
                if link and link not in taken and loot.page.get(link) not in split and t not in names and not full.startswith(("Key:", "Reputation:")): report.append(f"  loot bez wiersza {key}: {full} -> {link}")
            more = [v for v in dict.fromkeys(tail + [l for t, l, _ in order if l]) if v not in taken and loot.page.get(v) not in split]
            for k, sec in split.items():
                if tab == "Wejscie": continue
                rest = [r for h, body in sec for r in ([] if h else body)]
                for h, body in sec:
                    if h and plain(h["name"]) in everyone: continue
                    if h and body and f"{k}#{h['name']}" not in sect:
                        sid = f"{k}#{h['name']}"
                        sect[sid] = (h["name"], body)
                        more.append(sid)
                    elif h and body and sect[f"{k}#{h['name']}"][1] is not body: sect[f"{k}#{h['name']}"][1].extend(x for x in body if x not in sect[f"{k}#{h['name']}"][1])
                if rest and f"{k}#" not in sect:
                    sect[f"{k}#"] = ("Inne", rest)
                    more.append(f"{k}#")
            extra[key] = more
            mk = found.get(key) or []
            if marks.get(key):
                mk, moved = center(imgs[key], marks[key])
                shift[key] = moved
                if key == "WL_CoTEnt": mk = [(m[0], *COT[m[0]], *m[3:]) for m in mk]
            have = {l for r in rows for l in r["labels"]}
            for m in mk:
                if m[0] not in have: report.append(f"  znacznik bez legendy {key}: {m[0]} ({m[1]}, {m[2]})")
            for l in sorted(have - {m[0] for m in mk}): report.append(f"  legenda bez znacznika {key}: {l}")
            dxt1(imgs[key], OUT / "maps" / f"{key}.blp")
            out.append(f"[{quote(key)}] = {{")
            spots = []
            for m in mk:                                # numery moga sie powtarzac (Naxxramas), wtedy rozstrzyga identyfikator
                at = [i for i, r in enumerate(rows, 1) if m[0] in r["labels"]]
                if len(at) > 1: at = [i for i in at if len(m) > 3 and rows[i - 1]["ref"] == m[3]] or at
                if at: spots.append(f"{{{quote(m[0])},{m[1]},{m[2]},{at[0]}}}")
            out.append("  marks = { " + ", ".join(spots) + " },")
            for r in rows:
                f = [f"k={quote(r['kind'])}", f"t={quote(r['text'])}"]
                if r["labels"]: f.append(f"n={quote(r['show'])}")
                if r.get("npc"): f.append(f"npc={r['npc']}")
                if r.get("loot"): f.append(f"loot={quote(r['loot'])}")
                if r.get("ach"): f.append(f"ach={r['ach']}")
                out.append("  {" + ",".join(f) + "},")
            for v in more:
                title = sect[v][0] if v in sect else loot.titles.get(v) or v
                out.append(f"  {{k=\"more\",t={quote(title)},loot={quote(v)}}},")
            out.append("},")
        index.append(f"  {{ name={quote(name)}, exp={exp}, kind={quote(kind)}, level={quote(level)}, place={quote(place)}, maps={{ " + ", ".join(f"{{{quote(k)},{quote(t)}}}" for k, t in refs) + " }, zones={ " + ", ".join(quote(z) for z in zones) + " } },")
    out += ["}", ""] + index + ["}", ""]
    (OUT / "data/Maps.lua").write_text("\n".join(out))
    write_loot(loot, sect, out)
    print("\n".join(report))
    print("przesuniecia znacznikow", shift)
    print("bossowie", dict(boss), "map", len(used), "tabel", len(loot.rows), "czesci", len(sect), "nieznane oznaczenia", dict(loot.missing))


def line(r):
    f = [r["id"], r["q"], r["name"], r["desc"], r["drop"], r["price"], r["icon"]]
    assert not any("^" in x or "\n" in x for x in f), r
    return "^".join(f).rstrip("^")


def write_loot(loot, sect, out):
    t = ["-- Wygenerowane przez tools/build.py z tabel AtlasLoot 5.11.04 (GPL v2; Hegarol, Daviesh, Lag i zespol AtlasLoot).",
         "-- Wiersz: id ^ jakosc ^ nazwa ^ opis ^ szansa ^ cena ^ ikona. id 0 = naglowek, s123 = zaklecie, >KLUCZ = inna tabela.", "local _, ns = ...", "", "ns.tables = {"]
    full = lambda title, rows: "\n".join([title] + ["" if r is None else line(r) for r in rows]).rstrip("\n")
    # dungeony WotLK maja obie trudnosci w jednej tabeli, pod naglowkami: rozdzielamy je na odmiany
    modes = {}
    for k in list(loot.rows):
        parts, now = {"Normal Mode": [], "Heroic Mode": []}, "Normal Mode"
        heads = {r["name"] for r in loot.rows[k] if r and r["id"] == "0"}
        if "Heroic Mode" not in heads or heads - set(parts) or k + "HEROIC" in loot.data: continue
        for r in loot.rows[k]:
            if r and r["id"] == "0": now = r["name"]
            else: parts[now].append(r)
        if not any(parts["Normal Mode"]) or not any(parts["Heroic Mode"]): continue
        loot.rows[k], loot.rows[k + "~H"], modes[k] = parts["Normal Mode"], parts["Heroic Mode"], True
        loot.titles[k + "~H"] = loot.titles.get(k) or k
    for r in (r for rows in loot.rows.values() for r in rows if r and r["id"] == ">"): r["id"] = "0"      # odnosnik donikad to naglowek
    for k, rows in loot.rows.items(): t.append(f"[{quote(k)}] = {quote(full(loot.titles.get(k) or k, rows))},")
    for k, (title, rows) in sect.items(): t.append(f"[{quote(k)}] = {quote(full(title, rows))},")
    t += ["}", "", "-- strona -> tabela, w ktorej sie teraz znajduje", "ns.pages = {"]
    t += [f"[{quote(k)}]={quote(v)}," for k, v in loot.page.items() if k != v]
    t += ["}", "", "-- odmiany tabeli: nazwa, tabela Alliance, tabela Horde", "ns.variants = {"]
    for k in modes: t.append(f'[{quote(k)}] = {{ {{"Normal",{quote(k)},{quote(k)}}}, {{"Heroic",{quote(k + "~H")},{quote(k + "~H")}}} }},')
    for k in loot.data:
        base = re.sub(r"(25Man)?(HEROIC)?(_[AH])?$", lambda m: "_A" if m[3] else "", k)
        if k != base and base in loot.data or loot.page[k] != k: continue
        v = variants(loot, base)
        if len(v) > 1 or v and v[0][1] != v[0][2]: t.append(f"[{quote(k)}] = {{ " + ", ".join("{" + ",".join(map(quote, x)) + "}" for x in v) + " },")
    t += ["}", "", "ns.worldBosses = {"]
    for i in sorted(loot.world):
        k = loot.world[i][2]
        t.append(f"  {quote(k)},")
    t += ["}", "", "ns.priceIcons = {"] + [f"[{quote(k)}]={quote(v)}," for k, v in loot.icons.items()] + ["}", ""]
    (OUT / "data/Loot.lua").write_text("\n".join(t))


if __name__ == "__main__": main(Path(sys.argv[1]))
