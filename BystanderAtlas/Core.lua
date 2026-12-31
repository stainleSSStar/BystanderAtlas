-- BystanderAtlas - mapy instancji z bossami i ich lootem (WoW 3.3.5a)
-- Core: ustawienia, zdarzenia, zadania z opoznieniem, zabici bossowie
local ADDON, ns = ...

local GetTime, pairs, tonumber = GetTime, pairs, tonumber

ns.defaults = {
    scale = 1, width = 1120, height = 640, split = 0.58,   -- split: jaka czesc szerokosci dostaje mapa
    view = "maps",          -- maps, sets, wish
    exp = 3, inst = 51,     -- ostatnio ogladana instancja (dodatek i numer na liscie)
    diff = "",              -- ostatnio wybrana odmiana lootu, np. "25 HC"
    mine = false,           -- tylko przedmioty dla mojej klasy
    auto = true,            -- w instancji otwieraj jej mape
    all = true,             -- znaczniki wejsc i postaci, nie tylko bossow
    tip = true,             -- zrodlo w opisach przedmiotow w calej grze
    dead = true,            -- zabici bossowie wyszarzeni
    minimap = true, minimapAngle = 200, theme = "classic",
}

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff" .. ns.Metal.Hex() .. "Bystander|r|cff" .. ns.Metal.Hex(true) .. "Atlas|r: " .. msg)
end

-- ITEM_QUALITY_COLORS w 3.3.5a nie ma wpisu dla kazdej jakosci (np. 7)
function ns.QualityColor(q)
    local c = ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    if q == 7 then return 0.9, 0.8, 0.5 end
    return 1, 1, 1
end

function ns.Hex(q)
    local r, g, b = ns.QualityColor(q)
    return ("|cff%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5)
end

-- Brakujacy plik zostawia w grze poprzedni obrazek, dlatego najpierw czyscimy teksture.
function ns.SetIcon(t, icon)
    t:SetTexture(nil)
    t:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
end

---------------------------------------------------------------------------
-- Zadania z opoznieniem (3.3.5a nie ma C_Timer)
---------------------------------------------------------------------------
local jobs, due = {}, {}
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
    local now = GetTime()
    for name, job in pairs(jobs) do
        if now >= job.at then due[#due + 1] = name end
    end
    for i = #due, 1, -1 do
        local job = jobs[due[i]]
        jobs[due[i]], due[i] = nil, nil
        if job then job.func() end
    end
    if not next(jobs) then self:Hide() end
end)

function ns.After(name, seconds, func)
    jobs[name] = { at = GetTime() + seconds, func = func }
    driver:Show()
end

---------------------------------------------------------------------------
-- Gdzie jest gracz i kogo zabito
---------------------------------------------------------------------------
-- Numer postaci z GUID: 0xF130 005E41 000123
local function npcId(guid)
    return guid and tonumber(guid:sub(-12, -7), 16)
end

-- Instancja z naszej listy, w ktorej stoi gracz, i nazwa odmiany lootu dla ustawionej trudnosci.
function ns.Here()
    local inside, kind = IsInInstance()
    if not inside or kind ~= "party" and kind ~= "raid" then return end
    local name, _, diff, _, _, heroic, dynamic = GetInstanceInfo()
    -- rajdy z przelaczana trudnoscia (ICC, Ruby Sanctum) podaja heroic osobno
    if dynamic and heroic == 1 and diff <= 2 then diff = diff + 2 end
    local i = ns.InstanceByZone(GetRealZoneText()) or ns.InstanceByZone(name)
    local label
    if kind == "raid" then label = ({ "10", "25", "10 HC", "25 HC" })[diff] else label = diff == 2 and "Heroic" or "Normal" end
    return i, label
end

local function enter()
    local i = ns.Here()
    if not i then ns.lastHere = nil return end
    local dead = ns.char.dead
    -- inna instancja niz ostatnio: nowa lista zabitych
    if dead.inst ~= i then ns.char.dead = { inst = i } end
    if ns.shown and ns.db.auto and ns.lastHere ~= i then ns.GoHere() end
end

function ns.IsDead(line, inst)
    local dead = ns.char.dead
    return ns.db.dead and line.npc and dead.inst == inst and dead[line.npc] or false
end

function ns.ForgetDead()
    ns.char.dead = { inst = ns.char.dead.inst }
    ns.dirty = true
end

---------------------------------------------------------------------------
-- Zdarzenia
---------------------------------------------------------------------------
local events = {}

function events.ADDON_LOADED(name)
    if name ~= ADDON then return end
    BystanderAtlasDB = BystanderAtlasDB or {}
    BystanderAtlasCharDB = BystanderAtlasCharDB or {}
    local db, char = BystanderAtlasDB, BystanderAtlasCharDB
    for k, v in pairs(ns.defaults) do
        if db[k] == nil then db[k] = v end
    end
    if not ns.instances[db.inst] then db.inst = ns.defaults.inst end
    char.wish, char.dead = char.wish or {}, char.dead or {}
    ns.db, ns.char = db, char
    ns.Metal.UseTheme(db)
    ns.InitUI()
    ns.InitTip()
end

function events.PLAYER_ENTERING_WORLD() enter() end
function events.ZONE_CHANGED_NEW_AREA() enter() end

function events.PLAYER_TARGET_CHANGED()
    if ns.shown and ns.db.view == "maps" and UnitExists("target") and not UnitIsPlayer("target") then ns.SelectNpc(npcId(UnitGUID("target"))) end
end

function events.COMBAT_LOG_EVENT_UNFILTERED(_, event, _, _, _, guid)
    if event ~= "UNIT_DIED" then return end
    local id = npcId(guid)
    if id and ns.bossIds[id] and ns.Here() then
        ns.char.dead[id] = true
        ns.dirty = true
    end
end

-- "%s has been reset." po zresetowaniu instancji
local RESET = INSTANCE_RESET_SUCCESS and "^" .. INSTANCE_RESET_SUCCESS:gsub("[%.%-%(%)%+%?%[%]%*%^]", "%%%0"):gsub("%%s", "(.+)") .. "$"
function events.CHAT_MSG_SYSTEM(msg)
    local name = RESET and msg:match(RESET)
    if name and ns.InstanceByZone(name) == ns.char.dead.inst then ns.ForgetDead() end
end

local f = CreateFrame("Frame")
for event in pairs(events) do f:RegisterEvent(event) end
f:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" or ns.db then events[event](...) end
end)
