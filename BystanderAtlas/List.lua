-- BystanderAtlas - przewijana lista: rysuje tylko widoczne wiersze
local _, ns = ...

local floor, max, min = math.floor, math.max, math.min
local BAR = 7

-- create(row) robi elementy wiersza, paint(row, wpis) je wypelnia.
-- Pola do ustawienia: click(wpis, przycisk, wiersz), enter(wiersz, wpis), leave(), lit(wpis)
function ns.List(parent, rowH, create, paint)
    local l = CreateFrame("Frame", nil, parent)
    l.rows, l.data, l.offset, l.rowH = {}, {}, 0, rowH
    l:EnableMouseWheel(true)

    local bar = CreateFrame("Button", nil, l)
    l.bar = bar
    bar:SetWidth(BAR)
    bar.thumb = bar:CreateTexture(nil, "ARTWORK")
    bar.thumb:SetAllPoints()
    bar.thumb:SetTexture(0.42, 0.42, 0.45, 1)
    bar:SetFrameLevel(l:GetFrameLevel() + 5)
    bar:Hide()

    function l:Visible() return max(1, floor(self:GetHeight() / self.rowH)) end

    function l:Scroll(to)
        to = max(0, min(floor(to + 0.5), #self.data - self:Visible()))
        if to == self.offset then return end
        self.offset = to
        self:Draw()
    end

    -- Pokazuje wpis, gdy jest poza widokiem
    function l:Reveal(i)
        local n = self:Visible()
        if i <= self.offset then self:Scroll(i - 1) elseif i > self.offset + n then self:Scroll(i - n) end
    end

    function l:SetData(data, keep)
        self.data = data
        if not keep then self.offset = 0 end
        self:Draw()
    end

    local function hover(row)
        row.hover = true
        row.back:SetTexture(1, 1, 1, 0.1)
        if l.enter and row.e then l.enter(row, row.e) end
    end

    local function newRow()
        local r = CreateFrame("Button", nil, l)
        r:SetHeight(l.rowH)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r.back = r:CreateTexture(nil, "BACKGROUND")
        r.back:SetAllPoints()
        r:SetScript("OnEnter", hover)
        r:SetScript("OnLeave", function(self)
            self.hover = nil
            GameTooltip:Hide()
            if l.leave then l.leave() end
            l:Shade(self)
        end)
        r:SetScript("OnClick", function(self, button) if self.e and l.click then l.click(self.e, button, self) end end)
        create(r)
        return r
    end

    function l:Shade(r)
        if r.hover then r.back:SetTexture(1, 1, 1, 0.1)
        elseif self.lit and self.lit(r.e) then r.back:SetTexture(0.55, 0.1, 0.1, 0.75)
        else r.back:SetTexture(0, 0, 0, 0) end
    end

    function l:Draw()
        local n, total = self:Visible(), #self.data
        self.offset = max(0, min(self.offset, total - n))
        local scroll = total > n
        for i = 1, n do
            local r, e = self.rows[i], self.data[self.offset + i]
            if e then
                if not r then
                    r = newRow()
                    self.rows[i] = r
                end
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", 0, -(i - 1) * self.rowH)
                r:SetPoint("RIGHT", scroll and -BAR - 2 or 0, 0)
                r.e = e
                paint(r, e)
                self:Shade(r)
                r:Show()
                if r.hover and self.enter then self.enter(r, e) end
            elseif r then r.e = nil r:Hide() end
        end
        for i = n + 1, #self.rows do self.rows[i].e = nil self.rows[i]:Hide() end
        if scroll then
            local h = self:GetHeight()
            local size = max(18, h * n / total)
            bar:SetHeight(size)
            bar:ClearAllPoints()
            bar:SetPoint("TOPRIGHT", 0, -(h - size) * self.offset / (total - n))
            bar.room = h - size
            bar:Show()
        else bar:Hide() end
    end

    l:SetScript("OnMouseWheel", function(self, way) self:Scroll(self.offset - way * (IsShiftKeyDown() and self:Visible() or 3)) end)
    l:SetScript("OnSizeChanged", function(self) self:Draw() end)
    bar:SetScript("OnMouseDown", function(self)
        local _, y = GetCursorPosition()
        self.from, self.start = y / self:GetEffectiveScale(), l.offset
        self:SetScript("OnUpdate", function(b)
            local _, now = GetCursorPosition()
            if b.room > 0 then l:Scroll(b.start + (b.from - now / b:GetEffectiveScale()) / b.room * (#l.data - l:Visible())) end
        end)
    end)
    bar:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    bar:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    bar:SetScript("OnEnter", function(self) self.thumb:SetTexture(1, 0.3, 0.3, 1) end)
    bar:SetScript("OnLeave", function(self) self.thumb:SetTexture(0.42, 0.42, 0.45, 1) end)
    return l
end
