--[[
    Korum Provisions - restock at the merchant
    ------------------------------------------
    (Moved from Korum Leveling Guide's Modules/Bags.lua on 26/11.)

    A button under the merchant window tops drinks, food and ammunition up to the amounts this character asked for, and any item
    set with /kp restock <item> <n>. It buys the best of each kind the merchant has for the level (the highest level that can be
    used, then the dearest), whole stacks, within the money and the merchant's stock. Nothing is bought without the click.

    The player may name the very item of a kind (pick = {drink = id, food = id, ammo = id}, dropped on the square of its row
    in the settings window, from the bags or from the merchant's window): then that item is bought where it is sold, counted
    by itself, and the kind is not guessed; where it is not sold, the best of the kind as before.

    Per character (KorumProvisionsCharDB.restock): drink, food, ammo, pick, items = {[itemId] = n}. The amounts are on the settings window
    (Options.lua) too.
]]

local addonName, KP = ...
KP.Restock = KP.Restock or {}
local R = KP.Restock

local FIRST_BAG, LAST_BAG = 0, 4

local function Say(text) KP:Say(text) end

-- ----------------------------------------------------------------------------
-- Client
-- ----------------------------------------------------------------------------
local function NumSlots(bag)
    local fn = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots
    if not fn then return 0 end
    local ok, n = pcall(fn, bag)
    return (ok and tonumber(n)) or 0
end

local function SlotInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if not ok or type(info) ~= "table" then return nil end
        return {id = info.itemID, count = info.stackCount or 1, link = info.hyperlink}
    end
    return nil
end

local function ItemInfo(item)
    local fn = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    if not fn then return nil end
    local ok, name, link, quality, _, minLevel, _, _, stack, equipLoc, icon, price, classID, subClassID = pcall(fn, item)
    if not ok or not name then return nil end
    return {name = name, link = link, quality = quality, minLevel = minLevel or 0, stack = stack, equipLoc = equipLoc,
        icon = icon, price = price or 0, classID = classID, subClassID = subClassID}
end

local function ItemCount(id)
    local f = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    if not f then return 0 end
    local ok, n = pcall(f, id, false)
    return (ok and tonumber(n)) or 0
end

local function ItemName(id)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if type(name) == "string" and name ~= "" then return name end
    return "item " .. tostring(id)
end

local function IdOf(link)
    if type(link) == "number" then return link end
    return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

function R.Wants()
    local char = KP.db.char
    char.restock = char.restock or {}
    local w = char.restock
    w.items = w.items or {}
    w.pick = w.pick or {}
    return w
end

-- The item of a kind the player chose to buy, or nil (the best the merchant has).
function R:Pick(kind)
    return tonumber(R.Wants().pick[kind])
end

-- Chooses the item of a kind (nil: back to the best the merchant has). -> the words to show.
function R:SetPick(kind, id)
    local w = R.Wants()
    id = tonumber(id)
    w.pick[kind] = id
    local label = KP.T("o_" .. kind)
    if not id then return KP.T("r_pick_auto", label) end
    return KP.T("r_pick_set", label, ItemName(id))
end

-- The item on the cursor: one of the bags ("item") or one of the merchant's window ("merchant", its index). -> id or nil.
function R.CursorItem()
    if not GetCursorInfo then return nil end
    local kind, a = GetCursorInfo()
    if kind == "item" then return tonumber(a) end
    if kind == "merchant" and a then
        local id = _G.GetMerchantItemID and _G.GetMerchantItemID(a)
        if not id and _G.GetMerchantItemLink then id = IdOf(_G.GetMerchantItemLink(a)) end
        return tonumber(id)
    end
    return nil
end

-- ----------------------------------------------------------------------------
-- What is what
-- ----------------------------------------------------------------------------
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, id)
        if ok and name then return name end
    end
    if _G.GetSpellInfo then
        local ok, name = pcall(_G.GetSpellInfo, id)
        if ok and name then return name end
    end
    return nil
end

local function UseSpellName(id)
    if not (C_Item and C_Item.GetItemSpell) then return nil end
    local ok, name = pcall(C_Item.GetItemSpell, id)
    return ok and name or nil
end

-- The ammunition subclass the ranged weapon fires: 2 arrows (bow, crossbow), 3 bullets (gun); nil: none.
function R.AmmoFor(weaponSubClass)
    if weaponSubClass == 2 or weaponSubClass == 18 then return 2 end
    if weaponSubClass == 3 then return 3 end
    return nil
end

-- What kind a consumable is: "drink" | "food" | "ammo" | nil.
function R:KindOf(id, info, ammoSub)
    info = info or ItemInfo(id)
    if not info then return nil end
    if info.classID == 6 and ammoSub and info.subClassID == ammoSub then return "ammo" end
    local spell = UseSpellName(id)
    if spell then
        if spell == (self.drinkName or SpellName(430)) then return "drink" end
        if spell == (self.foodName or SpellName(433)) then return "food" end
    end
    return nil
end

-- The best of the merchant's goods of a kind for this level: the highest level the character may use, then the dearest.
-- candidates: {index, id, minLevel, price, usable}
function R.PickBest(candidates, level)
    local best
    for _, c in ipairs(candidates) do
        if c.usable ~= false and (c.minLevel or 0) <= level then
            if not best or (c.minLevel or 0) > (best.minLevel or 0)
                or ((c.minLevel or 0) == (best.minLevel or 0) and (c.price or 0) > (best.price or 0)) then
                best = c
            end
        end
    end
    return best
end

-- The purchases for `need` items of a good: {count per call, ...}. perBuy: items one purchase gives (a stack sold together),
-- maxStack: most items one call may buy (when perBuy is 1), price per purchase, money, available (-1: no limit).
function R.PlanPurchase(need, perBuy, maxStack, price, money, available)
    local calls = {}
    if need <= 0 then return calls end
    perBuy = math.max(1, perBuy or 1)
    local purchases = math.ceil(need / perBuy)
    if available and available >= 0 then purchases = math.min(purchases, available) end
    if price and price > 0 and money then purchases = math.min(purchases, math.floor(money / price)) end
    if purchases <= 0 then return calls end
    if perBuy > 1 then
        for _ = 1, purchases do calls[#calls + 1] = 1 end
    else
        local chunk = math.max(1, maxStack or 20)
        local left = purchases
        while left > 0 do
            local n = math.min(chunk, left)
            calls[#calls + 1] = n
            left = left - n
        end
    end
    return calls
end

local function MerchantGoods()
    local goods = {}
    local n = _G.GetMerchantNumItems and _G.GetMerchantNumItems() or 0
    for i = 1, n do
        local link = _G.GetMerchantItemLink and _G.GetMerchantItemLink(i)
        local id = IdOf(link) or (_G.GetMerchantItemID and _G.GetMerchantItemID(i))
        if id then
            local price, perBuy, available, usable, extended
            if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
                local ok, info = pcall(C_MerchantFrame.GetItemInfo, i)
                if ok and type(info) == "table" then
                    price, perBuy, available, usable, extended = info.price, info.stackCount, info.numAvailable, info.isUsable, info.hasExtendedCost
                end
            end
            if price == nil and _G.GetMerchantItemInfo then
                local ok, _, _, p, q, a, _, u, e = pcall(_G.GetMerchantItemInfo, i)
                if ok then price, perBuy, available, usable, extended = p, q, a, u, e end
            end
            local info = ItemInfo(link or id)
            if not extended then
                goods[#goods + 1] = {index = i, id = id, link = link, price = price or 0, perBuy = perBuy or 1,
                    available = available or -1, usable = usable, minLevel = info and info.minLevel or 0, info = info,
                    maxStack = _G.GetMerchantItemMaxStack and _G.GetMerchantItemMaxStack(i) or 20}
            end
        end
    end
    return goods
end

local function AmmoSub()
    local link = GetInventoryItemLink and GetInventoryItemLink("player", 18)
    local info = link and ItemInfo(link)
    if not (info and info.classID == 2) then return nil end
    return R.AmmoFor(info.subClassID)
end

-- How many of a kind the bags hold.
function R:CountKind(kind, ammoSub)
    local total = 0
    for bag = FIRST_BAG, LAST_BAG do
        for slot = 1, NumSlots(bag) do
            local item = SlotInfo(bag, slot)
            if item and item.id and self:KindOf(item.id, nil, ammoSub) == kind then total = total + (item.count or 1) end
        end
    end
    return total
end

-- `auto`: run by the merchant opening (says nothing when there is nothing to buy).
function R:Restock(auto)
    if not (_G.MerchantFrame and _G.MerchantFrame:IsShown()) then return end
    local wants = R.Wants()
    local level = UnitLevel and UnitLevel("player") or 1
    local ammoSub = AmmoSub()
    local goods = MerchantGoods()
    local money = _G.GetMoney and _G.GetMoney() or 0
    local bought = {}
    -- what was already at its amount, to say so when nothing is bought: "Ammo: you have 1240 (asked: 1000)"
    local enough = {}
    local function Enough(label, have, want)
        if want > 0 and have >= want then enough[#enough + 1] = KP.T("r_enough", label, have, want) end
    end
    local function Buy(good, need)
        local calls = R.PlanPurchase(need, good.perBuy, good.maxStack, good.price, money, good.available)
        local got = 0
        for _, n in ipairs(calls) do
            if good.perBuy > 1 then pcall(_G.BuyMerchantItem, good.index) else pcall(_G.BuyMerchantItem, good.index, n) end
            got = got + n * good.perBuy
            money = money - (good.price or 0) * n
        end
        if got > 0 then bought[#bought + 1] = string.format("%d %s", got, good.link or ItemName(good.id)) end
    end
    for _, kind in ipairs({"drink", "food", "ammo"}) do
        local want = tonumber(wants[kind]) or 0
        -- the player's own item of the kind, where this merchant sells it
        local pick = tonumber(wants.pick[kind])
        local picked
        if want > 0 and pick and not wants.items[pick] then
            for _, g in ipairs(goods) do
                if not picked and g.id == pick then picked = g end
            end
        end
        if picked then
            local have = ItemCount(pick)
            Enough(KP.T("o_" .. kind), have, want)
            Buy(picked, want - have)
        elseif want > 0 and (kind ~= "ammo" or ammoSub) then
            local candidates = {}
            for _, g in ipairs(goods) do
                if self:KindOf(g.id, g.info, ammoSub) == kind then candidates[#candidates + 1] = g end
            end
            local best = R.PickBest(candidates, level)
            if best then
                local have = self:CountKind(kind, ammoSub)
                Enough(KP.T("o_" .. kind), have, want)
                Buy(best, want - have)
            end
        end
    end
    for id, want in pairs(wants.items) do
        for _, g in ipairs(goods) do
            if g.id == id then
                local have = ItemCount(id)
                Enough(ItemName(id), have, tonumber(want) or 0)
                Buy(g, (tonumber(want) or 0) - have)
            end
        end
    end
    -- the elixirs, stones, oils, potions and leveling foods of the strip are not sold by merchants: they are bought at the
    -- Auction House (the button by its window, below)
    if #bought > 0 then Say(KP.T("r_done", table.concat(bought, ", ")))
    elseif not auto then
        if #enough > 0 then Say(KP.T("r_all_enough", table.concat(enough, "; ")))
        else Say(KP.T("r_nothing")) end
    end
end

-- ----------------------------------------------------------------------------
-- The button under the merchant window
-- ----------------------------------------------------------------------------
function R:BuildButton()
    if self.button or not _G.MerchantFrame then return self.button end
    local b = KP.Kit.Button(_G.MerchantFrame, 120, 24, KP.T("r_button"), function() R:Restock() end)
    b:SetAccent(true)
    _G.KorumProvisionsRestock = b
    b:SetPoint("TOPLEFT", _G.MerchantFrame, "BOTTOMLEFT", 4, -2)
    b:HookScript("OnEnter", function(self)
        local w = R.Wants()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(KP.T("r_tip_title"), 1, 1, 1)
        GameTooltip:AddLine(KP.T("r_tip_amounts", tonumber(w.drink) or 0, tonumber(w.food) or 0,
            tonumber(w.ammo) or 0), 0.8, 0.9, 1)
        for _, kind in ipairs({"drink", "food", "ammo"}) do
            local id = tonumber(w.pick[kind])
            if id then GameTooltip:AddLine(string.format("%s: %s", KP.T("o_" .. kind), ItemName(id)), 0.8, 0.9, 1) end
        end
        for id, n in pairs(w.items) do GameTooltip:AddLine(string.format("%s: %d", ItemName(id), n), 0.8, 0.9, 1) end
        GameTooltip:AddLine(KP.T("r_tip_hint"), 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    self.button = b
    return b
end

-- ----------------------------------------------------------------------------
-- At the Auction House: what the strip is short of
-- ----------------------------------------------------------------------------
-- A button by the Auction House window. With Korum Radar its click (and, when chosen, the opening of the Auction House) makes
-- the Radar's "leveling buffs" list what is missing, where they are bought; alone it says in the chat what to buy.
function R:ShowMissing()
    local Buffs = KP.Buffs
    if not Buffs then return end
    local missing = Buffs:Missing()
    if #missing == 0 then Say(KP.T("ah_none")); return end
    local n = Buffs:FillRadarList()
    local names = {}
    for _, m in ipairs(missing) do names[#names + 1] = string.format("%d %s", m.qty, m.name) end
    if n then
        Say(KP.T("ah_sent", n, KP.T("radar_list"), table.concat(names, ", ")))
    else
        Say(KP.T("ah_head"))
        for _, text in ipairs(names) do print("  " .. text) end
    end
end

local function AuctionWindow() return _G.AuctionHouseFrame or _G.AuctionFrame end

function R:BuildAuctionButton()
    local frame = AuctionWindow()
    if self.ahButton or not frame then return self.ahButton end
    local b = KP.Kit.Button(frame, 140, 24, KP.T("ah_button"), function() R:ShowMissing() end)
    b:SetAccent(true)
    _G.KorumProvisionsAuction = b
    b:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -4, -2)
    b:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(KP.T("ah_tip_title"), 1, 1, 1)
        local missing = KP.Buffs and KP.Buffs:Missing() or {}
        for _, m in ipairs(missing) do GameTooltip:AddLine(string.format("%d %s", m.qty, m.name), 0.8, 0.9, 1) end
        if #missing == 0 then GameTooltip:AddLine(KP.T("ah_none"), 0.6, 0.9, 0.6) end
        GameTooltip:AddLine(KP.T(_G.GoldRadar and "ah_tip_radar" or "ah_tip_alone", KP.T("radar_list")), 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    self.ahButton = b
    return b
end

-- ----------------------------------------------------------------------------
-- Command
-- ----------------------------------------------------------------------------
local KIND_WORDS = {bebida = "drink", agua = "drink", ["água"] = "drink", drink = "drink", water = "drink",
    comida = "food", food = "food", municao = "ammo", ["munição"] = "ammo", ammo = "ammo", flechas = "ammo", balas = "ammo"}
R.KIND_WORDS = KIND_WORDS

function R:HandleCommand(arg)
    arg = (arg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local w = R.Wants()
    if arg == "" then
        Say(KP.T("r_show", tonumber(w.drink) or 0, tonumber(w.food) or 0, tonumber(w.ammo) or 0))
        for id, n in pairs(w.items) do print(string.format("  %s: %d", ItemName(id), n)) end
        Say(KP.T("r_usage"))
        return
    end
    local what, n = arg:match("^(.-)%s+(%d+)$")
    n = tonumber(n)
    if not (what and n) then Say(KP.T("r_usage_short")); return end
    local kind = KIND_WORDS[what:lower()]
    if kind then
        w[kind] = n
        Say(KP.T("r_set", what, n))
        return
    end
    local id = IdOf(what) or tonumber(what)
    if not id then Say(KP.T("r_unknown")); return end
    w.items[id] = n > 0 and n or nil
    Say(n > 0 and KP.T("r_set", ItemName(id), n) or KP.T("r_removed", ItemName(id)))
end

function KP:InitializeRestock()
    if R.events or type(CreateFrame) ~= "function" then return end
    local f = CreateFrame("Frame")
    f:RegisterEvent("MERCHANT_SHOW")
    pcall(f.RegisterEvent, f, "AUCTION_HOUSE_SHOW")
    f:SetScript("OnEvent", function(_, event)
        if event == "AUCTION_HOUSE_SHOW" then
            local b = R:BuildAuctionButton()
            if b then b:Show() end
            -- the Radar's list follows what is missing, without a click
            local s = KP.db.profile.buffs
            if KP.Buffs and not (s and s.ahFill == false) then pcall(KP.Buffs.FillRadarList, KP.Buffs) end
            return
        end
        local b = R:BuildButton()
        if b then b:Show() end
        -- the purchase of the button, by itself when the merchant opens (the merchant's list needs a moment)
        local s = KP.db.profile.buffs
        if s and s.autoRestock then
            if C_Timer and C_Timer.After then C_Timer.After(0.3, function() R:Restock(true) end) else R:Restock(true) end
        end
    end)
    R.events = f
end
