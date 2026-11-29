--[[
    Korum Provisions - the settings page

    One page in the game's settings (Options > AddOns > Korum Provisions), also opened by /kp opcoes and by a right click on the
    tab of the strip. Korum's look: a header with the logo, and cards with an upper-case title (Kit.lua).

        Buffs do leveling      on, warning, icons, sound
        Quantidades            hours of play per session (what "have/recommended" counts on), the druid's table, the Forever list
        Seus itens             items of the player's in a slot instead of the table's (up to 3, dropped from the bags on the
                               squares), and whether the slot is on the strip at all
        Reabastecer            drink, food, ammunition, and whether the buffs of the table are bought too
]]

local addonName, KP = ...
local Kit = KP.Kit
local C = Kit.COLORS
local O = {}
KP.Options = O

local WIDTH = 600
local T = KP.T

local function Buffs() return KP.Buffs end
local function S()
    local p = KP.db.profile
    p.buffs = p.buffs or {}
    return p.buffs
end
local function W() return KP.Restock and KP.Restock.Wants() or {} end
local function Redraw() if Buffs() then Buffs():Refresh() end end

function O:Build()
    if self.panel then return self.panel end
    local p = CreateFrame("Frame")
    p.name = "Korum Provisions"
    local scroll = CreateFrame("ScrollFrame", nil, p)
    scroll:SetPoint("TOPLEFT", 0, -4)
    scroll:SetPoint("BOTTOMRIGHT", -16, 4)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH + 30, 900)
    scroll:SetScrollChild(content)
    local bar = Kit.ScrollBar(scroll, 5)
    local outer = p
    p = content
    local syncs = {}
    local function Keep(row) syncs[#syncs + 1] = row end

    -- the header: the logo, the name, one line of what it is
    local logo = p:CreateTexture(nil, "ARTWORK")
    logo:SetSize(28, 28)
    logo:SetPoint("TOPLEFT", 14, -12)
    logo:SetTexture(Kit.LOGO)
    local title = Kit.Text(p, 18, C.textWhite)
    title:SetPoint("LEFT", logo, "RIGHT", 10, 1)
    title:SetText("|cff40d9ceKorum|r Provisions")
    local sub = Kit.Text(p, 11, C.textGray)
    sub:SetPoint("TOPLEFT", 16, -48)
    sub:SetWidth(WIDTH)
    sub:SetWordWrap(true)
    sub:SetText(T("o_sub"))

    -- the cards start under the line of what it is, however many lines it takes
    local y = -48 - math.max(14, math.ceil(sub.GetStringHeight and sub:GetStringHeight() or 14)) - 14
    -- Buffs do leveling
    local card, rowY
    card, y = Kit.Card(p, y, WIDTH, T("o_card_buffs"), 6 * 42)
    rowY = 0
    local row
    row, rowY = Kit.Toggle(card.content, rowY, T("o_on"), T("o_onD"),
        function() return S().enabled ~= false end, function(v) if Buffs() then Buffs():SetEnabled(v) else S().enabled = v end end)
    Keep(row)
    row, rowY = Kit.Toggle(card.content, rowY, T("o_warn"), T("o_warnD"),
        function() return S().warn ~= false end, function(v) S().warn = v and true or false end)
    Keep(row)
    row, rowY = Kit.Toggle(card.content, rowY, T("o_hud"), T("o_hudD"),
        function() return S().hud ~= false end, function(v) S().hud = v and true or false; Redraw() end)
    Keep(row)
    row, rowY = Kit.Toggle(card.content, rowY, T("o_sound"), T("o_soundD"),
        function() return S().sound ~= false end, function(v) S().sound = v and true or false end)
    Keep(row)
    row, rowY = Kit.Toggle(card.content, rowY, T("o_only_missing"), T("o_only_missingD"),
        function() return S().onlyMissing == true end, function(v) S().onlyMissing = v and true or false; Redraw() end)
    Keep(row)
    row, rowY = Kit.Toggle(card.content, rowY, T("o_queue"), T("o_queueD"),
        function() return S().queueWarn ~= false end, function(v) S().queueWarn = v and true or false end)
    Keep(row)

    -- Quantidades
    card, y = Kit.Card(p, y, WIDTH, T("o_card_amounts"), 16 + 34 + 18 + 34 + 22 + 34 + 34 + 34)
    rowY = 0
    local hoursLabel = Kit.Text(card.content, 11, C.textWhite)
    hoursLabel:SetPoint("TOPLEFT", 0, rowY)
    hoursLabel:SetText(T("o_hours"))
    rowY = rowY - 18
    local seg
    seg, rowY = Kit.Segmented(card.content, rowY, {
        {label = "1 h", value = 1}, {label = "2 h", value = 2}, {label = "3 h", value = 3}, {label = "4 h", value = 4}, {label = "6 h", value = 6},
    }, function() return tonumber(S().hours) or 2 end, function(v) S().hours = v; Redraw() end)
    Keep(seg)
    local spareLabel = Kit.Text(card.content, 11, C.textWhite)
    spareLabel:SetPoint("TOPLEFT", 0, rowY)
    spareLabel:SetText(T("o_spare"))
    rowY = rowY - 18
    seg, rowY = Kit.Segmented(card.content, rowY, {
        {label = T("o_spare_none"), value = 0}, {label = "+1", value = 1}, {label = "+2", value = 2}, {label = "+3", value = 3},
    }, function() return tonumber(S().reserve) or 2 end, function(v) S().reserve = v; Redraw() end)
    Keep(seg)
    local druidLabel = Kit.Text(card.content, 11, C.textWhite)
    druidLabel:SetPoint("TOPLEFT", 0, rowY)
    druidLabel:SetText(T("o_druid"))
    rowY = rowY - 18
    seg, rowY = Kit.Segmented(card.content, rowY, {
        {label = T("o_druid_auto"), value = "auto"}, {label = T("o_druid_feral"), value = "feral"}, {label = T("o_druid_caster"), value = "caster"},
    }, function() return S().druid or "auto" end, function(v) S().druid = (v ~= "auto") and v or nil; Redraw() end)
    Keep(seg)
    row, rowY = Kit.NumberRow(card.content, rowY, T("o_potions"), function() return tonumber(S().potions) or 5 end,
        function(n) S().potions = n; Redraw() end, 1)
    Keep(row)
    local list = Kit.Button(card.content, 330, 26, T("o_effects"), function()
        if SlashCmdList and SlashCmdList.KORUMPROVISIONS then SlashCmdList.KORUMPROVISIONS("effects") end
    end)
    list:SetPoint("TOPLEFT", 0, rowY)

    -- Seus itens: per slot, up to three squares with the player's items (an item dropped on one, or clicked with it on the
    -- cursor, takes it; a right click takes it out), what the slot uses, Hide/Show and Default
    local ROW = 50
    local _, class = UnitClass and UnitClass("player")
    local slots = {"pot", "weapon", "food", "potion"}
    -- the pet's food only where the game tells the pet's happiness (without it the slot could never show)
    if class == "HUNTER" and GetPetHappiness then slots[#slots + 1] = "petfood" end
    card, y = Kit.Card(p, y, WIDTH, T("o_card_items"), 22 + #slots * ROW)
    rowY = 0
    local itemsNote = Kit.Text(card.content, 10, C.textMuted)
    itemsNote:SetPoint("TOPLEFT", 0, rowY)
    itemsNote:SetWidth(WIDTH - 24)
    itemsNote:SetWordWrap(true)
    itemsNote:SetText(T("o_items_note"))
    local extra = math.max(0, math.ceil((itemsNote.GetStringHeight and itemsNote:GetStringHeight() or 12) - 13))
    rowY = rowY - 22 - extra
    card:SetHeight(card:GetHeight() + extra)
    y = y - extra
    self.items = {}
    local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
    local function IconOf(item)
        return item and item.id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id) or nil
    end
    for _, slot in ipairs(slots) do
        local r = CreateFrame("Frame", nil, card.content)
        r:SetSize(WIDTH - 24, ROW - 6)
        r:SetPoint("TOPLEFT", 0, rowY)
        local default = Kit.Button(r, 90, 24, T("o_items_default"), function()
            local _, msg = Buffs() and Buffs():SetCustom(slot, nil)
            if msg then KP:Say(msg) end
            r:Sync()
        end)
        default:SetPoint("RIGHT", r, "RIGHT", 0, 0)
        local shown = Kit.Button(r, 90, 24, T("o_items_hide"), function()
            if Buffs() then Buffs():SetSlotShown(slot, not Buffs():SlotShown(slot)) end
            r:Sync()
        end)
        shown:SetPoint("RIGHT", default, "LEFT", -8, 0)
        r.squares = {}
        local function Take(i)
            if not (GetCursorInfo and Buffs()) then return end
            local kind, id = GetCursorInfo()
            if kind ~= "item" or not id then return end
            if ClearCursor then ClearCursor() end
            local _, msg = Buffs():SetCustom(slot, id, i)
            if msg then KP:Say(msg) end
            r:Sync()
        end
        for i = 1, (KP.Buffs and KP.Buffs.MAX_CHOICES or 3) do
            local sq = CreateFrame("Button", nil, r)
            sq:SetSize(36, 36)
            sq:SetPoint("LEFT", (i - 1) * 42, 0)
            sq.surface, sq.outline = Kit.Rounded(sq, 6, 0, 0, 0, 0.35, 0.2)
            sq.icon = sq:CreateTexture(nil, "ARTWORK")
            sq.icon:SetPoint("TOPLEFT", 3, -3)
            sq.icon:SetPoint("BOTTOMRIGHT", -3, 3)
            sq.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            sq.plus = Kit.Text(sq, 16, C.textWhite, "CENTER", "OVERLAY")
            sq.plus:SetPoint("CENTER", 0, 0)
            sq.plus:SetText("+")
            if sq.RegisterForClicks then sq:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
            sq:SetScript("OnReceiveDrag", function() Take(i) end)
            sq:SetScript("OnClick", function(_, button)
                local kind = GetCursorInfo and GetCursorInfo()
                if button == "RightButton" and kind ~= "item" then
                    if sq.item and Buffs() then
                        local _, msg = Buffs():SetCustom(slot, nil, i)
                        if msg then KP:Say(msg) end
                        r:Sync()
                    end
                    return
                end
                Take(i)
            end)
            sq:SetScript("OnEnter", function(self)
                sq.surface:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.25)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(T("slot_" .. slot), 1, 1, 1)
                if sq.item then
                    GameTooltip:AddLine(T("o_items_choice", i, KP.Buffs.ItemName(sq.item)), 0.8, 0.9, 1, true)
                    GameTooltip:AddLine(T("o_items_choiceD"), 0.7, 0.75, 0.8, true)
                else
                    GameTooltip:AddLine(T("o_items_drop"), 0.7, 0.75, 0.8, true)
                end
                GameTooltip:Show()
            end)
            sq:SetScript("OnLeave", function()
                sq.surface:SetColor(0, 0, 0, 0.35)
                GameTooltip:Hide()
            end)
            r.squares[i] = sq
        end
        local textX = (KP.Buffs and KP.Buffs.MAX_CHOICES or 3) * 42 + 6
        local label = Kit.Text(r, 11, C.textWhite)
        label:SetPoint("TOPLEFT", r, "TOPLEFT", textX, -4)
        label:SetPoint("RIGHT", shown, "LEFT", -12, 0)
        label:SetText(T("slot_" .. slot))
        local what = Kit.Text(r, 10, C.textGray)
        what:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -3)
        what:SetPoint("RIGHT", shown, "LEFT", -12, 0)
        what:SetWordWrap(true)
        function r:Sync()
            local B = Buffs()
            if not B then return end
            local own = B:CustomItems(slot) or {}
            local base = B:Plan(true)
            local table_item = base and base[slot]
            if table_item and table_item.none then table_item = nil end
            for i, sq in ipairs(self.squares) do
                local item = own[i]
                sq.item = item
                if item then
                    sq:Show()
                    sq.icon:SetTexture(IconOf(item) or QUESTION)
                    sq.icon:SetDesaturated(false)
                    sq.icon:SetAlpha(1)
                    sq.plus:SetText("")
                    sq.outline:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.8)
                elseif i == #own + 1 then
                    -- the next free square: the table's item, faded, under a "+"
                    sq:Show()
                    local icon = i == 1 and IconOf(table_item) or nil
                    sq.icon:SetTexture(icon)
                    sq.icon:SetDesaturated(true)
                    sq.icon:SetAlpha(0.45)
                    sq.plus:SetText("+")
                    sq.outline:SetColor(1, 1, 1, 0.2)
                else
                    sq:Hide()
                end
            end
            local on = B:SlotShown(slot)
            shown:SetLabel(T(on and "o_items_hide" or "o_items_show"))
            if not on then
                what:SetText(T("o_items_hidden"))
            elseif #own > 0 then
                local live = B:Plan()
                local using = live and live[slot] or own[1]
                what:SetText(T("o_items_mine", B.ItemName(using)))
            elseif table_item then
                what:SetText(T("o_items_table", B.ItemName(table_item)))
            elseif slot == "petfood" then
                what:SetText(T("o_items_pet"))
            else
                what:SetText(T("o_items_none"))
            end
            default:SetEnabledState(#own > 0)
        end
        -- for the tests: the item on the cursor into the next free square
        r.Take = function(i) Take(i) end
        r.what = what
        r:Sync()
        Keep(r)
        self.items[slot] = r
        rowY = rowY - ROW
    end

    -- Reabastecer
    card, y = Kit.Card(p, y, WIDTH, T("o_card_restock"), 22 + 3 * 34 + 42)
    rowY = 0
    local note = Kit.Text(card.content, 10, C.textMuted)
    note:SetPoint("TOPLEFT", 0, rowY)
    note:SetWidth(WIDTH - 24)
    note:SetWordWrap(true)
    note:SetText(T("o_restock_note"))
    -- the note may wrap: the rows go under it, and the card grows by what it takes past one line
    local extra = math.max(0, math.ceil((note.GetStringHeight and note:GetStringHeight() or 12) - 13))
    rowY = rowY - 22 - extra
    card:SetHeight(card:GetHeight() + extra)
    y = y - extra
    for _, k in ipairs({{"drink", T("o_drink"), 5}, {"food", T("o_food"), 5}, {"ammo", T("o_ammo"), 200}}) do
        row, rowY = Kit.NumberRow(card.content, rowY, k[2], function() return tonumber(W()[k[1]]) or 0 end, function(n) W()[k[1]] = n end, k[3])
        Keep(row)
    end
    row, rowY = Kit.Toggle(card.content, rowY, T("o_auto"), T("o_autoD"),
        function() return S().autoRestock == true end, function(v) S().autoRestock = v and true or false end)
    Keep(row)

    -- No leilão: the leveling buffs are bought there (the button by the Auction House window, Korum Radar's list)
    card, y = Kit.Card(p, y, WIDTH, T("o_card_ah"), 22 + 42)
    rowY = 0
    local ahNote = Kit.Text(card.content, 10, C.textMuted)
    ahNote:SetPoint("TOPLEFT", 0, rowY)
    ahNote:SetWidth(WIDTH - 24)
    ahNote:SetWordWrap(true)
    ahNote:SetText(T("o_ah_note"))
    extra = math.max(0, math.ceil((ahNote.GetStringHeight and ahNote:GetStringHeight() or 12) - 13))
    rowY = rowY - 22 - extra
    card:SetHeight(card:GetHeight() + extra)
    y = y - extra
    row, rowY = Kit.Toggle(card.content, rowY, T("o_ah_fill"), T("o_ah_fillD"),
        function() return S().ahFill ~= false end, function(v) S().ahFill = v and true or false end)
    Keep(row)

    -- Idioma
    card, y = Kit.Card(p, y, WIDTH, T("o_card_lang"), 34 + 26)
    rowY = 0
    seg, rowY = Kit.Segmented(card.content, rowY, {
        {label = T("o_lang_auto"), value = "auto"}, {label = T("o_lang_en"), value = "en"}, {label = T("o_lang_pt"), value = "pt"},
    }, function() return KP.db.profile.lang or "auto" end, function(v) KP.db.profile.lang = (v ~= "auto") and v or nil end)
    Keep(seg)
    -- the words are made when the page is: a new language shows after a reload, with the button beside the note
    local reload = Kit.Button(card.content, 140, 24, T("o_reload"), function() if ReloadUI then ReloadUI() end end)
    reload:SetPoint("TOPRIGHT", card.content, "TOPRIGHT", 0, rowY)
    local langNote = Kit.Text(card.content, 10, C.textMuted)
    langNote:SetPoint("LEFT", card.content, "TOPLEFT", 0, rowY - 12)
    langNote:SetPoint("RIGHT", reload, "LEFT", -12, 0)
    langNote:SetWordWrap(true)
    langNote:SetText(T("o_lang_note"))

    content:SetHeight(-y + 16)
    outer:SetScript("OnShow", function()
        for _, r in ipairs(syncs) do if r.Sync then r:Sync() end end
        if bar and bar.Refresh then bar:Refresh() end
    end)
    self.panel, self.content = outer, content
    return outer
end

function O:Register()
    local p = self:Build()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(p, p.name)
        Settings.RegisterAddOnCategory(category)
        self.category = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(p)
    end
end

function O:Open()
    if not self.panel then self:Register() end
    if Settings and Settings.OpenToCategory and self.category then
        local id = self.category.GetID and self.category:GetID() or self.category.ID
        pcall(Settings.OpenToCategory, id)
    elseif InterfaceOptionsFrame_OpenToCategory and self.panel then
        InterfaceOptionsFrame_OpenToCategory(self.panel)
    end
end
