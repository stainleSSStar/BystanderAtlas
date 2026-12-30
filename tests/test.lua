local ns, at, coll = NS, NS.at, NS.coll
local function open() if not ns.win:IsShown() then ns.Toggle() end step(0.1) end
local function same(a, b, what) if a ~= b then error((what or "") .. " jest: " .. tostring(a) .. ", mialo byc: " .. tostring(b), 2) end end
local function byName(name) for i, x in ipairs(ns.instances) do if x.name == name then return i end end error("brak instancji " .. name) end
-- wiersz widoczny na liscie; f(wpis) wybiera
local function row(list, f) for _, r in ipairs(list.rows) do if r.e and vis(r) and f(r.e) then return r end end end
local function named(list, text) return row(list, function(e) return (e.text or e.line and e.line.t or e.row and e.row.name) == text end) end
local function enter(r) r.scripts.OnEnter(r) end
local function leave(r) r.scripts.OnLeave(r) end
local function has(text) for _, t in ipairs(TIP) do if t:find(text, 1, true) then return t end end end
local function mark(label, n) for _, b in ipairs(ns.ui.map.marks) do if vis(b) and b.label:GetText() == label then n = (n or 1) - 1 if n == 0 then return b end end end end
local function show(name) ns.SelectInstance(byName(name)) step(0.1) end

--== dane: kazdy klucz prowadzi do istniejacej tabeli, a tabela sie czyta
local function good(key, from) if not ns.tables[ns.Page(key)] then error("brak tabeli " .. key .. " z " .. from) end end
local marks, bosses, withLoot = 0, 0, 0
for i, inst in ipairs(ns.instances) do
    assert(inst.exp >= 1 and inst.exp <= 3 and (inst.kind == "d" or inst.kind == "r") and #inst.maps > 0, inst.name)
    same(ns.InstanceByZone(inst.name), i, inst.name)
    local any
    for _, m in ipairs(inst.maps) do
        local lines = assert(ns.maps[m[1]], m[1])
        for _, s in ipairs(lines.marks) do
            marks = marks + 1
            assert(s[2] >= 0 and s[2] <= 512 and s[3] >= 0 and s[3] <= 512, m[1])
            local line = assert(lines[s[4]], m[1])
            assert(line.n, m[1] .. " znacznik bez numeru w legendzie " .. s[1])
        end
        for n, line in ipairs(lines) do
            assert(line.t and line.t ~= "", m[1])
            if line.loot then good(line.loot, m[1]) for _, v in ipairs(ns.Variants(line.loot)) do good(v[2], line.loot) end end
            if line.k == "boss" then bosses = bosses + 1 assert(line.loot, m[1] .. " boss bez lootu " .. line.t) any = true end
        end
    end
    assert(any, inst.name .. " nie ma bossow z lootem")
end
assert(marks > 900 and bosses > 500, marks .. " " .. bosses)
local rows, linkless = 0, 0
for key in pairs(ns.tables) do
    local t = ns.Table(key)
    assert(t.title, key)
    for _, r in ipairs(t) do
        rows = rows + 1
        assert(r.kind == "head" or r.name, key)
        if r.kind == "link" then good(r.link, key) end
        if r.kind == "item" then assert(r.item > 0 and r.q and r.q <= 7, key .. " " .. tostring(r.id)) end
        local p = ns.Price(r.price)
        assert(not p or not p:find("#", 1, true), key .. ": " .. tostring(p))
        for _, s in ipairs({ r.name or "", r.desc or "" }) do assert(not s:find("[#=]%a") and not s:find("[\128-\255]"), key .. ": " .. s) end
    end
end
assert(rows > 14000, rows)
for _, k in ipairs(ns.worldBosses) do good(k, "worldBosses") end
for from, to in pairs(ns.pages) do good(to, from) end

--== okno: otwieranie, zamykanie, Escape, minimapa, polozenie
assert(not ns.win:IsShown())
SlashCmdList.BYSTANDERATLAS("")
assert(ns.win:IsShown() and ns.shown)
-- Alt+Z albo mapa na caly ekran: gra wola OnHide, choc okno samo nie jest schowane i zaraz wroci
UIParent.shown = false ns.win.scripts.OnHide(ns.win) UIParent.shown = true
assert(ns.win:IsShown() and ns.shown, "po Alt+Z okno dalej jest otwarte")
same(UISpecialFrames[1], "BystanderAtlasFrame")
SlashCmdList.BYSTANDERATLAS("")
assert(not ns.win:IsShown() and not ns.shown)
click(ns.minimap)
assert(ns.win:IsShown())
click(ns.minimap, "RightButton")
assert(ns.menu:IsShown())
ns.menu.items[5].scripts.OnClick(ns.menu.items[5])
assert(not ns.minimap:IsShown() and ns.db.minimap == false)
ns.db.minimap = true ns.UpdateMinimap()
CX, CY = 1200, 700
ns.minimap.scripts.OnDragStart(ns.minimap) step(0.1) ns.minimap.scripts.OnDragStop(ns.minimap)
assert(ns.db.minimapAngle ~= 200)
-- przesuniecie i rozmiar przetrwaja
ns.win:ClearAllPoints() ns.win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 40, 700) ns.win:SetWidth(1000) ns.win:SetHeight(560)
ns.win.scripts.OnDragStop(ns.win)
same(ns.db.width, 1000) same(ns.db.height, 560) same(ns.db.pos.x, 40)
SlashCmdList.BYSTANDERATLAS("reset")
same(ns.db.width, 1120) same(ns.db.pos, nil)
SlashCmdList.BYSTANDERATLAS("?")
assert(CHAT[#CHAT]:find("/batlas", 1, true))

--== uklad: nic nie wychodzi poza okno ani na siebie nie nachodzi
for _, size in ipairs({ { 1120, 640 }, { 860, 480 }, { 1340, 740 } }) do
    ns.db.width, ns.db.height = size[1], size[2]
    ns.ResetWindow() ns.win:SetWidth(size[1]) ns.win:SetHeight(size[2])
    for _, split in ipairs({ 0.3, 0.58, 0.72 }) do
        ns.db.split = split
        for i in ipairs(ns.instances) do
            ns.SelectInstance(i)
            if not ns.win:IsShown() then ns.Toggle() end
            for m in ipairs(ns.instances[i].maps) do
                ns.SelectMap(m) ns.Refresh()
                local L, B, R, T = RECT(ns.win)
                local ui = ns.ui
                for _, f in ipairs({ ui.map, ui.legend, ui.loot, ui.left, ui.split }) do
                    local l, b, r, t = RECT(f)
                    assert(l >= L and b >= B + 20 and r <= R + 0.01 and t <= T - 22, ns.instances[i].name .. " poza oknem")
                end
                local _, _, mr = RECT(ui.map) local ll, lb = RECT(ui.legend) local _, _, _, tt = RECT(ui.loot)
                assert(mr < ll and tt < lb, "mapa, legenda i loot nachodza na siebie")
                assert(ui.loot:GetHeight() >= 90, "za malo miejsca na loot")
                same(select(3, RECT(ui.views[3])) < RECT(ui.here), true, "gorny pasek nachodzi na siebie")
                for _, r in ipairs(ui.legend.rows) do if r.e and vis(r) and r.num:GetText() ~= "" and r.e.line then assert(RECT(r.label) >= select(3, RECT(r.num)) - 0.01, "numer na nazwie: " .. r.e.line.t) end end
                local x = RECT(ui.map)
                for _, b in ipairs(ui.maps) do if vis(b) then assert(RECT(b) >= x - 1, ns.instances[i].name .. ": zakladki map za szerokie") end end
                for _, b in ipairs(ui.map.marks) do if vis(b) then
                    local bl, bb, br, bt = RECT(b) local ml, mb, mr2, mt = RECT(ui.map)
                    assert(bl > ml - 14 and br < mr2 + 14 and bb > mb - 14 and bt < mt + 14, "znacznik poza mapa")
                end end
            end
        end
    end
end

--== mapa: znacznik wybiera bossa i jego loot, legenda i mapa podswietlaja sie razem
open() show("Utgarde Keep")
same(ns.ui.map.image:GetTexture(), "Interface\\AddOns\\BystanderAtlas\\maps\\UtgardeKeep")
same(ns.maps.UtgardeKeep[at.line].t, "Prince Keleseth")
click(mark("2")) step(0.1)
same(ns.maps.UtgardeKeep[at.line].t, "Skarvald & Dalronn") same(ns.ui.title:GetText(), "Skarvald & Dalronn")
assert(row(ns.ui.loot, function(e) return e.row.item end))
click(named(ns.ui.legend, "Ingvar the Plunderer")) step(0.1)
same(ns.maps.UtgardeKeep[at.line].t, "Ingvar the Plunderer")
-- kursor na legendzie rozjasnia znacznik, zejscie gasi
local r = named(ns.ui.legend, "Prince Keleseth")
enter(r) step(0.1) same(at.over, 5) same(mark("1").ring.vc[2], 1)
leave(r) step(0.1) same(at.over, nil)
enter(mark("1")) assert(has("Prince Keleseth") and has("Klik: loot")) step(0.1) leave(mark("1"))
-- dwa wejscia z ta sama litera
click(mark("B", 2)) step(0.1) same(ns.maps.UtgardeKeep[at.line].n, "B-C") same(#ns.ui.loot.data, 0) assert(ns.ui.empty:IsShown())
-- bez znacznikow wejsc
ns.db.all = false ns.dirty = true step(0.1)
assert(not mark("A") and mark("1"))

--== numery powtarzajace sie na jednej mapie prowadza do wlasciwych bossow
open() show("Naxxramas")
local seen = {}
for n = 1, 5 do local b = mark("1", n) if b then click(b) step(0.1) seen[ns.maps.Naxxramas[at.line].t] = true end end
for _, n in ipairs({ "Patchwerk", "Anub'Rekhan", "Instructor Razuvious", "Noth the Plaguebringer", "Sapphiron" }) do assert(seen[n], n) end
-- czterech jezdzcow: skrzynia pod znacznikiem 3
for n = 1, 4 do local b = mark("3", n) if b then click(b) step(0.1) seen[ns.ui.loot.key] = true end end
assert(seen["Naxx80FourHorsemen"])

--== odmiany: 10, 25, heroic i frakcje; wybor zostaje przy zmianie bossa
open() show("Icecrown Citadel")
local function diffs() local t = {} for _, b in ipairs(ns.ui.diffs) do if vis(b) then t[#t + 1] = b.value end end return table.concat(t, ",") end
same(diffs(), "10,25,10 HC,25 HC")
local first = ns.ui.loot.key
click(ns.ui.diffs[4]) step(0.1)
assert(ns.ui.loot.key ~= first) same(ns.db.diff, "25 HC") assert(ns.ui.diffs[4].lit)
click(mark("2")) step(0.1)
assert(ns.ui.loot.key:find("25ManHEROIC"), ns.ui.loot.key)
show("Utgarde Keep") same(diffs(), "Normal,Heroic") same(ns.db.diff, "25 HC")
show("Naxxramas") assert(ns.ui.loot.key:find("25Man"), ns.ui.loot.key)
show("Trial of the Crusader")
local ally = ns.ui.loot.key HORDE = true ns.dirty = true step(0.1)
assert(ns.ui.loot.key ~= ally, "loot TotC zalezy od frakcji")

--== lewa lista: dodatki, zaznaczenie, mapy instancji
open()
click(ns.ui.exps[1]) step(0.1)
local r = named(ns.ui.left, "Blackfathom Deeps") click(r) step(0.1)
same(ns.instances[ns.db.inst].name, "Blackfathom Deeps")
click(ns.ui.maps[2]) step(0.1) same(at.map, 2) same(ns.ui.map.map, "CL_BlackfathomDeepsB")
enter(r) assert(has("Poziom")) leave(r)
click(ns.ui.exps[3]) step(0.1)
same(ns.instances[ns.db.inst].name, "Blackfathom Deeps") assert(named(ns.ui.left, "Icecrown Citadel") or #ns.ui.left.data > 20)

--== opis przedmiotu: nieznany gra pobiera z serwera, a okno samo pokazuje pelny
open() show("Utgarde Keep")
local r = row(ns.ui.loot, function(e) return e.row.item end)
local id = r.e.row.item
enter(r)
assert(has("Pobieram opis")) same(ASKED[#ASKED], id)
step(0.7)
same(TIP[1]:match("item:(%d+)"), tostring(id)) assert(has("Prince Keleseth - Utgarde Keep"))
-- Shift nad przedmiotem: porownanie
SHIFT = true step(0.1) assert(COMPARED > 0) SHIFT = false
leave(r)
-- zjazd z wiersza przerywa czekanie
local r2 = row(ns.ui.loot, function(e) return e.row.item and not KNOWN[e.row.item] end)
enter(r2) leave(r2) step(1) assert(not GameTooltip.on)

--== klikniecia przedmiotu: link, przymierzanie, lista zyczen
open() show("Utgarde Keep")
local r = row(ns.ui.loot, function(e) return e.row.item end)
local id = r.e.row.item
SHIFT = true click(r) SHIFT = false same(#INSERTED, 0) step(1) same(#INSERTED, 1) assert(INSERTED[1]:find("item:" .. id))
CTRL = true click(r) CTRL = false same(DRESSED[1]:match("item:(%d+)"), tostring(id))
click(r, "RightButton") step(0.1)
assert(ns.Wished(id)) same(BystanderAtlasCharDB.wish[id], ns.ui.loot.key)
assert(vis(mark("1").wish)) assert(not vis(mark("3").wish))
assert(named(ns.ui.left, "Utgarde Keep").star:IsShown())
enter(mark("1")) assert(has("Chcesz: ")) leave(mark("1"))
click(ns.ui.views[3]) step(0.1)
same(#ns.ui.loot.data, 2) assert(ns.ui.loot.data[1].row.name:find("Utgarde Keep"))
assert(not ns.ui.map:IsShown() and not ns.ui.legend:IsShown())
-- z listy zyczen wracamy na mape
ns.SelectInstance(1) ns.db.view = "wish" ns.dirty = true step(0.1)
click(row(ns.ui.loot, function(e) return e.row.item end)) step(0.1)
same(ns.instances[ns.db.inst].name, "Utgarde Keep") same(ns.db.view, "maps") same(ns.ui.loot.mark, id)
click(row(ns.ui.loot, function(e) return e.row.id == id end).star) step(0.1)
assert(not ns.Wished(id)) assert(not vis(mark("1").wish))
click(ns.ui.views[3]) step(0.1) assert(ns.ui.empty:IsShown())

--== zestawy: menu, zejscie w glab, powrot, zaklecia
open() click(ns.ui.views[2]) step(0.1)
same(coll.key, "CRAFTINGMENU") assert(named(ns.ui.left, "Alchemy"))
click(named(ns.ui.loot, "Enchanting")) step(0.1) same(coll.key, "ENCHANTINGMENU")
click(named(ns.ui.loot, "Enchant Boots")) step(0.1)
local r = row(ns.ui.loot, function(e) return e.row.spell end)
enter(r) assert(TIP[1]:find("^enchant:")) leave(r)
SHIFT = true click(r) SHIFT = false assert(INSERTED[1]:find("|Henchant:"))
click(ns.ui.back) step(0.1) same(coll.key, "ENCHANTINGMENU") click(ns.ui.back) step(0.1) same(coll.key, "CRAFTINGMENU") assert(not ns.ui.back:IsShown())
for _, name in ipairs({ "Zestawy i emblematy", "PvP", "Reputacje", "Wydarzenia", "Bossowie na swiecie" }) do
    click(named(ns.ui.left, name)) step(0.1) assert(#ns.ui.loot.data > 3, name)
end
click(ns.ui.loot.rows[1]) step(0.1) assert(#ns.ui.loot.data > 3)
-- lewa lista prowadzi prosto do podmenu, a Wroc do grupy
click(named(ns.ui.left, "Zawody")) step(0.1) click(named(ns.ui.left, "Alchemy")) step(0.1) same(coll.key, "ALCHEMYMENU")
click(ns.ui.back) step(0.1) same(coll.key, "CRAFTINGMENU")
-- przedmiot z zestawu spoza instancji na liscie zyczen
click(named(ns.ui.left, "PvP")) step(0.1)

--== szukanie: instancje, bossowie i przedmioty razem z miejscem
open()
type_in(ns.ui.search, "shadowmourne") step(0.5)
assert(#ns.ui.found.data > 0 and ns.ui.found:IsShown() and not ns.ui.legend:IsShown())
type_in(ns.ui.search, "marrowgar") step(0.5)
local r = row(ns.ui.found, function(e) return e.row.kind == "place" end)
click(r) step(0.1)
same(ns.instances[ns.db.inst].name, "Icecrown Citadel") assert(ns.ui.title:GetText():find("Marrowgar"))
type_in(ns.ui.search, "BRYNTROLL") step(0.5)
local r = row(ns.ui.found, function(e) return e.row.item end)
assert(r.e.note:find("Marrowgar") or r.e.note:find("Icecrown"), r.e.note)
click(r) step(0.1) same(at.item, r.e.row.id)
local hit for _, e in ipairs(ns.ui.loot.data) do hit = hit or e.row.id == at.item end assert(hit)
type_in(ns.ui.search, "zzzzqq") step(0.5) assert(ns.ui.nothing:IsShown())
click(ns.ui.clear) step(0.5) assert(ns.ui.legend:IsShown() and not ns.ui.nothing:IsShown())
-- przedmiot spoza instancji otwiera swoja liste
type_in(ns.ui.search, "flask of the frost wyrm") step(0.5)
click(row(ns.ui.found, function(e) return e.jump end)) step(0.1)
same(ns.db.view, "sets") assert(ns.ui.loot.mark)
SlashCmdList.BYSTANDERATLAS("Kel'Thuzad") step(0.5) same(ns.db.view, "maps") assert(#ns.ui.found.data > 1)
-- jedna litera to za malo
type_in(ns.ui.search, "a") step(0.5) assert(ns.ui.legend:IsShown())

--== tylko dla mojej klasy
CLASS = "MAGE" open() show("Utgarde Keep")
local before = #ns.ui.loot.data
click(ns.ui.mine) step(0.1)
assert(#ns.ui.loot.data < before) assert(ns.ui.note:GetText():find("Ukryte"))
local function me(desc) return ns.ForMe({ item = 1, desc = desc }) end
assert(me("Head, Cloth") and not me("Head, Plate") and me("Trinket") and me("Main Hand, Sword") and not me("Two-Hand, Sword") and me("Staff") and not me("Shield"))
CLASS = "WARRIOR" assert(me("Head, Plate") and not me("Head, Cloth") and me("Two-Hand, Axe") and not me("Wand"))
CLASS = "HUNTER" assert(me("Chest, Mail") and me("Bow") and not me("Shield"))
CLASS = "DEATHKNIGHT" assert(me("Classes: Death Knight, Mage") and not me("Classes: Hunter") and not me("Shield"))

--== instancja, w ktorej stoje: mapa, trudnosc, zabici, reset
ZONE = { "Icecrown Citadel", "raid", 2, 1 } fire("PLAYER_ENTERING_WORLD")
open()
same(ns.instances[ns.db.inst].name, "Icecrown Citadel") same(ns.db.diff, "25 HC")
-- po recznej zmianie na inna instancje okno nie wraca samo
show("Naxxramas") ns.Toggle() open() same(ns.instances[ns.db.inst].name, "Naxxramas")
click(ns.ui.here) step(0.1) same(ns.instances[ns.db.inst].name, "Icecrown Citadel")
fire("COMBAT_LOG_EVENT_UNFILTERED", 1, "UNIT_DIED", nil, nil, 0, guid(36612), "Lord Marrowgar", 0) step(0.1)
assert(BystanderAtlasCharDB.dead[36612])
same(named(ns.ui.legend, "Lord Marrowgar").note:GetText(), "zabity") click(mark("2")) step(0.1) assert(mark("1").ring.vc[1] < 0.5)
fire("COMBAT_LOG_EVENT_UNFILTERED", 1, "UNIT_DIED", nil, nil, 0, guid(12345), "Szczur", 0) assert(not BystanderAtlasCharDB.dead[12345])
-- cel gracza wybiera jego wiersz
TARGET = 36612 fire("PLAYER_TARGET_CHANGED") step(0.1) assert(ns.ui.title:GetText():find("Marrowgar"))
fire("CHAT_MSG_SYSTEM", "Icecrown Citadel has been reset.") assert(not BystanderAtlasCharDB.dead[36612])
-- nowa instancja zaczyna od zera
BystanderAtlasCharDB.dead[36612] = true
ZONE = { "Utgarde Keep", "party", 2 } fire("ZONE_CHANGED_NEW_AREA") step(0.1)
same(ns.instances[ns.db.inst].name, "Utgarde Keep") same(ns.db.diff, "Heroic") assert(not BystanderAtlasCharDB.dead[36612])
ZONE = false fire("PLAYER_ENTERING_WORLD") click(ns.ui.here) assert(CHAT[#CHAT]:find("nie stoisz"))
-- opisy przedmiotow w grze wylaczone
ns.db.tip = false KNOWN[50415] = true GameTooltip:SetOwner(UIParent) GameTooltip:SetHyperlink("item:50415:0:0:0:0:0:0:0") same(#TIP, 1)
ns.db.tip = true GameTooltip:SetOwner(UIParent) GameTooltip:SetHyperlink("item:50415:0:0:0:0:0:0:0") assert(#TIP > 1, "brak zrodla w opisie")

--== osiagniecia, przewijanie list, pasek, dzielnik
open() ACH[4530] = true show("Icecrown Citadel")
local ui = ns.ui
local n = #ui.legend.data
ui.legend.scripts.OnMouseWheel(ui.legend, -1) assert(ui.legend.offset == 3)
for _ = 1, 40 do ui.legend.scripts.OnMouseWheel(ui.legend, -1) end
same(ui.legend.offset, #ui.legend.data - ui.legend:Visible())
local r = row(ui.legend, function(e) return e.line.k == "ach" end)
enter(r) assert(TIP[1]:find("^achievement:")) leave(r)
ui.legend:Scroll(0)
local bar = ui.legend.bar
CX, CY = 5, 500 bar.scripts.OnMouseDown(bar) CY = 460 step(0.1) assert(ui.legend.offset > 3) bar.scripts.OnMouseUp(bar)
local i for k, e in ipairs(ui.legend.data) do if e.line.k == "achhead" then i = k end end
ui.legend:Reveal(i) click(named(ui.legend, ui.legend.data[i].line.t)) step(0.1) same(#ui.legend.data, i) assert(#ui.legend.data < n)
CX = ns.win:GetLeft() + 600 local old = ui.map:GetWidth()
ui.split.scripts.OnMouseDown(ui.split) step(0.1) ui.split.scripts.OnMouseUp(ui.split) step(0.1) assert(ui.map:GetWidth() < old)

--== zapisane ustawienia ze starej albo uszkodzonej wersji
-- przed: BystanderAtlasDB = { inst = 999, view = "sets", diff = "25" } BystanderAtlasCharDB = { wish = { [1] = "NieMa", [50415] = "NieMa" } }
open() assert(ns.instances[ns.db.inst]) same(ns.db.view, "sets") same(ns.db.scale, 1)
click(ns.ui.views[3]) step(0.1) same(#ns.ui.loot.data, 2)
click(ns.ui.views[1]) step(0.1) assert(ns.ui.map:IsShown())
