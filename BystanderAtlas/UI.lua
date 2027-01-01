-- BystanderAtlas - okno, opcje i komendy
local _, ns = ...

local floor, max, min, ipairs, pairs = math.floor, math.max, math.min, ipairs, pairs
local MIN_W, MIN_H = 860, 480
local LEFT, PAD, TOP = 190, 6, 28       -- lewa lista, odstep, gdzie zaczyna sie tresc
local LINE = 17                         -- wiersz legendy i lewej listy
local instances, maps = ns.instances, ns.maps

local db, win, ui
local at = { map = 1, line = nil, item = nil, over = nil }     -- co ogladamy: mapa instancji, wiersz legendy, podswietlony przedmiot
local coll = { key = "CRAFTINGMENU", past = {} }               -- zestawy: otwarta tabela i poprzednie
local ach = true                                               -- osiagniecia rozwiniete
ns.at, ns.coll = at, coll

local ROOTS = {
    { "CRAFTINGMENU", "Zawody" }, { "SETMENU", "Zestawy i emblematy" }, { "PVPMENU", "PvP" }, { "REPMENU", "Reputacje" },
    { "WORLDEVENTMENU", "Wydarzenia" }, { "WORLDBOSSES", "Bossowie na swiecie" },
}
local VIEWS = { { "maps", "Mapy i bossowie" }, { "sets", "Zestawy i nagrody" }, { "wish", "Lista zyczen" } }

---------------------------------------------------------------------------
-- Nawigacja
---------------------------------------------------------------------------
local function mapKey() return instances[db.inst].maps[at.map][1] end

-- Pierwszy boss z lootem, a gdy go nie ma, nic
local function firstLine(key)
    for i, line in ipairs(maps[key]) do if line.k == "boss" and line.loot then return i end end
end

function ns.SelectMap(m)
    at.map, at.item, at.over = m, nil, nil
    at.line = firstLine(mapKey())
    ns.dirty = true
end

function ns.SelectInstance(i)
    db.inst, db.exp, db.view = i, instances[i].exp, "maps"
    ns.SelectMap(1)
end

function ns.SelectLine(n)
    at.line, at.item = n, nil
    ns.dirty = true
end

-- Klik znacznika: pierwszy wiersz grupy, ktory ma loot
local function selectMark(n)
    local _, line = ns.LineLoot(mapKey(), n)
    ns.SelectLine(line or n)
    ui.legend.wanted = at.line
end

function ns.Go(place, item)
    if db.inst ~= place.inst or at.map ~= place.map then
        db.inst, db.exp = place.inst, instances[place.inst].exp
        ns.SelectMap(place.map)
    end
    db.view = "maps"
    if place.label and place.label ~= "" then db.diff = place.label end
    at.line, at.item = place.line, item
    ui.legend.wanted, ui.left.wanted = place.line, place.inst
    ns.dirty = true
end

-- Tabela spoza instancji: zawody, zestawy, reputacje...
function ns.OpenTable(key, item, fresh)
    if fresh then coll.past = {} elseif coll.key and coll.key ~= key then coll.past[#coll.past + 1] = coll.key end
    coll.key, coll.item, db.view = key, item, "sets"
    ns.dirty = true
end

function ns.Back()
    local n = #coll.past
    if n == 0 then return end
    coll.key, coll.past[n], coll.item = coll.past[n], nil, nil
    ns.dirty = true
end

function ns.GoHere()
    local i, label = ns.Here()
    if not i then ns.Print("nie stoisz w zadnej instancji z listy.") return end
    ns.lastHere = i
    if label then db.diff = label end
    if db.inst ~= i then ns.SelectInstance(i) end
    db.view, ui.left.wanted = "maps", i
    ns.dirty = true
end

-- Cel gracza: jego wiersz w legendzie, ale tylko gdy ogladamy instancje, w ktorej stoimy
function ns.SelectNpc(id)
    if not id or ns.Here() ~= db.inst then return end
    for m, map in ipairs(instances[db.inst].maps) do
        for n, line in ipairs(maps[map[1]]) do
            if line.npc == id and line.k == "boss" then
                if at.map ~= m then ns.SelectMap(m) end
                ns.SelectLine(n)
                ui.legend.wanted = n
                return
            end
        end
    end
end

---------------------------------------------------------------------------
-- Lewa lista i legenda
---------------------------------------------------------------------------
local function createLine(r)
    r.num = ns.Text(r, 12, "CENTER")
    r.num:SetPoint("LEFT", 0, 0)
    r.num:SetWidth(28)
    r.label = ns.Text(r, 12)
    r.label:SetHeight(14)
    r.note = ns.Text(r, 11, "RIGHT")
    r.note:SetPoint("RIGHT", -4, 0)
    r.note:SetTextColor(0.5, 0.5, 0.53)
    r.star = r:CreateTexture(nil, "ARTWORK")
    r.star:SetWidth(11)
    r.star:SetHeight(11)
    r.star:SetPoint("RIGHT", -3, 0)
    r.star:SetTexture(ns.MEDIA .. "star")
    r.star:SetVertexColor(1, 0.82, 0)
end

local function setLine(r, x, text, note, star, cr, cg, cb)
    r.label:ClearAllPoints()
    r.label:SetPoint("LEFT", x, 0)
    r.label:SetPoint("RIGHT", star and -17 or -8 - (note and #note * 5.5 or 0), 0)
    r.label:SetText(text)
    r.label:SetTextColor(cr, cg, cb)
    r.note:SetText(note or "")
    if star then r.star:Show() else r.star:Hide() end
end

local function paintLeft(r, e)
    r.num:SetText("")
    if e.head then setLine(r, 6, e.text, nil, nil, 1, 0.35, 0.35)
    else setLine(r, e.child and 24 or 12, e.text, e.note, e.star, 0.9, 0.9, 0.9) end
end

local function paintLegend(r, e)
    local line = e.line
    local c = ns.LINE_COLOR[line.k] or ns.LINE_COLOR.npc
    r.num:SetText(line.n or "")
    r.num:SetTextColor(c[1], c[2], c[3])
    local wish = line.loot and ns.HasWish(line.loot)
    if line.k == "head" then setLine(r, 6, line.t, nil, nil, 1, 0.35, 0.35)
    elseif line.k == "achhead" then setLine(r, 6, line.t, ach and "zwin" or "rozwin", nil, 1, 0.35, 0.35)
    elseif line.k == "ach" then
        local ok, _, name, points, done = pcall(GetAchievementInfo, line.ach)
        local on = ok and done
        setLine(r, 12, ok and name or line.t, on and "zdobyte" or ok and points and points > 0 and points .. " pkt" or nil, nil, on and 0.45 or 0.85, on and 0.8 or 0.85, on and 0.45 or 0.85)
    elseif line.k == "more" then setLine(r, 30, line.t, nil, wish, 1, 0.82, 0)
    elseif line.k == "boss" then
        local dead = ns.IsDead(line, db.inst)
        local v = dead and 0.45 or 1
        setLine(r, 30, line.t, dead and "zabity" or nil, not dead and wish, v, v, v)
    elseif line.k == "info" then setLine(r, line.n and 30 or 6, line.t, nil, wish, c[1], c[2], c[3])
    else
        local v = line.loot and 0.95 or 0.65
        setLine(r, 30, line.t, nil, wish, v, v, v)
    end
end

local function legendEnter(row, e)
    local line = e.line
    if line.k == "ach" then
        local ok, link = pcall(GetAchievementLink, line.ach)
        if ok and link then
            GameTooltip:SetOwner(row, "ANCHOR_LEFT")
            GameTooltip:SetHyperlink(link:match("|H(.-)|h") or link)
            GameTooltip:Show()
        end
        return
    end
    if not e.i then return end
    local over = ns.Group(mapKey(), e.i)
    if over ~= at.over then at.over, ns.dirty = over, true end
end

local function legendClick(e)
    local line = e.line
    if line.k == "achhead" then ach = not ach ns.dirty = true
    elseif line.k == "ach" then
        local ok, link = pcall(GetAchievementLink, line.ach)
        if ok and link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(link) end
    elseif line.k ~= "head" then ns.SelectLine(e.i) end
end

local function leftData()
    local out = {}
    if db.view ~= "sets" then
        for _, kind in ipairs({ { "d", "Dungeony" }, { "r", "Rajdy" } }) do
            out[#out + 1] = { head = true, text = kind[2] }
            for i, inst in ipairs(instances) do
                if inst.exp == db.exp and inst.kind == kind[1] then
                    local star
                    for _, m in ipairs(inst.maps) do
                        for _, line in ipairs(maps[m[1]]) do star = star or line.k == "boss" and ns.HasWish(line.loot) end
                    end
                    out[#out + 1] = { inst = i, text = inst.name, note = not star and inst.level or nil, star = star }
                end
            end
        end
        return out
    end
    for _, root in ipairs(ROOTS) do
        out[#out + 1] = { key = root[1], text = root[2] }
        if (coll.past[1] or coll.key) == root[1] then
            for _, e in ipairs(ns.CollEntries(root[1])) do
                if e.row.kind == "link" then out[#out + 1] = { key = e.row.link, child = true, text = e.row.name, root = root[1] } end
            end
        end
    end
    return out
end

local function legendData()
    local out, list = {}, {}
    for i, line in ipairs(maps[mapKey()]) do
        if line.k == "ach" then list[#list + 1] = { line = line } else out[#out + 1] = { line = line, i = i } end
    end
    if #list > 0 then
        out[#out + 1] = { line = { k = "achhead", t = ("Osiagniecia (%d)"):format(#list) } }
        if ach then for _, e in ipairs(list) do out[#out + 1] = e end end
    end
    return out
end

---------------------------------------------------------------------------
-- Zestawy, lista zyczen, wyniki szukania
---------------------------------------------------------------------------
function ns.CollEntries(key, mine)
    if key ~= "WORLDBOSSES" then return ns.Entries(key, mine) end
    local out = {}
    for i, k in ipairs(ns.worldBosses) do
        out[i] = { row = { kind = "link", link = k, name = ns.Title(k) or k, icon = "INV_Misc_Head_Dragon_01" }, key = key }
    end
    return out, 0
end

local function collTitle(key)
    for _, r in ipairs(ROOTS) do if r[1] == key then return r[2] end end
    return ns.Title(key) or ""
end

local function wishEntries()
    local out = {}
    for _, g in ipairs(ns.WishList()) do
        out[#out + 1] = { row = { kind = "head", name = g.name }, place = g.place }
        for _, r in ipairs(g) do out[#out + 1] = { row = r, key = g.key, place = g.place, jump = not g.place and g.key or nil } end
    end
    return out
end

local searchFor, found
local function searchEntries()
    if searchFor == ui.search.query then return found end
    searchFor, found = ui.search.query, {}
    local r = ns.Search(searchFor)
    local function head(n, name) if n > 0 then found[#found + 1] = { row = { kind = "head", name = ("%s (%d)"):format(name, n) } } end end
    head(#r.inst, "Instancje")
    for _, i in ipairs(r.inst) do found[#found + 1] = { row = { kind = "place", name = instances[i].name, desc = ns.expansions[instances[i].exp] .. ", " .. instances[i].place }, place = { inst = i, map = 1, line = firstLine(instances[i].maps[1][1]) } } end
    head(#r.boss, "Bossowie i postacie")
    for _, p in ipairs(r.boss) do found[#found + 1] = { row = { kind = "place", name = p.boss, desc = instances[p.inst].name }, place = p } end
    head(#r.item, #r.item >= 300 and "Przedmioty, pierwsze" or "Przedmioty")
    for _, x in ipairs(r.item) do
        found[#found + 1] = { row = x.row, key = x.key, place = x.place, jump = not x.place and x.key or nil, note = x.place and ns.PlaceText(x.place) or ns.Title(x.key) }
    end
    return found
end

---------------------------------------------------------------------------
-- Uklad i odswiezanie
---------------------------------------------------------------------------
local function box(f, x, y, w, h)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", x, -y)
    f:SetWidth(max(1, w))
    f:SetHeight(max(1, h))
end

local function showIf(f, on) if on then f:Show() else f:Hide() end end

-- Przyciski odmian (10, 25 HC, Heroic...) od prawej strony; zwraca, ile zajely miejsca
local function drawDiffs(list, chosen, right, y)
    local used = 0
    if #list < 2 then list = {} end
    for i = max(#list, #ui.diffs), 1, -1 do
        local b, v = ui.diffs[i], list[i]
        if v then
            if not b then
                b = ns.Button(win, 50, "", function(self) db.diff = self.value ns.dirty = true end)
                ui.diffs[i] = b
            end
            b.value = v[1]
            b:Set(v[1], true, v == chosen)
            b:ClearAllPoints()
            b:SetPoint("TOPRIGHT", win, "TOPLEFT", right - used, -y)
            b:Show()
            used = used + 52
        elseif b then b:Hide() end
    end
    return used
end

local function fillLoot(key, entries, hidden, item)
    local same = ui.loot.key == key
    ui.loot.key, ui.loot.mark = key, item
    ui.loot:SetData(entries, same)
    if item and (not same or ui.loot.seen ~= item) then
        for i, e in ipairs(entries) do if e.row.id == item then ui.loot:Reveal(i) break end end
    end
    ui.loot.seen = item
    showIf(ui.empty, #entries == 0)
    ui.hidden = hidden
end

local function refreshMaps(x, w, h)
    local inst, key = instances[db.inst], mapKey()
    local searching = ui.search.query ~= nil
    local head = 44
    local side = floor(max(290, min(h - head, w * db.split)))
    ui.name:SetText(inst.name)
    ui.info:SetText(("%s, %s, poziom %s, %s"):format(ns.expansions[inst.exp], inst.kind == "r" and "rajd" or "dungeon", inst.level, inst.place))
    ui.name:SetPoint("TOPLEFT", x, -TOP)
    ui.info:SetPoint("TOPLEFT", x, -TOP - 18)
    -- mapy instancji
    local tx, room = x + side, 0
    for _, m in ipairs(inst.maps) do room = room + max(44, #m[2] * 5.2 + 12) + 2 end
    for i = max(#inst.maps, #ui.maps), 1, -1 do
        local b, m = ui.maps[i], inst.maps[i]
        if m then
            if not b then
                b = ns.Button(win, 60, "", function(self) ns.SelectMap(self.value) end)
                ui.maps[i] = b
            end
            b.value = i
            -- przy waskiej mapie z "Mapa A" zostaje samo "A"
            local name = room > side and m[2]:gsub("^Mapa (.)", "%1") or m[2]
            b:SetWidth(max(#name > 1 and 44 or 24, #name * 5.2 + 12))
            b:Set(name, true, i == at.map)
            b:ClearAllPoints()
            b:SetPoint("TOPRIGHT", win, "TOPLEFT", tx, -TOP - 20)
            b:Show()
            tx = tx - b:GetWidth() - 2
        elseif b then b:Hide() end
    end
    -- dlugi opis nie wchodzi pod zakladki map
    ui.info:SetWidth(max(1, tx - x - 6))
    box(ui.map, x, TOP + head, side, side)
    ui.map:Draw(key, db.inst, at.line and ns.Group(key, at.line), at.over)
    box(ui.split, x + side, TOP + head, PAD, side)

    -- prawa kolumna: legenda albo wyniki, pod nimi loot
    local rx = x + side + PAD
    local rw = win:GetWidth() - rx - PAD
    local data = searching and searchEntries() or legendData()
    local rowH = searching and 30 or LINE
    local top = floor(max(rowH * 4, min(#data * rowH, h * (searching and 0.5 or 0.42))) / rowH) * rowH
    local list = searching and ui.found or ui.legend
    showIf(ui.legend, not searching)
    showIf(ui.found, searching)
    box(list, rx, TOP, rw, top)
    if searching then
        ui.found:SetData(data, ui.found.query == searchFor)
        ui.found.query = searchFor
        showIf(ui.nothing, #data == 0)
    else
        ui.nothing:Hide()
        ui.legend:SetData(data, ui.legend.key == key)
        ui.legend.key = key
        if ui.legend.wanted then
            for i, e in ipairs(data) do if e.i == ui.legend.wanted then ui.legend:Reveal(i) end end
            ui.legend.wanted = nil
        end
    end

    local y = TOP + top + 8
    local loot, owner
    if at.line then loot, owner = ns.LineLoot(key, at.line) end
    local v, all
    if loot then v, all = ns.Pick(loot, db.diff) end
    local used = drawDiffs(all or {}, v, win:GetWidth() - PAD, y)
    ui.title:SetPoint("TOPLEFT", rx + 2, -y - 3)
    ui.title:SetWidth(max(1, rw - used - 8))
    ui.title:SetText(owner and maps[key][owner].t or at.line and maps[key][at.line].t or "")
    box(ui.loot, rx, y + 24, rw, h + TOP - y - 24)
    local entries, hidden = {}, 0
    if v then entries, hidden = ns.Entries(v[2], db.mine) end
    ui.empty:SetText(hidden > 0 and "Nic dla twojej klasy." or loot and "Brak danych o loocie." or at.line and "Ta postac nie ma wlasnej listy lootu." or "Wybierz bossa na mapie albo z legendy.")
    fillLoot(v and v[2] or key, entries, hidden, at.item)
end

local function refreshWide(x, w, h)
    local entries, hidden, key = nil, 0, "wish"
    local used = 0
    local right = win:GetWidth() - PAD
    if db.view == "sets" then
        local v, all = ns.Pick(coll.key, db.diff)
        if coll.key == "WORLDBOSSES" then v, all = { "", coll.key }, {} end
        key = v[2]
        used = drawDiffs(all, v, right, TOP)
        entries, hidden = ns.CollEntries(key, db.mine)
        ui.title:SetText(collTitle(coll.key))
        ui.empty:SetText(hidden > 0 and "Nic dla twojej klasy." or "Brak danych.")
    else
        drawDiffs({}, nil, right, TOP)
        entries = wishEntries()
        ui.title:SetText("Lista zyczen tej postaci")
        ui.empty:SetText("Lista jest pusta. Dodawaj przedmioty gwiazdka albo prawym klikiem.")
    end
    local back = db.view == "sets" and #coll.past > 0
    showIf(ui.back, back)
    ui.back:SetPoint("TOPLEFT", x, -TOP)
    ui.title:SetPoint("TOPLEFT", x + (back and 68 or 2), -TOP - 3)
    ui.title:SetWidth(max(1, w - used - 76))
    box(ui.loot, x, TOP + 24, w, h - 24)
    fillLoot(key, entries, hidden, db.view == "sets" and coll.item or nil)
end

function ns.Refresh()
    ns.dirty = nil
    local w, h = win:GetWidth(), win:GetHeight()
    local x = LEFT + 2 * PAD
    local inner = h - TOP - 24
    for i, b in ipairs(ui.views) do b:Set(VIEWS[i][2], true, db.view == VIEWS[i][1]) end
    ui.mine:SetValue(db.mine)

    -- w waskim oknie pole szukania ustepuje zakladkom
    ui.search:SetWidth(max(120, min(210, w - 44 - x - #VIEWS * 123 - 104)))

    local isMaps, sets = db.view == "maps", db.view == "sets"
    for i, b in ipairs(ui.exps) do
        showIf(b, not sets)
        b:Set(ns.expansions[i], true, db.exp == i)
    end
    local top = sets and 0 or 24
    box(ui.left, PAD, TOP + top, LEFT, inner - top)
    local data, tag = leftData(), sets and "sets" or db.exp
    ui.left:SetData(data, ui.left.tag == tag)
    ui.left.tag = tag
    if ui.left.wanted then
        for i, e in ipairs(data) do if e.inst == ui.left.wanted then ui.left:Reveal(i) end end
        ui.left.wanted = nil
    end

    for _, f in ipairs({ ui.map, ui.split, ui.name, ui.info }) do showIf(f, isMaps) end
    if isMaps then
        ui.back:Hide()
        refreshMaps(x, w - x - PAD, inner)
    else
        for _, f in ipairs({ ui.legend, ui.found, ui.nothing }) do f:Hide() end
        for _, b in ipairs(ui.maps) do b:Hide() end
        refreshWide(x, w - x - PAD, inner)
    end
    ui.note:SetText(ui.hidden > 0 and ("Ukryte przedmioty innych klas: %d"):format(ui.hidden)
        or "Najedz na przedmiot, zeby zobaczyc opis. Prawy klik albo gwiazdka: lista zyczen.")
end

---------------------------------------------------------------------------
-- Polozenie okna i opcje
---------------------------------------------------------------------------
local function place()
    local s = db.scale
    win:SetScale(s)
    win:SetWidth(max(MIN_W, db.width))
    win:SetHeight(max(MIN_H, db.height))
    win:ClearAllPoints()
    if db.pos then
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.pos.x / s, db.pos.y / s)
    else
        win:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    ns.dirty = true
end

local function savePlace()
    win:StopMovingOrSizing()
    db.pos = { x = win:GetLeft() * db.scale, y = win:GetTop() * db.scale }
    db.width, db.height = floor(win:GetWidth() + 0.5), floor(win:GetHeight() + 0.5)
    place()
end

function ns.ResetWindow()
    db.pos = nil
    for _, k in ipairs({ "scale", "width", "height", "split", "minimapAngle" }) do db[k] = ns.defaults[k] end
    place()
    ns.UpdateMinimap()
end

local function options()
    local function check(text, key, after)
        return { text = text, checked = db[key], keep = true, func = function() db[key] = not db[key] if after then after() end ns.dirty = true end }
    end
    return {
        check("W instancji otwieraj jej mape", "auto"),
        check("Znaczniki wejsc, przejsc i postaci", "all"),
        check("Wyszarzaj zabitych bossow", "dead"),
        check("Zrodlo w opisach przedmiotow w calej grze", "tip"),
        check("Ikona przy minimapie", "minimap", ns.UpdateMinimap),
        { text = ("Skala okna: %d%%"):format(db.scale * 100 + 0.5), keep = true, func = function()
            local s = floor(db.scale * 100 + 0.5) + 10
            db.scale = (s > 140 and 70 or s) / 100
            place()
        end },
        { text = "Motyw: " .. ns.Metal.ThemeName(), keep = true, func = function() ns.Metal.NextTheme(db) end },
        { text = "Zapomnij zabitych bossow", func = ns.ForgetDead },
        { text = "Domyslne polozenie i rozmiar", func = ns.ResetWindow },
    }
end

local function buildMinimap()
    local b = CreateFrame("Button", "BystanderAtlasMinimapButton", Minimap)
    ns.minimap = b
    b:SetWidth(31)
    b:SetHeight(31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetWidth(21)
    icon:SetHeight(21)
    icon:SetPoint("TOPLEFT", 6, -5)
    icon:SetTexture(ns.MEDIA .. "logo")
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetWidth(53)
    border:SetHeight(53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    function ns.UpdateMinimap()
        local a = math.rad(db.minimapAngle)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(a), 80 * math.sin(a))
        showIf(b, db.minimap)
    end
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            db.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
            ns.UpdateMinimap()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then ns.Menu(self, options) else ns.Toggle() end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("BystanderAtlas", 1, 0.2, 0.2)
        GameTooltip:AddLine("Lewy klik: pokaz / ukryj", 1, 1, 1)
        GameTooltip:AddLine("Prawy klik: opcje", 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ns.UpdateMinimap()
end

function ns.Toggle()
    if win:IsShown() then win:Hide() return end
    ns.shown = true
    if db.auto then
        local i = ns.Here()
        if i and ns.lastHere ~= i then ns.GoHere() end
    end
    win:Show()
    ui.left.wanted = db.inst
    PlaySound("igCharacterInfoOpen")
    ns.Refresh()
end

-- Wpisany tekst dziala po krotkiej przerwie; jedna litera to za malo
local function typed(self)
    ns.After("search", 0.25, function()
        local text = self:GetText():match("^%s*(.-)%s*$")
        self.query = #text >= 2 and text or nil
        if self.query then db.view = "maps" end
        ns.dirty = true
    end)
end

function ns.InitUI()
    db = ns.db
    win = CreateFrame("Frame", "BystanderAtlasFrame", UIParent)
    ui = { maps = {}, diffs = {}, views = {}, exps = {}, hidden = 0 }
    ns.win, ns.ui = win, ui
    win:Hide()
    ns.Skin(win, 0.94)
    win:SetFrameStrata("MEDIUM")
    win:SetToplevel(true)
    win:SetMovable(true)
    win:SetResizable(true)
    win:SetMinResize(MIN_W, MIN_H)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", savePlace)
    win:SetScript("OnSizeChanged", function() ns.dirty = true end)
    win:SetScript("OnHide", function()
        -- Alt+Z albo mapa schowaly caly interfejs: okno samo zostaje otwarte i zaraz wroci
        if win:IsShown() or not ns.shown then return end
        ns.shown = nil
        if ns.menu then ns.menu:Hide() end
        GameTooltip:Hide()
        PlaySound("igCharacterInfoClose")
    end)
    local head = win:CreateTexture(nil, "BORDER")
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetPoint("TOPRIGHT", -1, -1)
    head:SetHeight(22)
    ns.Metal.Head(head, win)
    local title = ns.Text(win, 13)
    title:SetPoint("TOPLEFT", 7, -5)
    local function titleTheme()
        title:SetText("|cff" .. ns.Metal.Hex() .. "Bystander|r|cff" .. ns.Metal.Hex(true) .. "Atlas|r")
    end
    titleTheme()
    ns.Metal.OnTheme(titleTheme)
    ns.IconButton(win, "close", "Zamknij", -5, function() win:Hide() end)
    ui.options = ns.IconButton(win, "options", "Opcje", -23, function(self) ns.Menu(self, options) end)

    for i, v in ipairs(VIEWS) do
        local b = ns.Button(win, 120, v[2], function() db.view = v[1] ns.dirty = true end)
        b:SetPoint("TOPLEFT", LEFT + 2 * PAD + (i - 1) * 123, -2)
        ui.views[i] = b
    end
    ui.search = ns.Edit(win, 210, "Szukaj bossa albo przedmiotu", typed)
    ui.search:SetPoint("TOPRIGHT", -44, -2)
    ui.search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    ui.clear = ns.Button(win, 18, "x", function() ui.search:SetText("") ui.search:ClearFocus() end, { "Wyczysc szukanie" })
    ui.clear:SetPoint("RIGHT", ui.search, "LEFT", -2, 0)
    ui.here = ns.Button(win, 70, "Tu jestem", function() ns.GoHere() end, { "Mapa instancji, w ktorej stoisz" })
    ui.here:SetPoint("RIGHT", ui.clear, "LEFT", -6, 0)

    for i, name in ipairs(ns.expansions) do
        local b = ns.Button(win, 62, name, function() db.exp = i ns.dirty = true end)
        b:SetPoint("TOPLEFT", PAD + (i - 1) * 64, -TOP)
        ui.exps[i] = b
    end
    ui.left = ns.List(win, LINE, createLine, paintLeft)
    ui.left.lit = function(e)
        if not e then return end
        if e.inst then return db.view == "maps" and e.inst == db.inst end
        return e.key and e.key == coll.key
    end
    ui.left.click = function(e)
        if e.inst then ns.SelectInstance(e.inst)
        elseif e.root then
            coll.past, coll.key = {}, e.root
            ns.OpenTable(e.key)
        elseif e.key then ns.OpenTable(e.key, nil, true) end
    end
    ui.left.enter = function(row, e)
        if e.inst then ns.Tip(row, e.text, "Poziom " .. instances[e.inst].level .. ", " .. instances[e.inst].place) end
    end

    ui.name, ui.info, ui.title, ui.note = ns.Text(win, 16), ns.Text(win, 12), ns.Text(win, 14), ns.Text(win, 12)
    ui.info:SetTextColor(0.62, 0.62, 0.65)
    ui.info:SetHeight(14)
    ns.Metal.Label(ui.title, 1, 0.35, 0.35)
    ui.title:SetHeight(16)
    ui.note:SetPoint("BOTTOMLEFT", 8, 5)
    ui.note:SetTextColor(0.5, 0.5, 0.53)
    ui.mine = ns.Check(win, 140, "Tylko dla mojej klasy", function(v) db.mine = v ns.dirty = true end,
        { "Tylko dla mojej klasy", "Ukrywa pancerz i bron, ktorych twoja klasa nie uzywa." })
    ui.mine:SetPoint("BOTTOMRIGHT", -22, 3)

    ui.map = ns.CreateMap(win, selectMark, function(n) at.over = n ns.dirty = true end)
    ui.legend = ns.List(win, LINE, createLine, paintLegend)
    ui.legend.click, ui.legend.enter = legendClick, legendEnter
    ui.legend.leave = function() if at.over then at.over, ns.dirty = nil, true end end
    ui.legend.lit = function(e) return e and e.i and e.i == at.line end
    ui.loot = ns.ItemList(win, ns.Go, ns.OpenTable)
    ui.found = ns.ItemList(win, ns.Go, ns.OpenTable)
    ui.found.lit = function(e) return e and e.row.id and e.row.id == at.item end
    ui.empty = ns.Text(ui.loot, 12)
    ui.empty:SetPoint("TOPLEFT", 4, -6)
    ui.empty:SetTextColor(0.6, 0.6, 0.63)
    ui.nothing = ns.Text(win, 12)
    ui.nothing:SetPoint("TOPLEFT", ui.found, "TOPLEFT", 4, -6)
    ui.nothing:SetText("Nic nie znaleziono.")
    ui.nothing:SetTextColor(0.6, 0.6, 0.63)
    ui.back = ns.Button(win, 62, "< Wroc", function() ns.Back() end)

    -- pasek miedzy mapa a prawa kolumna: ciagniecie zmienia rozmiar mapy
    local split = CreateFrame("Button", nil, win)
    ui.split = split
    split.t = split:CreateTexture(nil, "ARTWORK")
    split.t:SetPoint("TOPLEFT", 2, 0)
    split.t:SetPoint("BOTTOMRIGHT", -2, 0)
    split.t:SetTexture(0.22, 0.22, 0.24, 1)
    split:SetScript("OnEnter", function(self) self.t:SetTexture(1, 0.3, 0.3, 1) ns.Tip(self, "Przeciagnij, zeby zmienic rozmiar mapy") end)
    split:SetScript("OnLeave", function(self) self.t:SetTexture(0.22, 0.22, 0.24, 1) GameTooltip:Hide() end)
    split:SetScript("OnMouseDown", function(self)
        self:SetScript("OnUpdate", function()
            local cx = GetCursorPosition() / win:GetEffectiveScale()
            local x = LEFT + 2 * PAD
            db.split = max(0.3, min(0.72, (cx - win:GetLeft() - x) / (win:GetWidth() - x - PAD)))
            ns.dirty = true
        end)
    end)
    split:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    split:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)

    local grip = CreateFrame("Button", nil, win)
    win.grip = grip
    grip:SetWidth(14)
    grip:SetHeight(14)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(win:GetFrameLevel() + 10)
    for i = 1, 3 do
        local t = grip:CreateTexture(nil, "ARTWORK")
        t:SetTexture(0.55, 0.55, 0.58, 1)
        t:SetWidth(i * 4 - 1)
        t:SetHeight(1)
        t:SetPoint("BOTTOMRIGHT", 0, (3 - i) * 3)
    end
    grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", savePlace)
    grip:SetScript("OnEnter", function(self) ns.Tip(self, "Zmien rozmiar okna") end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)

    at.line = firstLine(mapKey())
    place()
    local acc = 0
    win:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.04 or not ns.dirty then return end
        acc = 0
        ns.Refresh()
    end)
    table.insert(UISpecialFrames, "BystanderAtlasFrame")        -- Escape zamyka okno
    buildMinimap()

    BINDING_HEADER_BYSTANDERATLAS = "BystanderAtlas"
    BINDING_NAME_BYSTANDERATLASTOGGLE = "Pokaz / ukryj atlas"
    SLASH_BYSTANDERATLAS1, SLASH_BYSTANDERATLAS2 = "/batlas", "/bystanderatlas"
    SlashCmdList["BYSTANDERATLAS"] = function(msg)
        local text = msg:match("^%s*(.-)%s*$")
        if text == "" then ns.Toggle()
        elseif text:lower() == "reset" then
            ns.ResetWindow()
            ns.Print("przywrocono polozenie i rozmiar okna.")
        elseif text == "?" or text:lower() == "pomoc" then
            ns.Print("/batlas - otworz lub zamknij, /batlas nazwa - szukaj bossa albo przedmiotu, /batlas reset - domyslne polozenie i rozmiar")
        else
            if not win:IsShown() then ns.Toggle() end
            ui.search:SetText(text)
        end
    end
end
