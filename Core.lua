--[[
    Korum Provisions - core

    What a character carries to level well, on its own: the elixir, the weapon buff and the food of the level and class (Buffs.lua),
    and a Restock button at the merchant for drink, food and ammunition (Restock.lua). It was part of Korum Leveling Guide and
    became an addon of its own (26/11).

    It works alone. With Korum Leveling Guide installed it also uses the guide's database and arrow (where a vendor sells the item,
    the nearest auctioneer); with Korum Radar, the item to buy goes on a Radar shopping list.

    The modules were written against the guide's namespace (QM.db.profile, QM.db.char, QM.L, QM:GetFont, QM.DB, QM:SetWaypoint...):
    this file gives them a namespace with the same shape, their own saved data, and lends them the guide's parts when the guide is
    there.

        KorumProvisionsDB        account: profile.buffs {enabled, warn, hud, sound, point, druid}
        KorumProvisionsCharDB    character: restock {drink, food, ammo, items = {[itemId] = n}}
]]

local addonName, KP = ...
_G.KorumProvisions = KP

local function Guide() return _G.ForeverSpeedGuide end
KP.Guide = Guide

-- what the guide lends: its database, arrow, distances, towns folk and gear advice (looked up when used, never copied)
local LENT = {DB = true, Townsfolk = true, Gear = true, SetWaypoint = true, GetDistanceToPoint = true, FormatDistance = true}
setmetatable(KP, {__index = function(_, k)
    if LENT[k] then
        local g = Guide()
        local v = g and g[k]
        if v == nil then return nil end
        if type(v) == "function" then
            -- a method of the guide is called on the guide, whatever table it is called through
            return function(_, ...) return v(g, ...) end
        end
        return v
    end
    return nil
end})

KP.isMoP = false
KP.L = setmetatable({MSG_PREFIX = "|cFF40D9CEKorum Provisions:|r"}, {__index = function(_, k) return k end})

function KP:GetFont()
    local g = Guide()
    if g and g.GetFont then
        local ok, font = pcall(g.GetFont, g)
        if ok and font then return font end
    end
    return "Fonts\\FRIZQT__.TTF"
end

-- the saved data, with the shape the modules know (db.profile, db.char)
KP.db = {profile = {}, char = {}}

local function Copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = Copy(v) end
    return out
end

-- The first time: what the guide had saved for these (the settings of the buffs, the restock amounts) comes over.
function KP:Migrate()
    local g = Guide()
    local gdb = g and g.db
    if not gdb then return end
    local profile, char = self.db.profile, self.db.char
    if not profile.migrated then
        if gdb.profile and type(gdb.profile.buffs) == "table" and next(gdb.profile.buffs) then profile.buffs = Copy(gdb.profile.buffs) end
        profile.migrated = true
    end
    if not char.migrated then
        local old = gdb.char and gdb.char.bags and gdb.char.bags.restock
        if type(old) == "table" and (old.drink or old.food or old.ammo or (old.items and next(old.items))) then char.restock = Copy(old) end
        char.migrated = true
    end
end

function KP:Say(text) print(self.L.MSG_PREFIX .. " " .. tostring(text)) end

-- ----------------------------------------------------------------------------
-- Events
-- ----------------------------------------------------------------------------
local frame = CreateFrame("Frame")
KP.frame = frame
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" and arg == addonName then
        KorumProvisionsDB = KorumProvisionsDB or {}
        KorumProvisionsCharDB = KorumProvisionsCharDB or {}
        KP.db.profile, KP.db.char = KorumProvisionsDB, KorumProvisionsCharDB
    elseif event == "PLAYER_LOGIN" then
        pcall(KP.Migrate, KP)
        if KP.InitializeBuffs then KP:InitializeBuffs() end
        if KP.InitializeRestock then KP:InitializeRestock() end
        if KP.Options and KP.Options.Register then pcall(KP.Options.Register, KP.Options) end
    end
end)

-- ----------------------------------------------------------------------------
-- Slash commands (everything is also on the screen: the strip, the merchant button and the settings window)
-- ----------------------------------------------------------------------------
SLASH_KORUMPROVISIONS1 = "/kp"
SLASH_KORUMPROVISIONS2 = "/provisions"
SlashCmdList["KORUMPROVISIONS"] = function(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local word, rest = msg:match("^(%S+)%s*(.*)$")
    word = (word or ""):lower()
    if word == "restock" or word == "reabastecer" then
        if KP.Restock then KP.Restock:HandleCommand(rest) end
    elseif word == "opcoes" or word == "opções" or word == "options" or word == "config" then
        if KP.Options then KP.Options:Open() end
    elseif KP.Buffs then
        KP.Buffs:HandleCommand(msg)
    end
end
