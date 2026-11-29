--[[
    Korum Provisions - the Korum look

    The kit of Korum Facilities (the Korum standard): rounded surfaces (nine-slice), pills, switches with a knob, cards with an
    upper-case title and a teal tick, buttons with the teal accent. The textures (Media/Icons/*.tga) are white on transparent and
    take their colour when drawn.
]]

local addonName, KP = ...
local Kit = {}
KP.Kit = Kit

Kit.COLORS = {
    accent = {0.25, 0.85, 0.80},
    accentBright = {0.40, 1.00, 0.95},
    accentDark = {0.15, 0.55, 0.50},
    bgDarkest = {0.025, 0.045, 0.055},
    bgDark = {0.035, 0.065, 0.078},
    bgMedium = {0.055, 0.095, 0.11},
    sidebarHover = {0.055, 0.095, 0.105},
    textBright = {1, 1, 1},
    textWhite = {0.95, 0.95, 0.97},
    textGray = {0.70, 0.71, 0.75},
    textMuted = {0.52, 0.53, 0.58},
    textDark = {0.35, 0.36, 0.40},
    success = {0.35, 0.85, 0.45},
    warning = {1.00, 0.75, 0.30},
    gold = {1.00, 0.82, 0.20},
    error = {0.95, 0.35, 0.35},
    blue = {0.35, 0.65, 0.95},
    purple = {0.70, 0.45, 0.95},
    border = {0.16, 0.28, 0.31},
}
local C = Kit.COLORS

Kit.ICON_DIR = "Interface\\AddOns\\KorumProvisions\\Media\\Icons\\"
Kit.LOGO = "Interface\\AddOns\\KorumProvisions\\Media\\logo"
function Kit.Icon(name) return Kit.ICON_DIR .. name end
local function Icon(name) return Kit.ICON_DIR .. name end

function Kit.Font()
    if not Kit.font then
        local f = GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()
        Kit.font = f or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    end
    return Kit.font
end

function Kit.Text(parent, size, color, justify, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(Kit.Font(), size or 11, "")
    local c = color or C.textWhite
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function Click()
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
        pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
end

-- 12.345 -> "12.345" (separador de milhar)
function Kit.Number(n)
    local s = string.format("%.0f", math.floor(tonumber(n) or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
    return (out:gsub("^%.", ""))
end

-- ouro em texto curto e colorido: "12.345g 40s"
function Kit.Gold(copper)
    copper = math.floor(tonumber(copper) or 0)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then return string.format("|cffffd100%sg|r |cffc0c0c8%.0fs|r", Kit.Number(g), s) end
    if s > 0 then return string.format("|cffc0c0c8%.0fs %.0fc|r", s, c) end
    return string.format("|cffb87333%.0fc|r", c)
end

function Kit.ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return {c.r, c.g, c.b} end
    return {0.8, 0.8, 0.8}
end

-- ----------------------------------------------------------------------------
-- Fatias: um quadro arredondado a partir de uma textura 64x64 (como no Leveling)
-- ----------------------------------------------------------------------------
function Kit.NineSlice(parent, path, corner, tx, ty, layer, sublevel, rect)
    local slice = {parts = {}, corner = corner or 8, shown = true}
    rect = rect or parent
    tx, ty = tx or 0.25, ty or 0.25
    local coords = {
        {0, tx, 0, ty}, {tx, 1 - tx, 0, ty}, {1 - tx, 1, 0, ty},
        {0, tx, ty, 1 - ty}, {tx, 1 - tx, ty, 1 - ty}, {1 - tx, 1, ty, 1 - ty},
        {0, tx, 1 - ty, 1}, {tx, 1 - tx, 1 - ty, 1}, {1 - tx, 1, 1 - ty, 1},
    }
    for i = 1, 9 do
        local tex = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
        tex:SetTexture(path)
        tex:SetTexCoord(coords[i][1], coords[i][2], coords[i][3], coords[i][4])
        slice.parts[i] = tex
    end
    local p = slice.parts
    p[1]:SetPoint("TOPLEFT", rect, "TOPLEFT", 0, 0)
    p[3]:SetPoint("TOPRIGHT", rect, "TOPRIGHT", 0, 0)
    p[7]:SetPoint("BOTTOMLEFT", rect, "BOTTOMLEFT", 0, 0)
    p[9]:SetPoint("BOTTOMRIGHT", rect, "BOTTOMRIGHT", 0, 0)
    p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
    p[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT"); p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
    p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
    p[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT"); p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
    p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT")

    function slice:SetCorner(px)
        self.corner = px
        for _, i in ipairs({1, 3, 7, 9}) do self.parts[i]:SetSize(px, px) end
    end
    function slice:SetColor(r, g, b, a)
        self.color = {r, g, b, a or 1}
        for _, tex in ipairs(self.parts) do tex:SetVertexColor(r, g, b, a or 1) end
    end
    function slice:SetShown(shown)
        self.shown = shown and true or false
        for _, tex in ipairs(self.parts) do tex:SetShown(self.shown) end
    end
    slice:SetCorner(slice.corner)
    return slice
end

-- Pílula (cápsula) de uma textura 64x32: pontas redondas e meio esticado
function Kit.ThreeSlice(owner, path, layer, sublevel)
    local slice = {shown = true}
    local function Part(l, r)
        local tex = owner:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
        tex:SetTexture(path)
        tex:SetTexCoord(l, r, 0, 1)
        return tex
    end
    slice.left, slice.mid, slice.right = Part(0, 0.25), Part(0.25, 0.75), Part(0.75, 1)
    slice.parts = {slice.left, slice.mid, slice.right}
    slice.left:SetPoint("TOPRIGHT", slice.mid, "TOPLEFT")
    slice.left:SetPoint("BOTTOMRIGHT", slice.mid, "BOTTOMLEFT")
    slice.right:SetPoint("TOPLEFT", slice.mid, "TOPRIGHT")
    slice.right:SetPoint("BOTTOMLEFT", slice.mid, "BOTTOMRIGHT")
    function slice:SetCapWidth(w)
        self.left:SetWidth(w)
        self.right:SetWidth(w)
    end
    function slice:SetColor(r, g, b, a)
        self.color = {r, g, b, a or 1}
        for _, tex in ipairs(self.parts) do tex:SetVertexColor(r, g, b, a or 1) end
    end
    function slice:SetShown(shown)
        self.shown = shown and true or false
        for _, tex in ipairs(self.parts) do tex:SetShown(self.shown) end
    end
    return slice
end

local function Rounded(frame, corner, r, g, b, a, outlineAlpha, sublevel)
    local surface = Kit.NineSlice(frame, Icon("card"), corner or 6, nil, nil, "BACKGROUND", sublevel or 0)
    surface:SetColor(r, g, b, a)
    local outline
    if outlineAlpha then
        outline = Kit.NineSlice(frame, Icon("border"), corner or 6, nil, nil, "BORDER", sublevel or 0)
        outline:SetColor(1, 1, 1, outlineAlpha)
    end
    return surface, outline
end
Kit.Rounded = Rounded

local function PillIn(frame, height, layer, sublevel)
    local pill = Kit.ThreeSlice(frame, Icon("pill"), layer or "BACKGROUND", sublevel or 0)
    local cap = height / 2
    pill.mid:SetPoint("TOPLEFT", frame, "TOPLEFT", cap, 0)
    pill.mid:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -cap, 0)
    pill:SetCapWidth(cap)
    return pill
end
Kit.PillIn = PillIn

local function Circle(owner, anchor, size, layer, sublevel)
    local dot = Kit.ThreeSlice(owner, Icon("pill"), layer or "ARTWORK", sublevel or 0)
    dot.mid:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    dot.mid:SetSize(0.01, size)
    dot:SetCapWidth(size / 2)
    return dot
end

-- ----------------------------------------------------------------------------
-- Barra de rolagem fina
-- ----------------------------------------------------------------------------
function Kit.ScrollBar(scrollFrame, width, color)
    width = width or 5
    color = color or C.accent
    local bar = CreateFrame("Frame", nil, scrollFrame:GetParent())
    bar:SetWidth(width)
    bar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 5, 0)
    bar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 5, 0)
    bar:EnableMouse(true)
    bar.track = bar:CreateTexture(nil, "BACKGROUND")
    bar.track:SetAllPoints()
    bar.track:SetColorTexture(1, 1, 1, 0.06)
    local thumb = CreateFrame("Button", nil, bar)
    thumb:SetWidth(width)
    thumb:SetPoint("TOP", bar, "TOP", 0, 0)
    thumb:SetHeight(20)
    thumb.tex = thumb:CreateTexture(nil, "ARTWORK")
    thumb.tex:SetAllPoints()
    thumb.tex:SetColorTexture(color[1], color[2], color[3], 0.55)

    function bar:Refresh()
        local range = scrollFrame:GetVerticalScrollRange() or 0
        if range <= 0.5 then
            if (scrollFrame:GetVerticalScroll() or 0) ~= 0 then scrollFrame:SetVerticalScroll(0) end
            self:Hide()
            return
        end
        self:Show()
        local current = scrollFrame:GetVerticalScroll() or 0
        if current > range then current = range; scrollFrame:SetVerticalScroll(range) end
        local trackHeight = self:GetHeight() or 0
        local view = scrollFrame:GetHeight() or 1
        local thumbHeight = math.max(16, trackHeight * view / (view + range))
        thumb:SetHeight(thumbHeight)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", self, "TOP", 0, -(trackHeight - thumbHeight) * (current / range))
    end
    local function ScrollBy(delta)
        local range = scrollFrame:GetVerticalScrollRange() or 0
        local target = (scrollFrame:GetVerticalScroll() or 0) + delta
        scrollFrame:SetVerticalScroll(math.max(0, math.min(range, target)))
        bar:Refresh()
    end
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(_, delta) ScrollBy(-delta * 40) end)
    bar:EnableMouseWheel(true)
    bar:SetScript("OnMouseWheel", function(_, delta) ScrollBy(-delta * 40) end)
    scrollFrame:HookScript("OnScrollRangeChanged", function() bar:Refresh() end)
    scrollFrame:HookScript("OnVerticalScroll", function() bar:Refresh() end)
    scrollFrame:HookScript("OnSizeChanged", function() bar:Refresh() end)
    thumb:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        local _, cursorY = GetCursorPosition()
        self.dragFrom = cursorY / (self:GetEffectiveScale() or 1)
        self.scrollFrom = scrollFrame:GetVerticalScroll() or 0
        self:SetScript("OnUpdate", function(s)
            if not IsMouseButtonDown("LeftButton") then s:SetScript("OnUpdate", nil) return end
            local _, y = GetCursorPosition()
            y = y / (s:GetEffectiveScale() or 1)
            local range = scrollFrame:GetVerticalScrollRange() or 0
            local free = (bar:GetHeight() or 1) - s:GetHeight()
            if free > 0 and range > 0 then
                scrollFrame:SetVerticalScroll(math.max(0, math.min(range, s.scrollFrom + (s.dragFrom - y) * range / free)))
                bar:Refresh()
            end
        end)
    end)
    thumb:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    thumb:SetScript("OnEnter", function(self) self.tex:SetColorTexture(color[1], color[2], color[3], 0.95) end)
    thumb:SetScript("OnLeave", function(self) self.tex:SetColorTexture(color[1], color[2], color[3], 0.55) end)
    bar:SetAlpha(0.8)
    bar:Hide()
    return bar
end

-- ----------------------------------------------------------------------------
-- Cartão com título em maiúsculas
-- ----------------------------------------------------------------------------
Kit.CARD_PAD = 12

-- Upper case that also takes the accented letters of Portuguese (string.upper only knows A-Z)
local ACCENTS = {["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó",
    ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç"}
function Kit.Upper(text)
    text = string.upper(text or "")
    for low, up in pairs(ACCENTS) do text = text:gsub(low, up) end
    return text
end

function Kit.Card(parent, y, width, title, contentHeight)
    local height = contentHeight + 44
    local card = CreateFrame("Frame", nil, parent)
    card:SetSize(width, height)
    card:SetPoint("TOPLEFT", 8, y)
    Rounded(card, 8, 1, 1, 1, 0.035, 0.07)
    local tick = card:CreateTexture(nil, "ARTWORK")
    tick:SetSize(2, 12)
    tick:SetPoint("TOPLEFT", 12, -12)
    tick:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.9)
    local t = Kit.Text(card, 10, C.textWhite)
    t:SetPoint("TOPLEFT", 20, -12)
    t:SetText(Kit.Upper(title))
    local line = card:CreateTexture(nil, "ARTWORK")
    line:SetTexture(Icon("divider"))
    line:SetHeight(8)
    line:SetPoint("LEFT", t, "RIGHT", 8, 0)
    line:SetPoint("RIGHT", card, "TOPRIGHT", -12, -17)
    line:SetVertexColor(1, 1, 1, 0.18)
    card.title = t
    card.content = CreateFrame("Frame", nil, card)
    card.content:SetPoint("TOPLEFT", Kit.CARD_PAD, -36)
    card.content:SetPoint("BOTTOMRIGHT", -Kit.CARD_PAD, Kit.CARD_PAD)
    card.contentWidth = width - Kit.CARD_PAD * 2
    card.content.contentWidth = card.contentWidth
    return card, y - height - 10
end

-- ----------------------------------------------------------------------------
-- Controles
-- ----------------------------------------------------------------------------
function Kit.Toggle(parent, y, label, desc, getValue, setValue)
    local width = parent.contentWidth or 460
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 38)
    row:SetPoint("TOPLEFT", 0, y)
    local text = Kit.Text(row, 11, C.textWhite)
    text:SetPoint("TOPLEFT", 0, -4)
    text:SetWidth(width - 70)
    text:SetText(label)
    row.label = text
    local sub = Kit.Text(row, 10, C.textMuted)
    sub:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -2)
    sub:SetWidth(width - 70)
    sub:SetText(desc or "")
    row.desc = sub

    local track = CreateFrame("Frame", nil, row)
    track:SetSize(44, 22)
    track:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    track.pill = PillIn(track, 22, "BACKGROUND")
    local knob = CreateFrame("Frame", nil, track)
    knob:SetSize(18, 18)
    knob:SetFrameLevel(track:GetFrameLevel() + 1)
    knob.dot = Circle(knob, knob, 18, "ARTWORK")

    local hovered = false
    function row:Sync()
        local on = getValue() and true or false
        knob:ClearAllPoints()
        if on then
            track.pill:SetColor(C.accent[1], C.accent[2], C.accent[3], hovered and 1 or 0.85)
            knob:SetPoint("RIGHT", track, "RIGHT", -2, 0)
            knob.dot:SetColor(1, 1, 1, 1)
        else
            track.pill:SetColor(1, 1, 1, hovered and 0.2 or 0.12)
            knob:SetPoint("LEFT", track, "LEFT", 2, 0)
            knob.dot:SetColor(0.8, 0.81, 0.85, 1)
        end
        self.on = on
    end
    row:EnableMouse(true)
    row:SetScript("OnEnter", function() hovered = true; row:Sync() end)
    row:SetScript("OnLeave", function() hovered = false; row:Sync() end)
    row:SetScript("OnMouseUp", function()
        setValue(not getValue())
        row:Sync()
        Click()
    end)
    row.Click = function() setValue(not getValue()); row:Sync() end
    row:Sync()
    return row, y - 42
end

function Kit.Button(parent, width, height, text, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height or 24)
    local surface, outline = Rounded(btn, 6, 1, 1, 1, 0.07, 0.1)
    local label = Kit.Text(btn, 11, C.textWhite, "CENTER")
    label:SetPoint("CENTER")
    label:SetText(text)
    btn.label, btn.surface, btn.outline = label, surface, outline
    local need = (label.GetStringWidth and label:GetStringWidth() or 0) + 24
    if need > width then btn:SetWidth(need) end
    btn.enabledState = true
    local function Paint(hover)
        if not btn.enabledState then
            surface:SetColor(1, 1, 1, 0.03)
            outline:SetColor(1, 1, 1, 0.05)
            label:SetTextColor(C.textDark[1], C.textDark[2], C.textDark[3])
        elseif hover or btn.accent then
            surface:SetColor(C.accent[1], C.accent[2], C.accent[3], hover and 0.28 or 0.16)
            outline:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.6)
            label:SetTextColor(C.accentBright[1], C.accentBright[2], C.accentBright[3])
        else
            surface:SetColor(1, 1, 1, 0.07)
            outline:SetColor(1, 1, 1, 0.1)
            label:SetTextColor(C.textWhite[1], C.textWhite[2], C.textWhite[3])
        end
    end
    btn.Paint = Paint
    function btn:SetLabel(t) label:SetText(t) end
    function btn:SetEnabledState(on)
        self.enabledState = on and true or false
        if on then self:Enable() else self:Disable() end
        Paint(false)
    end
    function btn:SetAccent(on) self.accent = on; Paint(false) end
    btn:SetScript("OnEnter", function() Paint(true) end)
    btn:SetScript("OnLeave", function() Paint(false) end)
    btn:SetScript("OnClick", function()
        if not btn.enabledState then return end
        if onClick then onClick() end
        Click()
    end)
    Paint(false)
    return btn
end

function Kit.Input(parent, width, onEnter, numeric)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(width, 24)
    box:SetAutoFocus(false)
    if box.SetFontObject and _G.ChatFontNormal then box:SetFontObject(_G.ChatFontNormal) end
    box:SetFont(Kit.Font(), 11, "")
    box:SetTextColor(C.textWhite[1], C.textWhite[2], C.textWhite[3])
    box:SetTextInsets(8, 8, 0, 0)
    if numeric and box.SetNumeric then box:SetNumeric(true) end
    local surface, outline = Rounded(box, 6, 0, 0, 0, 0.35, 0.12)
    box:SetScript("OnEditFocusGained", function() outline:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.7) end)
    box:SetScript("OnEditFocusLost", function() outline:SetColor(1, 1, 1, 0.12) end)
    box:SetScript("OnEnterPressed", function(self)
        if onEnter then onEnter(self:GetText()) end
        self:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return box
end

-- Escolha entre poucas opções, em pílulas lado a lado
function Kit.Segmented(parent, y, options, getValue, setValue)
    local width = parent.contentWidth or 460
    local gap = 6
    local w = math.floor((width - gap * (#options - 1)) / #options)
    local seg = {buttons = {}}
    for i, opt in ipairs(options) do
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(w, 26)
        b:SetPoint("TOPLEFT", (i - 1) * (w + gap), y)
        b.surface, b.outline = Rounded(b, 6, 1, 1, 1, 0.06, 0.1)
        b.label = Kit.Text(b, 10, opt.color or C.textGray, "CENTER")
        b.label:SetPoint("CENTER")
        b.label:SetText(opt.label)
        b.value = opt.value
        b:SetScript("OnClick", function()
            setValue(opt.value)
            seg:Sync()
            Click()
        end)
        seg.buttons[i] = b
    end
    function seg:Sync()
        local cur = getValue()
        for _, b in ipairs(self.buttons) do
            if b.value == cur then
                b.surface:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.22)
                b.outline:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.7)
            else
                b.surface:SetColor(1, 1, 1, 0.06)
                b.outline:SetColor(1, 1, 1, 0.1)
            end
        end
    end
    seg:Sync()
    return seg, y - 34
end


-- A number with its words and a "-" and a "+" beside it (an edit box drew no text on the Forever's settings page): get() -> n,
-- set(n); step: what one click adds (Shift: ten times that). Returns the row and the next y.
function Kit.NumberRow(parent, y, label, getValue, setValue, step)
    step = step or 1
    local width = parent.contentWidth or 460
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 28)
    row:SetPoint("TOPLEFT", 0, y)
    row.label = Kit.Text(row, 11, C.textWhite)
    row.label:SetPoint("LEFT", 0, 0)
    row.label:SetText(label)
    local function Change(sign)
        local by = step * ((IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1)
        setValue(math.max(0, (tonumber(getValue()) or 0) + sign * by))
        row:Sync()
    end
    local plus = Kit.Button(row, 26, 24, "+", function() Change(1) end)
    plus:SetPoint("RIGHT", 0, 0)
    local value = CreateFrame("Frame", nil, row)
    value:SetSize(64, 24)
    value:SetPoint("RIGHT", plus, "LEFT", -4, 0)
    Rounded(value, 6, 0, 0, 0, 0.35, 0.12)
    value.text = Kit.Text(value, 12, C.textWhite, "CENTER")
    value.text:SetPoint("CENTER")
    local minus = Kit.Button(row, 26, 24, "-", function() Change(-1) end)
    minus:SetPoint("RIGHT", value, "LEFT", -4, 0)
    -- the mouse wheel over the number changes it too
    value:EnableMouseWheel(true)
    value:SetScript("OnMouseWheel", function(_, delta) Change(delta > 0 and 1 or -1) end)
    function row:Sync() value.text:SetText(tostring(tonumber(getValue()) or 0)) end
    row.value, row.plus, row.minus = value, plus, minus
    row:Sync()
    return row, y - 34
end
