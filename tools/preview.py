"""Rysuje okno bez gry: uruchamia dodatek na atrapie z tests/ i sklada obraz z prawdziwych ramek.

    pip install lupa pillow numpy
    python tools/preview.py            zapisuje obrazy do docs/

Czcionka to Arial Narrow z systemu, a w miejscu ikon gry sa kolorowe pola.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
sys.path[:0] = [str(ROOT / "tests"), str(ROOT / "tools")]
from draw import Shot  # noqa: E402
from run import start  # noqa: E402


def shot(code, size=(1120, 640), k=1.4):
    lua = start()
    lua.execute(f"local ns, ui, at = NS, NS.ui, NS.at NS.db.width, NS.db.height = {size[0]}, {size[1]} NS.win:SetWidth({size[0]}) NS.win:SetHeight({size[1]}) NS.db.minimap = false NS.UpdateMinimap() NS.Toggle() step(0.1) "
                + "local function show(n) for i, x in ipairs(ns.instances) do if x.name == n then ns.SelectInstance(i) end end step(0.1) end "
                + "local function mark(l, n) for _, b in ipairs(ui.map.marks) do if b.shown and b.label:GetText() == l then n = (n or 1) - 1 if n == 0 then return b end end end end "
                + code + " step(0.6)")
    l, b, r, t = lua.eval("RECT")(lua.eval("NS.win"))
    return Shot(lua, (l - 12, b - 12, r + 12, t + 12), k).save()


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
