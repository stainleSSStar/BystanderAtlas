-- BystanderAtlas - odczyt tabel lootu, odmiany, szukanie, lista zyczen
local _, ns = ...

local ipairs, pairs, tonumber, floor = ipairs, pairs, tonumber, math.floor
local tables, pages, variants, maps, instances = ns.tables, ns.pages, ns.variants, ns.maps, ns.instances

ns.expansions = { "Classic", "TBC", "WotLK" }

---------------------------------------------------------------------------
-- Tabele. Wiersz w pliku: id ^ jakosc ^ nazwa ^ opis ^ szansa ^ cena ^ ikona
---------------------------------------------------------------------------
local cache = {}

local function parse(line)
    local f = {}
    for v in (line .. "^"):gmatch("([^^]*)%^") do f[#f + 1] = v end
    local r = { q = tonumber(f[2]), name = f[3], desc = f[4], drop = f[5], price = f[6], icon = f[7] }
    local id = f[1]
    if id == "0" then r.kind = "head"
    elseif id:sub(1, 1) == ">" then r.kind, r.link = "link", id:sub(2)
    elseif id:sub(1, 1) == "s" then r.kind, r.spell, r.id = "spell", tonumber(id:sub(2)), id
    else r.kind, r.item, r.id = "item", tonumber(id), tonumber(id) end
    for k, v in pairs(r) do if v == "" then r[k] = nil end end
    return r
end

function ns.Page(key) return pages[key] or key end

-- Tytul i wiersze tabeli; pusty wiersz w danych to przerwa miedzy grupami.
function ns.Table(key)
    key = ns.Page(key)
    local t = cache[key]
    if not t and tables[key] then
        t = {}
        for line in (tables[key] .. "\n"):gmatch("([^\n]*)\n") do
            if not t.title then t.title = line
            elseif line ~= "" then t[#t + 1] = parse(line) end
        end
        cache[key] = t
    end
    return t
end

function ns.Title(key)
    local s = tables[ns.Page(key)]
    return s and s:match("^[^\n]*")
end

-- Odmiany tabeli dla frakcji gracza: { { nazwa, klucz }, ... }
function ns.Variants(key)
    local v = variants[ns.Page(key)] or variants[key]
    if not v then return { { "", ns.Page(key) } } end
    local side, out = UnitFactionGroup("player") == "Horde" and 3 or 2, {}
    for i, x in ipairs(v) do out[i] = { x[1], x[side] } end
    return out
end

-- Odmiana zgodna z ostatnim wyborem gracza, a gdy jej nie ma, pierwsza.
function ns.Pick(key, label)
    local list = ns.Variants(key)
    for _, v in ipairs(list) do if v[1] == label then return v, list end end
    -- 25 HC bez tabeli heroic -> 25, i odwrotnie
    local size = label and label:match("^%d+")
    for _, v in ipairs(list) do if size and v[1]:match("^%d+") == size then return v, list end end
    return list[1], list
end

-- Ikony walut w cenie
local faction = { ["#horde#"] = "Horde", ["#alliance#"] = "Alliance" }
function ns.Price(s)
    if not s then return end
    local side = UnitFactionGroup("player") or "Alliance"
    return (s:gsub("#%w+#", function(tok)
        local who = faction[tok] or tok:find("^#faction") and side
        if who then return ("|TInterface\\TargetingFrame\\UI-PVP-%s:14:14:0:0:64:64:0:40:0:40|t"):format(who) end
        if tok == "#gold#" or tok == "#silver#" or tok == "#copper#" then return "|TInterface\\MoneyFrame\\UI-" .. tok:sub(2, 2):upper() .. tok:sub(3, -2) .. "Icon:12|t" end
        local icon = ns.priceIcons[tok]
        if tok == "#markthrallmarhhold#" then icon = ns.priceIcons[side == "Horde" and "#markthrallmar#" or "#markhhold#"] end
        return icon and "|T" .. icon .. ":14|t" or tok
    end))
end

function ns.Icon(row)
    if row.item and not row.icon then return GetItemIcon(row.item) end
    local n = tonumber(row.icon)
    if n then return GetItemIcon(n) end
    return row.icon and "Interface\\Icons\\" .. row.icon
end

---------------------------------------------------------------------------
-- Instancje i legendy
---------------------------------------------------------------------------
local zones = {}
ns.bossIds = {}             -- numery postaci, ktore sa bossami na ktorejs mapie

local function simple(s) return (s:lower():gsub("^the ", ""):gsub("[^%a%d]", "")) end

for i, inst in ipairs(instances) do
    zones[simple(inst.name)] = zones[simple(inst.name)] or i
    for _, z in ipairs(inst.zones) do zones[simple(z)] = zones[simple(z)] or i end
    for _, m in ipairs(inst.maps) do
        for _, line in ipairs(maps[m[1]]) do
            if line.npc and line.k == "boss" then ns.bossIds[line.npc] = true end
        end
    end
end

function ns.InstanceByZone(name) return name and zones[simple(name)] end

-- Wiersze nalezace do jednego znacznika: wiersz z numerem i nastepne bez numeru.
function ns.Group(map, at)
    local lines = maps[map]
    while at > 1 and not lines[at].n do at = at - 1 end
    local last = at
    while lines[last + 1] and not lines[last + 1].n and lines[last + 1].k ~= "more" and lines[last + 1].k ~= "ach" and lines[last + 1].k ~= "head" do last = last + 1 end
    return at, last
end

-- Rodzaj znacznika: boss, gdy ktos z grupy ma loot jako boss
function ns.MarkKind(map, at)
    local lines, first, last = maps[map], ns.Group(map, at)
    for i = first, last do if lines[i].k == "boss" then return "boss" end end
    if lines[first].k == "npc" then
        for i = first, last do if lines[i].loot then return "boss" end end
    end
    return lines[first].k
end

-- Loot wiersza, a gdy go nie ma, pierwszego z tej samej grupy.
function ns.LineLoot(map, at)
    local lines = maps[map]
    if lines[at].loot then return lines[at].loot, at end
    if lines[at].k == "head" or lines[at].k == "ach" or lines[at].k == "info" then return end
    local first, last = ns.Group(map, at)
    if not lines[first].n then return end
    for i = first, last do if lines[i].loot then return lines[i].loot, i end end
end

---------------------------------------------------------------------------
-- Spis: gdzie co leci. Budowany przy pierwszym uzyciu.
---------------------------------------------------------------------------
local places            -- { { key, inst, map, line, label, boss }, ... }, bez zestawow i kluczy
local byItem

local SHARED = { OldKeys = true, BCKeys = true, WrathKeys = true, LunarFestival1 = true, T0SET = true, T1T2T3SET = true, T456SET = true, T7T8SET = true, T9SET = true, T10SET = true, VWOWSets1 = true }

local function build()
    if places then return end
    places, byItem = {}, {}
    local seen = {}
    for i, inst in ipairs(instances) do
        for m, map in ipairs(inst.maps) do
            for n, line in ipairs(maps[map[1]]) do
                if line.loot and not SHARED[line.loot] and line.k ~= "info" and not seen[line.loot] then
                    seen[line.loot] = true
                    for _, v in ipairs(ns.Variants(line.loot)) do
                        if tables[v[2]] and not seen[v[2] .. "="] then
                            seen[v[2] .. "="] = true
                            places[#places + 1] = { key = v[2], inst = i, map = m, line = n, label = v[1], boss = line.t }
                        end
                    end
                end
            end
        end
    end
    for p, place in ipairs(places) do
        for id in tables[place.key]:gmatch("\n(s?%d+)%^") do
            if id ~= "0" then
                id = tonumber(id) or id
                local t = byItem[id]
                if not t then t = {} byItem[id] = t end
                if t[#t] ~= p then t[#t + 1] = p end
            end
        end
    end
end

function ns.Places(id)
    build()
    local out = {}
    for i, p in ipairs(byItem[id] or {}) do out[i] = places[p] end
    return out
end

function ns.PlaceText(p)
    local label = p.label ~= "" and p.label ~= "Normal" and " " .. p.label or ""
    return p.boss .. " - " .. instances[p.inst].name .. label
end

-- Szansa na lup zapisana w tabeli zrodla
function ns.DropAt(p, id)
    for _, r in ipairs(ns.Table(p.key)) do if r.id == id then return r.drop end end
end

-- Szukanie w nazwach. Wynik: instancje, bossowie i przedmioty (najpierw z instancji, potem z zestawow).
local LIMIT = 300
function ns.Search(text)
    text = text:lower()
    build()
    local out = { inst = {}, boss = {}, item = {} }
    for i, inst in ipairs(instances) do
        if inst.name:lower():find(text, 1, true) then out.inst[#out.inst + 1] = i end
        for m, map in ipairs(inst.maps) do
            for n, line in ipairs(maps[map[1]]) do
                if (line.k == "boss" or line.k == "npc") and line.t:lower():find(text, 1, true) then
                    out.boss[#out.boss + 1] = { inst = i, map = m, line = n, boss = line.t }
                end
            end
        end
    end
    local seen, items = {}, out.item
    local function scan(key, place)
        if not tables[key]:lower():find(text, 1, true) then return end
        for _, r in ipairs(ns.Table(key)) do
            if r.id and r.name and not seen[r.id] and r.name:lower():find(text, 1, true) then
                seen[r.id] = true
                items[#items + 1] = { row = r, place = place, key = key }
                if #items >= LIMIT then return true end
            end
        end
    end
    for _, p in ipairs(places) do if scan(p.key, p) then return out end end
    for key in pairs(tables) do if scan(key) then break end end
    table.sort(items, function(a, b)
        if (a.place ~= nil) ~= (b.place ~= nil) then return a.place ~= nil end
        if a.row.q ~= b.row.q then return (a.row.q or 0) > (b.row.q or 0) end
        if a.row.name ~= b.row.name then return a.row.name < b.row.name end
        return tostring(a.row.id) < tostring(b.row.id)
    end)
    return out
end

---------------------------------------------------------------------------
-- Tylko dla mojej klasy: po slowach z opisu przedmiotu
---------------------------------------------------------------------------
local ARMOR = { Cloth = 1, Leather = 2, Mail = 3, Plate = 4 }
local WEAPONS = {
    WARRIOR = "Axe Bow Crossbow Dagger Gun Mace Polearm Staff Sword Thrown Fist Shield",
    PALADIN = "Axe Mace Polearm Sword Shield Libram", DEATHKNIGHT = "Axe Mace Polearm Sword Sigil",
    HUNTER = "Axe Bow Crossbow Dagger Gun Polearm Staff Sword Fist Thrown", ROGUE = "Axe Bow Crossbow Dagger Gun Mace Sword Thrown Fist",
    SHAMAN = "Axe Dagger Fist Mace Staff Shield Totem", DRUID = "Dagger Fist Mace Polearm Staff Idol",
    PRIEST = "Dagger Mace Staff Wand", MAGE = "Dagger Staff Sword Wand", WARLOCK = "Dagger Staff Sword Wand",
}
local BODY = { WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2, PRIEST = 1, MAGE = 1, WARLOCK = 1 }
local ONEHAND = { ROGUE = true, PRIEST = true, MAGE = true, WARLOCK = true }
local kinds, allowed = {}, {}
for class, list in pairs(WEAPONS) do
    allowed[class] = {}
    for w in list:gmatch("%a+") do kinds[w], allowed[class][w] = true, true end
end

function ns.ForMe(row)
    if not row.desc or not row.item then return true end
    local name, class = UnitClass("player")
    local desc = row.desc
    local classes = desc:match("Classes: ([%a, ]+)")
    if classes then return classes:lower():find((class == "DEATHKNIGHT" and "death knight" or class):lower(), 1, true) ~= nil end
    if desc:find("Two-Hand", 1, true) and ONEHAND[class] then return false end
    for word in desc:gmatch("%a+") do
        if ARMOR[word] then return ARMOR[word] == BODY[class] end
        if kinds[word] and not allowed[class][word] then return false end
    end
    return true
end

---------------------------------------------------------------------------
-- Lista zyczen: wish[id] = klucz tabeli, z ktorej dodano
---------------------------------------------------------------------------
function ns.Wished(id) return id and ns.char.wish[id] ~= nil end

function ns.ToggleWish(row, key)
    if not row.id then return end
    if ns.char.wish[row.id] then ns.char.wish[row.id] = nil else ns.char.wish[row.id] = key end
    ns.wishKeys = nil
    ns.dirty = true
end

-- Czy w tabeli wiersza legendy (w dowolnej odmianie) jest cos z listy zyczen
function ns.HasWish(key)
    if not key or not next(ns.char.wish) then return false end
    local keys = ns.wishKeys
    if not keys then
        keys = {}
        for id, from in pairs(ns.char.wish) do
            keys[ns.Page(from)] = true
            for _, p in ipairs(ns.Places(id)) do keys[p.key] = true end
        end
        ns.wishKeys = keys
    end
    for _, v in ipairs(ns.Variants(key)) do if keys[v[2]] then return true end end
    return false
end

function ns.WishList()
    local groups, order = {}, {}
    for id, key in pairs(ns.char.wish) do
        local p, row = ns.Places(id)[1]
        -- zrodlo, z ktorego gracz dodal przedmiot, ma pierwszenstwo
        for _, x in ipairs(ns.Places(id)) do if x.key == ns.Page(key) then p = x break end end
        local from = p and p.key or key
        for _, r in ipairs(ns.Table(from) or {}) do if r.id == id then row = r break end end
        if row then
            local name = p and ns.PlaceText(p) or ns.Title(from)
            local g = groups[name]
            if not g then
                g = { name = name, place = p, key = from, sort = p and ("%03d%d%03d"):format(p.inst, p.map, p.line) .. p.label or "x" .. name }
                groups[name] = g
                order[#order + 1] = g
            end
            g[#g + 1] = row
        end
    end
    table.sort(order, function(a, b) return a.sort < b.sort end)
    for _, g in ipairs(order) do table.sort(g, function(a, b) return a.name < b.name end) end
    return order
end

---------------------------------------------------------------------------
-- Zrodlo w opisie przedmiotu w calej grze
---------------------------------------------------------------------------
function ns.InitTip()
    GameTooltip:HookScript("OnTooltipSetItem", function(self)
        if not ns.db.tip or self.bystanderAtlas then return end
        local _, link = self:GetItem()
        local id = link and tonumber(link:match("item:(%d+)"))
        -- przy przepisach gra zglasza ten sam opis dwa razy
        if not id or self.atlasDone == link then return end
        self.atlasDone = link
        local list = ns.Places(id)
        for i = 1, math.min(#list, 3) do
            local drop = ns.DropAt(list[i], id)
            self:AddLine(ns.PlaceText(list[i]) .. (drop and "  " .. drop or ""), 0.75, 0.45, 0.45)
        end
        if #list > 3 then self:AddLine(("i jeszcze %d miejsc"):format(#list - 3), 0.55, 0.35, 0.35) end
        if ns.Wished(id) then self:AddLine("Na liscie zyczen", 1, 0.82, 0) end
    end)
    GameTooltip:HookScript("OnTooltipCleared", function(self) self.atlasDone = nil end)
end
