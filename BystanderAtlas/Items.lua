-- BystanderAtlas - lista przedmiotow: ikona, nazwa, opis, szansa, cena, gwiazdka listy zyczen
local _, ns = ...

local ROW = 30

local function itemLink(id) return "item:" .. id .. ":0:0:0:0:0:0:0" end

-- Gra zna tylko przedmioty, ktore juz widziala. Ukryty opis pyta serwer o reszte.
local scan
local function query(id)
    if not scan then
        scan = CreateFrame("GameTooltip", "BystanderAtlasScan", nil, "GameTooltipTemplate")
        scan.bystanderAtlas = true
    end
    scan:SetOwner(UIParent, "ANCHOR_NONE")
    scan:SetHyperlink(itemLink(id))
end

local function tip(row, e)
    local r = e.row
    if not r or not r.id then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if r.spell then
        GameTooltip:SetHyperlink("enchant:" .. r.spell)
    elseif GetItemInfo(r.item) then
        GameTooltip:SetHyperlink(itemLink(r.item))
    else
        GameTooltip:SetText(r.name, ns.QualityColor(r.q))
        if r.desc then GameTooltip:AddLine(r.desc, 1, 1, 1) end
        GameTooltip:AddLine("Pobieram opis z serwera...", 0.55, 0.55, 0.55)
        if row.asked ~= r.item then
            row.asked = r.item
            query(r.item)
        end
        -- odpowiedz przychodzi bez zdarzenia, wiec zagladamy co chwile, az kursor zjedzie z wiersza
        local tries = 0
        local function look()
            tries = tries + 1
            if not row.hover or row.e ~= e then return end
            if GetItemInfo(r.item) then tip(row, e) elseif tries < 25 then ns.After("tip", 0.2, look) end
        end
        ns.After("tip", 0.2, look)
    end
    GameTooltip:AddLine(" ")
    if r.price then GameTooltip:AddLine("Cena: " .. ns.Price(r.price), 1, 0.82, 0) end
    GameTooltip:AddLine("Prawy klik: lista zyczen   Shift: link   Ctrl: przymierz", 0.5, 0.5, 0.5)
    if e.place or e.jump then GameTooltip:AddLine(e.place and "Lewy klik: pokaz na mapie" or "Lewy klik: otworz liste", 0.5, 0.5, 0.5) end
    GameTooltip:Show()
    if IsShiftKeyDown() and r.item then GameTooltip_ShowCompareItem() end
end

local function link(r)
    if r.spell then return "|cffffd000|Henchant:" .. r.spell .. "|h[" .. r.name .. "]|h|r" end
    return (select(2, GetItemInfo(r.item)))
end

-- Link do czatu; nieznany przedmiot trafia tam, gdy serwer odpowie.
local function chat(r)
    local l = link(r)
    if l then ChatEdit_InsertLink(l) return end
    query(r.item)
    local tries = 0
    local function look()
        tries = tries + 1
        if link(r) then ChatEdit_InsertLink(link(r)) elseif tries < 15 then ns.After("chat", 0.2, look) end
    end
    ns.After("chat", 0.2, look)
end

local function create(r)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(26)
    r.icon:SetHeight(26)
    r.icon:SetPoint("LEFT", 2, 0)
    r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.name = ns.Text(r, 13)
    r.name:SetHeight(14)
    r.desc = ns.Text(r, 11)
    r.desc:SetHeight(12)
    r.right = ns.Text(r, 12, "RIGHT")
    r.right:SetPoint("RIGHT", -24, 0)
    r.star = CreateFrame("Button", nil, r)
    r.star:SetWidth(20)
    r.star:SetHeight(ROW - 4)
    r.star:SetPoint("RIGHT", 0, 0)
    r.star.t = r.star:CreateTexture(nil, "ARTWORK")
    r.star.t:SetWidth(13)
    r.star.t:SetHeight(13)
    r.star.t:SetPoint("CENTER")
    r.star.t:SetTexture(ns.MEDIA .. "star")
    r.star:SetScript("OnClick", function() ns.ToggleWish(r.e.row, r.e.key) end)
    r.star:SetScript("OnEnter", function(self) ns.Tip(self, ns.Wished(r.e.row.id) and "Usun z listy zyczen" or "Dodaj do listy zyczen") end)
    r.star:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function paint(r, e)
    local row = e.row
    local item = row.kind == "item" or row.kind == "spell"
    -- naglowki i bossowie w wynikach nie maja ikon
    local icon = ns.Icon(row)
    local left = (icon or item) and 33 or 4
    if left > 4 then ns.SetIcon(r.icon, icon) r.icon:Show() else r.icon:Hide() end
    if row.kind == "head" then
        r.name:SetTextColor(1, 0.35, 0.35)
    elseif row.kind == "link" then
        r.name:SetTextColor(1, 0.82, 0)
    else
        r.name:SetTextColor(ns.QualityColor(row.q or 1))
    end
    r.name:SetText(row.name or "")
    local desc = e.note or row.desc
    r.desc:SetText(desc or "")
    r.desc:SetTextColor(0.62, 0.62, 0.65)
    r.right:SetText(ns.Price(row.price) or row.drop or "")
    r.right:SetTextColor(0.85, 0.85, 0.85)
    local room = r.right:GetStringWidth()
    if row.price then room = #row.price:gsub("#%w+#", "xxx") * 6 end
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", left, desc and -2 or -8)
    r.name:SetPoint("RIGHT", -28 - room, 0)
    r.desc:ClearAllPoints()
    r.desc:SetPoint("TOPLEFT", left, -16)
    r.desc:SetPoint("RIGHT", -28 - room, 0)
    if item then
        r.star:Show()
        if ns.Wished(row.id) then r.star.t:SetVertexColor(1, 0.82, 0, 1) else r.star.t:SetVertexColor(1, 1, 1, 0.16) end
    else r.star:Hide() end
end

-- Lista przedmiotow. go(place): przejscie do zrodla, open(key): otwarcie tabeli z wiersza-odnosnika
function ns.ItemList(parent, go, open)
    local l = ns.List(parent, ROW, create, paint)
    l.enter = function(row, e)
        if e.row.id then tip(row, e) elseif e.place then ns.Tip(row, e.row.name, "Klik: pokaz na mapie") end
    end
    l.click = function(e, button, row)
        local r = e.row
        if r.kind == "link" then return open(r.link) end
        if not r.id then
            if e.place then go(e.place) end
            return
        end
        if IsModifiedClick("CHATLINK") then chat(r)
        elseif IsModifiedClick("DRESSUP") then
            local id = r.item or tonumber(r.icon)
            if id then DressUpItemLink(itemLink(id)) end
        elseif button == "RightButton" then ns.ToggleWish(r, e.key)
        elseif e.place then go(e.place, r.id)
        elseif e.jump then open(e.jump, r.id) end
    end
    l.lit = function(e) return e and l.mark and e.row.id == l.mark end

    -- porownanie z noszonym po wcisnieciu Shift nad wierszem
    l:SetScript("OnUpdate", function(self)
        local shift = IsShiftKeyDown() and true or false
        if shift == self.shift then return end
        self.shift = shift
        for _, r in ipairs(self.rows) do if r.hover and r.e then self.enter(r, r.e) end end
    end)
    return l
end

-- Wpisy listy z tabeli; mine: bez przedmiotow nie dla mojej klasy (i bez pustych naglowkow)
function ns.Entries(key, mine)
    local out = {}
    local t = ns.Table(key)
    if not t then return out, 0 end
    local hidden, head = 0, nil
    for _, r in ipairs(t) do
        if r.kind == "head" then head = r
        elseif mine and not ns.ForMe(r) then hidden = hidden + 1
        else
            if head then out[#out + 1] = { row = head, key = key } head = nil end
            out[#out + 1] = { row = r, key = key }
        end
    end
    return out, hidden
end
