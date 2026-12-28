"""Szuka numerow wrysowanych w mapy, ktorych pakiety Atlasa nie opisuja wspolrzednymi.

Wzorce cyfr i liter bierze z map, ktore wspolrzedne maja. Wynik (tools/marks.json) przegladam na arkuszu.
"""
import json, re, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parent))
from luadata import assignments

K, B, W = "Atlas-Kalimdor-and-Eastern-Kingdoms", "Atlas-BurningCrusade", "Atlas-WrathoftheLichKing"
FILES = [(K, "Data-ClassicTBC.lua"), (B, "Data-ClassicTBC.lua"), (W, "Data-ClassicProgression.lua")]
COL = {c: "" for c in "BLUE GREN GREY LBLU _RED ORNG PINK PURP WHIT YLOW INDENT".split()}
KW = dict(names=COL, call=lambda n, a: a[0] if a else None)


# Poprawki po obejrzeniu arkuszy: "x,y" -> oznaczenie (puste = usun); klucz "=" podaje caly zestaw od nowa.
FIX = {
    "CL_BlackrockSpireLower": {"484,348": "E", "476,206": "E", "26,328": "18", "234,143": "C"},
    "CL_BlackrockSpireUpper": {"384,412": "E"},
    "CL_Gnomeregan": {"368,184": "", "177,236": ""},
    "CL_GnomereganEnt": {"377,404": ""},
    "CL_Stratholme": {"104,367": "7", "79,454": "11", "294,107": "18", "470,214": "15", "257,296": "3", "405,326": "4'", "250,373": "5'", "327,330": "3", "331,218": "16"},
    "CL_ShadowfangKeep": {"110,332": ""},
    "CL_ScarletMonasteryEnt": {"368,178": "C", "366,288": "E"},
    "CL_DireMaulEast": {"=": "A44,282 B70,434 C462,320 D90,198 1:68,270 2:359,293 3:202,316 4:119,346 5:212,154"},
    "CL_DireMaulNorth": {"=": "A386,406 1:376,334 2:334,296 3:251,340 4:108,252 5:137,232 6:138,128"},
    "CL_DireMaulWest": {"=": "A336,118 A488,242 A488,302 B317,198 B317,313 B148,215 B145,350 B418,277 1:350,256 2:303,254 3:254,312 4:254,254 5:254,196 6:110,281 7:224,186 1':264,164"},
    "CL_KarazhanStart": {"=": "A146,216 B104,162 B136,348 C51,252 C83,446 D44,46 D342,284 E163,262 E428,314 F293,8 F291,139 G408,126 G410,388 H351,162 H352,422 I423,148 I426,411 1:134,178 2:148,78 3:104,178 4:100,224 5:79,226 6:56,213 7:65,322 8:92,416 9:372,366 10:416,252 11:476,320 12:247,336 13:231,288 14:224,313 15:364,492"},
    "CL_KarazhanEnd": {"=": "I218,46 J182,48 K42,229 K176,388 L193,316 M355,236 M198,410 N421,18 N426,148 O502,72 O500,210 O498,310 O491,502 16:103,90 17:78,154 18:24,166 19:27,214 20:124,396 21:297,304 22:239,160 23:402,124 24:407,86 25:429,63 26:468,408"},
    "CL_TheSunkenTemple": {"76,330": "5'", "158,377": "4'", "288,102": "C", "343,102": "C", "288,200": "C"},
    "CL_TheRuinsofAhnQiraj": {"172,352": "6", "44,477": ""},
    "CL_TheTempleofAhnQiraj": {"217,256": "6"},
    "CL_ZulFarrak": {"319,200": "7", "322,285": "9"},
    "CL_RagefireChasm": {"400,267": "1"},
    "CL_AuchindounEnt": {"498,218": "C"},
    "CL_BlackTempleTop": {"106,387": "11"},
    "CL_CoilfangReservoirEnt": {"352,303": "D"},
    "CL_CFRTheSteamvault": {"125,405": "3"},
    "HellfireCitadelEnt": {"329,138": "4'", "335,380": "4'"},
    "CL_SunwellPlateau": {"422,84": "", "202,124": ""},
    "CL_TempestKeepArcatraz": {"307,218": "1", "61,353": ""},
    "CL_TempestKeepBotanica": {"217,358": "", "377,232": "", "208,258": ""},
    "CL_TempestKeepTheEye": {"460,232": "", "476,229": "", "400,256": ""},
    "CoTBlackMorass": {"267,248": "X", "231,277": "X", "312,285": "X", "309,319": "X"},
    "CoTHyjal": {"460,232": "", "353,264": ""},
    "CoTOldHillsbrad": {"112,15": "", "49,52": "", "81,78": ""},
    "ZulAman": {"458,270": "6", "165,304": ""},
    "CL_SMLibrary": {"129,399": "1"},
    "CL_SMArmory": {"308,44": "1"},
    "CL_SMGraveyard": {"263,274": ""},
}


def fixed(k, marks):
    """Znaczniki mapy po poprawkach, kazde miejsce raz."""
    fix = FIX.get(k, {})
    if "=" in fix: return [[m[0] or m[1], int(m[2]), int(m[3])] for m in re.findall(r"(?:([A-Z])|(\d+'?):)(\d+),(\d+)", fix["="])]
    out = [list(m[:3]) for m in marks]
    for at, lab in fix.items():
        x, y = map(int, at.split(","))
        near = [m for m in out if abs(m[1] - x) < 9 and abs(m[2] - y) < 9]
        for m in near: out.remove(m)
        if near: x, y = near[0][1:]
        if lab: out.append([lab, x, y])
    seen, res = set(), []
    for m in out:
        if tuple(m) not in seen: res.append(m)
        seen.add(tuple(m))
    return res


def read(p): return p.read_bytes().decode("utf-8-sig", "replace")


def load(src):
    for d, f in FILES:
        t = read(src / d / "Data" / f)
        maps = next(assignments(t, "db.AtlasMaps", **KW))[1]
        npc = next(assignments(t, "db.AtlasMaps_NPC_DB", **KW), (0, {}))[1]
        for k, m in maps.items():
            img = next((src / x / "Images" / f"{k}.blp" for x in (d, K, B, W) if (src / x / "Images" / f"{k}.blp").exists()), None)
            yield k, m, npc.get(k), img


def labels(m):
    """Oznaczenia z legendy: 1) A) 1') oraz zakresy B-C)."""
    out = []
    for i, r in sorted((i, r) for i, r in m.items() if isinstance(i, int)):
        g = re.match(r"\s*([A-Z]|\d+)('?)(?:\s*-\s*([A-Z]|\d+)'?)?\)", str(r.get(1, "")))
        if not g: continue
        a, q, b = g[1], g[2], g[3]
        if not b: out.append(a + q)
        elif a.isdigit(): out += [f"{n}{q}" for n in range(int(a), int(b) + 1)]
        else: out += [chr(n) + q for n in range(ord(a), ord(b) + 1)]
    return out


def masks(path, t=170):
    a = np.array(Image.open(path).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lo, hi = a.min(2), a.max(2)
    return {"w": (lo > t) & (hi - lo < 34), "b": (b > t - 20) & (b - r > 80) & (abs(r - g) < 30), "g": (g > t - 40) & (g - b > 70) & (g - r > 50)}


def parts(m):
    """Spojne kawalki maski: (x0, y0, x1, y1, piksele)."""
    seen, out = np.zeros_like(m), []
    for y, x in zip(*np.nonzero(m)):
        if seen[y, x]: continue
        stack, px = [(y, x)], []
        seen[y, x] = True
        while stack and len(px) < 400:
            j, i = stack.pop()
            px.append((j, i))
            for dj in (-1, 0, 1):
                for di in (-1, 0, 1):
                    u, v = j + dj, i + di
                    if 0 <= u < 512 and 0 <= v < 512 and m[u, v] and not seen[u, v]:
                        seen[u, v] = True
                        stack.append((u, v))
        ys, xs = [p[0] for p in px], [p[1] for p in px]
        out.append((min(xs), min(ys), max(xs) + 1, max(ys) + 1, len(px)))
    return out


def shape(m, box):
    x0, y0, x1, y1 = box[:4]
    im = Image.fromarray((m[y0:y1, x0:x1] * 255).astype("uint8")).resize((10, 14), Image.BILINEAR)
    return np.append(np.array(im).astype(float).ravel() / 255, [(x1 - x0) / (y1 - y0) * 4] * 6)


def glyphs(ms):
    for c, m in ms.items():
        for p in parts(m):
            w, h = p[2] - p[0], p[3] - p[1]
            if 7 <= h <= 14 and w <= 12 and p[4] >= 8: yield c, p
            elif 7 <= h <= 14 and 12 < w <= 19:                  # dwie sklejone cyfry: ciecie w najwezszym miejscu
                cols = m[p[1]:p[3], p[0] + 3:p[2] - 3].sum(0)
                cut = p[0] + 3 + int(cols.argmin())
                if cols.min() <= 3:
                    yield c, (p[0], p[1], cut, p[3], p[4])
                    yield c, (cut, p[1], p[2], p[3], p[4])


def rank(f, want):
    """Lepszy odczyt: zgodny z legenda, dluzszy, blizszy wzorcowi."""
    return (f[0] in want, len(f[0]), -f[3])


def words(ms, ocr, want):
    found = []
    for c in "wbg":
        gl = sorted((p for q, p in glyphs({c: ms[c]})), key=lambda p: p[0])
        gl = [g for g in ((p, *ocr(c, shape(ms[c], p))) for p in gl) if g[2] < 30]
        used = set()
        for i, (p, ch, d) in enumerate(gl):
            if i in used: continue
            word, box, worst = ch, list(p[:4]), d
            for j in range(i + 1, len(gl)):
                q, ch2, d2 = gl[j]
                if j not in used and c != "b" and -2 <= q[0] - box[2] <= 5 and abs(q[1] - box[1]) <= 2 and word + ch2 in want:
                    word, worst = word + ch2, max(worst, d2)
                    box = [box[0], min(box[1], q[1]), q[2], max(box[3], q[3])]
                    used.add(j)
            found.append((word + ("'" if c == "g" else ""), round((box[0] + box[2]) / 2), round((box[1] + box[3]) / 2), round(worst, 1)))
    return found


def main(src, out):
    entries = [e for e in load(src) if e[3]]
    bank = []                                                   # (kolor, znak, ksztalt)
    for k, m, npc, img in entries:
        if not npc: continue
        ms = masks(img)
        gl = list(glyphs(ms))
        for r in npc.values():
            lab, x, y = str(r[1]), r[3], r[4]
            c = "g" if "'" in lab else "b" if lab.isalpha() else "w"
            near = sorted((p for q, p in gl if q == c and abs((p[0] + p[2]) / 2 - x) < 11 and abs((p[1] + p[3]) / 2 - y) < 7), key=lambda p: p[0])
            t = lab.strip("'")
            if len(near) == len(t):
                for ch, p in zip(t, near): bank.append((c, ch, shape(ms[c], p), k))
    print("wzorcow:", len(bank))
    arr = {c: ([b[1] for b in bank if b[0] == c], np.array([b[2] for b in bank if b[0] == c])) for c in "wbg"}

    def ocr(c, s):
        ch, v = arr[c]
        d = ((v - s) ** 2).sum(1)
        i = int(d.argmin())
        return ch[i], float(d[i])

    result = {}
    for k, m, npc, img in entries:
        if npc: continue
        want, found = labels(m), []
        for t in (170, 195, 215, 145):
            for f in words(masks(img, t), ocr, want):
                same = [g for g in found if abs(g[1] - f[1]) < 9 and abs(g[2] - f[2]) < 7]
                if not same: found.append(f)
                elif all(rank(f, want) > rank(g, want) for g in same): found = [g for g in found if g not in same] + [f]
        good = [f for f in found if f[0] in want]
        good = fixed(k, good)
        miss = [w for w in dict.fromkeys(want) if w not in {f[0] for f in good}]
        extra = [g for g in good if g[0] not in want]
        result[k] = dict(img=str(img), want=want, marks=good, miss=miss, extra=extra)
        dup = sorted({f[0] for f in good if sum(g[0] == f[0] for g in good) > 1})
        print(f"{k:26} legenda {len(set(want)):2} znalezione {len(good):2} brak {miss} powtorzone {dup} obce {[e[:3] for e in extra][:8]}")
    Path(out).write_text(json.dumps(result))


if __name__ == "__main__": main(Path(sys.argv[1]), sys.argv[2])
