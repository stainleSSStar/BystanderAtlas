-- BystanderAtlas - mapa instancji i klikalne znaczniki
local _, ns = ...

local ipairs, max, floor = ipairs, math.max, math.floor
local MAPS = "Interface\\AddOns\\BystanderAtlas\\maps\\"
local COLOR = { boss = { 1, 0.27, 0.27 }, gate = { 0.45, 0.55, 1 }, npc = { 0.75, 0.75, 0.75 }, misc = { 0.4, 0.8, 0.4 }, info = { 0.95, 0.6, 0.2 } }
ns.LINE_COLOR = COLOR

-- select(line): klik znacznika, hover(line albo nil): kursor nad znacznikiem
function ns.CreateMap(parent, select, hover)
    local m = CreateFrame("Frame", nil, parent)
    ns.Skin(m, 1)
    m.image = m:CreateTexture(nil, "BORDER")
    m.image:SetPoint("TOPLEFT", 1, -1)
    m.image:SetPoint("BOTTOMRIGHT", -1, 1)
    m.marks = {}

    local function newMark()
        local b = CreateFrame("Button", nil, m)
        b.fill = b:CreateTexture(nil, "BORDER")
        b.fill:SetAllPoints()
        b.fill:SetTexture(ns.MEDIA .. "dot")
        b.ring = b:CreateTexture(nil, "ARTWORK")
        b.ring:SetAllPoints()
        b.ring:SetTexture(ns.MEDIA .. "ring")
        b.wish = b:CreateTexture(nil, "OVERLAY")
        b.wish:SetTexture(ns.MEDIA .. "star")
        b.wish:SetVertexColor(1, 0.82, 0)
        b.wish:SetPoint("CENTER", b, "TOPRIGHT", -2, -2)
        b.label = ns.Text(b, 12, "CENTER")
        b.label:SetPoint("CENTER", 0, 0)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnClick", function(self) select(self.line) end)
        b:SetScript("OnEnter", function(self)
            hover(self.line)
            local lines = ns.maps[m.map]
            local first, last = ns.Group(m.map, self.line)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local c = COLOR[self.kind] or COLOR.npc
            GameTooltip:SetText(lines[first].t, c[1], c[2], c[3])
            for i = first + 1, last do GameTooltip:AddLine(lines[i].t, 0.85, 0.85, 0.85) end
            local key = ns.LineLoot(m.map, first)
            if key and self.kind == "boss" then
                local v = ns.Pick(key, ns.db.diff)
                local n = 0
                for _, r in ipairs(ns.Table(v[2]) or {}) do
                    if r.id then
                        n = n + 1
                        if ns.Wished(r.id) then GameTooltip:AddLine("Chcesz: " .. r.name, 1, 0.82, 0) end
                    end
                end
                GameTooltip:AddLine(("Klik: loot (%d)"):format(n) .. (v[1] ~= "" and ", " .. v[1] or ""), 0.5, 0.5, 0.5)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() hover(nil) GameTooltip:Hide() end)
        return b
    end

    -- size: bok kwadratu mapy, chosen i over: pierwszy wiersz grupy wybranej i wskazanej na liscie
    function m:Draw(map, inst, chosen, over)
        local size = self:GetWidth() - 2
        if map ~= self.map then
            self.image:SetTexture(nil)
            self.image:SetTexture(MAPS .. map)
            self.map = map
        end
        local d = max(17, floor(size / 512 * 21 + 0.5))
        local lines, n = ns.maps[map], 0
        for _, spot in ipairs(lines.marks) do
            local kind = ns.MarkKind(map, spot[4])
            if kind == "boss" or ns.db.all then
                n = n + 1
                local b = self.marks[n]
                if not b then
                    b = newMark()
                    self.marks[n] = b
                end
                b.line, b.kind = spot[4], kind
                b:SetWidth(d)
                b:SetHeight(d)
                b:ClearAllPoints()
                b:SetPoint("CENTER", self, "TOPLEFT", 1 + spot[2] * size / 512, -1 - spot[3] * size / 512)
                b.label:SetText(spot[1])
                b.label:SetFont(ns.FONT, floor(d * (#spot[1] > 1 and 0.6 or 0.68)), "OUTLINE")
                local c, dead, key = COLOR[kind] or COLOR.npc, false, nil
                local first, last = ns.Group(map, spot[4])
                for i = first, last do
                    if lines[i].k == "boss" and lines[i].npc then dead = dead or ns.IsDead(lines[i], inst) end
                    if not key and lines[i].loot and ns.HasWish(lines[i].loot) then key = lines[i].loot end
                end
                local on, near = chosen == spot[4], over == spot[4]
                if on then b.fill:SetVertexColor(c[1] * 0.75, c[2] * 0.75, c[3] * 0.75, 1)
                elseif near then b.fill:SetVertexColor(c[1] * 0.45, c[2] * 0.45, c[3] * 0.45, 1)
                else b.fill:SetVertexColor(0, 0, 0, 0.88) end
                if on or near then b.ring:SetVertexColor(1, 1, 1, 1) else b.ring:SetVertexColor(c[1], c[2], c[3], 1) end
                b.label:SetTextColor(1, 1, 1)
                -- zabity: szary, ale nieprzezroczysty, bo pod spodem jest numer narysowany na mapie
                if dead and not on and not near then
                    b.fill:SetVertexColor(0.13, 0.13, 0.14, 1)
                    b.ring:SetVertexColor(0.34, 0.34, 0.36, 1)
                    b.label:SetTextColor(0.5, 0.5, 0.52)
                end
                b:SetFrameLevel(self:GetFrameLevel() + (on and 6 or near and 5 or kind == "boss" and 4 or 3))
                b.wish:SetWidth(d * 0.6)
                b.wish:SetHeight(d * 0.6)
                if key then b.wish:Show() else b.wish:Hide() end
                b:Show()
            end
        end
        for i = n + 1, #self.marks do self.marks[i]:Hide() end
    end
    return m
end
