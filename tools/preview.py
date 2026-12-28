"""Rysuje okno bez gry: uruchamia dodatek na atrapie z tests/ i sklada obraz z prawdziwych ramek.

    pip install lupa pillow numpy
    python tools/preview.py            zapisuje obrazy do docs/

Czcionka to Arial Narrow z systemu, a w miejscu ikon gry sa kolorowe pola.
"""
from itertools import groupby
import re
import sys
import zlib
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
from run import start  # noqa: E402

MEDIA, DOCS = ROOT / "BystanderAtlas" / "media", ROOT / "docs"
STRATA = ["BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG"]
LAYERS = {"BACKGROUND": 0, "BORDER": 1, "ARTWORK": 2, "OVERLAY": 3}
FONTS = ["/System/Library/Fonts/Supplemental/Arial Narrow.ttf", "C:/Windows/Fonts/ARIALN.TTF", "DejaVuSansCondensed.ttf"]


@lru_cache(None)
def font(size):
    for f in FONTS:
        try: return ImageFont.truetype(f, size)
        except OSError: pass
    return ImageFont.load_default(size)


@lru_cache(None)
def texture(name):
    if name == "Interface\\Buttons\\WHITE8X8": return np.ones((8, 8, 4))
    if "BystanderAtlas\\media\\" in name:
        return np.asarray(Image.open(MEDIA / (name.split("\\")[-1] + ".tga")).convert("RGBA"), float) / 255
    if "BystanderAtlas\\maps\\" in name:
        return np.asarray(Image.open(ROOT / "BystanderAtlas" / "maps" / (name.split("\\")[-1] + ".blp")).convert("RGBA"), float) / 255
    # ikona gry: kolorowe pole
    h = zlib.crc32(name.encode())
    a = np.ones((16, 16, 4))
    a[..., :3] = np.array([0.3 + (h >> s & 255) / 420 for s in (0, 8, 16)]) * np.linspace(1.15, 0.7, 16)[:, None, None]
    return a.clip(0, 1)


class Shot:
    def __init__(self, lua, rect, k=2, sky=((0.29, 0.34, 0.36), (0.34, 0.32, 0.25))):
        self.lua, self.k, (self.l, self.b, self.r, self.t) = lua, k, rect
        self.w, self.h = round((self.r - self.l) * k), round((self.t - self.b) * k)
        way = np.linspace(0, 1, self.h)[:, None, None]
        self.px = np.array(sky[0]) * (1 - way) + np.array(sky[1]) * way + np.zeros((self.h, self.w, 3))
        self.rect = lua.eval("RECT")
        self.frames = []
        for root in ("WorldFrame", "UIParent"): self.walk(lua.globals()[root], 1.0, 1.0)
        # jak w grze: ramki z tego samego poziomu rysuja sie warstwami na przemian, a nie jedna po drugiej
        self.frames.sort(key=lambda v: v[:3])
        for _, group in groupby(self.frames, key=lambda v: v[:2]):
            group = [v[3:] for v in group]
            for v in group: self.backdrop(*v)
            for f, alpha, scale in group:
                if f.kind == "EditBox" and f.text: self.edit(f, alpha, scale)
            parts = [(LAYERS[c.layer or "ARTWORK"], c.kind == "FontString", n, c, alpha, scale) for n, (f, alpha, scale) in enumerate(group)
                     for c in f.kids.values() if c.kind in ("Texture", "FontString") and c.shown]
            for _, words, _, c, alpha, scale in sorted(parts, key=lambda v: v[:3]):
                if words: self.text(c, alpha * c.alpha, scale)
                else: self.image(c, alpha * c.alpha)

    def walk(self, f, alpha, scale):
        if not f.shown: return
        alpha, scale = alpha * (f.alpha or 1), scale * (f.scale or 1)
        self.frames.append((STRATA.index(f.strata), f.level, len(self.frames), f, alpha, scale))
        for c in f.kids.values():
            if c.kids and c.kind not in ("Texture", "FontString"): self.walk(c, alpha, scale)

    def backdrop(self, f, alpha, scale):
        if f.bd:
            box = self.rect(f)
            if f.bdc: self.fill(box, list(f.bdc.values()), alpha)
            if f.bdb and f.bd.edgeFile:
                l, b, r, t = box
                for part in ((l, b, r, b + scale), (l, t - scale, r, t), (l, b, l + scale, t), (r - scale, b, r, t)):
                    self.fill(part, list(f.bdb.values()), alpha)

    def span(self, box):
        l, b, r, t = box
        return round((l - self.l) * self.k), round((self.t - t) * self.k), round((r - self.l) * self.k), round((self.t - b) * self.k)

    def put(self, x0, y0, a, add=False):
        h, w = a.shape[:2]
        cx, cy = max(0, -x0), max(0, -y0)
        a = a[cy:max(cy, min(h, self.h - y0)), cx:max(cx, min(w, self.w - x0))]
        if not a.size: return
        spot = self.px[y0 + cy:y0 + cy + a.shape[0], x0 + cx:x0 + cx + a.shape[1]]
        spot[:] = spot + a[..., :3] * a[..., 3:] if add else spot * (1 - a[..., 3:]) + a[..., :3] * a[..., 3:]

    def fill(self, box, color, alpha):
        x0, y0, x1, y1 = self.span(box)
        a = np.empty((max(1, y1 - y0), max(1, x1 - x0), 4))
        a[:] = [*color[:3], (color[3] if len(color) > 3 else 1) * alpha]
        self.put(x0, y0, a)

    def image(self, t, alpha):
        if t.rgba: return self.fill(self.rect(t), list(t.rgba.values()), alpha)
        if not t.tex or t.mark: return
        x0, y0, x1, y1 = self.span(self.rect(t))
        if x1 <= x0 or y1 <= y0 or x1 - x0 > 4000: return
        a = texture(t.tex)
        l, r, top, low = t.tc.values() if t.tc else (0, 1, 0, 1)
        H, W = a.shape[:2]
        im = Image.fromarray((a * 255).astype("uint8"))
        if l > r: im, l, r = im.transpose(Image.FLIP_LEFT_RIGHT), 1 - l, 1 - r
        im = im.resize((x1 - x0, y1 - y0), Image.BILINEAR, box=(l * W, top * H, max(r * W, l * W + 0.01), max(low * H, top * H + 0.01)))
        a = np.asarray(im, float) / 255
        if t.grey: a[..., :3] = (a[..., :3] * [0.3, 0.59, 0.11]).sum(-1, keepdims=True)
        if t.grad:
            way, *c = t.grad.values()
            c1, c2 = np.array(c[:4]), np.array(c[4:])
            v = np.linspace(1, 0, a.shape[0])[:, None, None] if way == "VERTICAL" else np.linspace(0, 1, a.shape[1])[None, :, None]
            a = a * (c1 * (1 - v) + c2 * v)
        elif t.vc: a = a * np.array(list(t.vc.values()))
        a[..., 3] *= alpha
        self.put(x0, y0, a.clip(0, 1), t.blend == "ADD")

    def text(self, t, alpha, scale):
        if not t.text or not len(t.pts): return
        base = tuple(t.tcol.values()) if t.tcol else (1, 1, 1)
        runs, color = [], base
        for piece in re.split(r"(\|c[0-9a-fA-F]{8}|\|r|\|T.*?\|t)", t.text):
            if piece.startswith("|c"): color = tuple(int(piece[i:i + 2], 16) / 255 for i in (4, 6, 8))
            elif piece == "|r": color = base
            elif piece.startswith("|T"): runs.append(("\u25a0", (0.85, 0.7, 0.3)))      # ikona waluty w cenie
            elif piece: runs.append((piece, color))
        f = font(max(5, round(t.font * scale * self.k)))
        l, b, r, top = self.rect(t)
        if t.w or len(t.pts) > 1:
            room, cut = (r - l) * self.k, []
            for p, c in runs:
                while p and f.getlength(p) > room + 1: p = p[:-1]
                room -= f.getlength(p)
                cut.append((p, c))
            runs = cut
        width = sum(f.getlength(p) for p, _ in runs)
        anchor = [p[1] for p in t.pts.values()][:1]
        side = "L" if "LEFT" in anchor[0] else "R" if "RIGHT" in anchor[0] else "C"
        if (t.w or len(t.pts) > 1) and t.j: side = {"LEFT": "L", "RIGHT": "R"}.get(t.j, "C")
        x = {"L": (l - self.l) * self.k, "R": (r - self.l) * self.k - width, "C": ((l + r) / 2 - self.l) * self.k - width / 2}[side]
        y = (self.t - (b + top) / 2) * self.k
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        edge = max(1, round(0.8 * self.k * scale)) * (2 if t.outline == "THICKOUTLINE" else 1) if t.outline else 0
        for p, c in runs:
            d.text((x, y), p, font=f, anchor="lm", fill=tuple(int(v * 255) for v in c) + (255,), stroke_width=edge, stroke_fill=(0, 0, 0, 255))
            x += f.getlength(p)
        cut = im.getbbox()
        if cut: self.put(cut[0], cut[1], np.asarray(im.crop(cut), float) / 255 * [1, 1, 1, alpha])

    def edit(self, e, alpha, scale):
        l, b, r, t = self.rect(e)
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        ImageDraw.Draw(im).text(((l - self.l + 5) * self.k, (self.t - (b + t) / 2) * self.k), e.text, font=font(round(e.font * scale * self.k)), anchor="lm", fill=(255, 255, 255, 255))
        cut = im.getbbox()
        if cut: self.put(cut[0], cut[1], np.asarray(im.crop(cut), float) / 255 * [1, 1, 1, alpha])

    def save(self): return Image.fromarray((self.px.clip(0, 1) * 255).astype("uint8"))


def shot(code, size=(1120, 640), k=1.4):
    lua = start()
    lua.execute(f"local ns, ui, at = NS, NS.ui, NS.at NS.db.width, NS.db.height = {size[0]}, {size[1]} NS.win:SetWidth({size[0]}) NS.win:SetHeight({size[1]}) NS.db.minimap = false NS.UpdateMinimap() NS.Toggle() step(0.1) "
                + "local function show(n) for i, x in ipairs(ns.instances) do if x.name == n then ns.SelectInstance(i) end end step(0.1) end "
                + "local function mark(l, n) for _, b in ipairs(ui.map.marks) do if b.shown and b.label:GetText() == l then n = (n or 1) - 1 if n == 0 then return b end end end end "
                + code + " step(0.6)")
    l, b, r, t = lua.eval("RECT")(lua.eval("NS.win"))
    return Shot(lua, (l - 6, b - 6, r + 6, t + 6), k).save()


IMAGES = {
    "mapa": 'ns.db.diff = "25 HC" show("Icecrown Citadel") click(mark("2")) step(0.1) for i = 2, 5, 3 do local e = ui.loot.data[i] if e.row.id then ns.ToggleWish(e.row, e.key) end end '
            'ns.char.dead = {inst = ns.db.inst, [36612] = true}',
    "dungeon": 'show("Blackrock Depths")',
    "szukaj": 'type_in(ui.search, "frostbrood") step(0.5) for _, r in ipairs(ui.found.rows) do if r.e and r.e.row.item then click(r) break end end',
    "lista": 'for _, n in ipairs({"Lord Marrowgar", "Prince Keleseth", "Illidan Stormrage", "Algalon the Observer"}) do type_in(ui.search, n) step(0.5) for _, r in ipairs(ui.found.rows) do if r.e and r.e.place then click(r) break end end '
             'step(0.1) local k = 0 for _, e in ipairs(ui.loot.data) do if e.row.item and k < 3 then k = k + 1 ns.ToggleWish(e.row, e.key) end end end click(ui.clear) step(0.5) click(ui.views[3])',
    "zestawy": 'click(ui.views[2]) step(0.1) ns.OpenTable("EMBLEMOFFROSTMENU", nil, true) step(0.1) ns.OpenTable("EmblemofFrost")',
}

if __name__ == "__main__":
    DOCS.mkdir(exist_ok=True)
    for name, code in IMAGES.items(): shot(code).save(DOCS / f"{name}.png", optimize=True)
