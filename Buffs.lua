--[[
    Korum Provisions - buffs of the leveling
    ----------------------------------------
    (Moved from Korum Leveling Guide's Modules/Buffs.lua on 26/11; Core.lua gives it the namespace it was written for.)

    A table by level and class (from a leveling consumables sheet) of what is worth carrying while leveling:

        - a potion/elixir for the main stat (strength, agility or spell damage),
        - a weapon buff (sharpening stone, weightstone or wizard oil: it stays through death), none for a hunter,
        - food (the 5% experience of Well Fed).

    The brackets are 15-24, 25-34 and 35-44 (the sheet), and 45-54 and 55-60 (added on 26/11 with the consumables of the end of
    the leveling: Elixir of Giants and of the Mongoose, Greater Arcane, Dense and Elemental stones, Wizard Oils, the stat foods).
    A slot may name a few items, the best first: the first the character's level allows is the one used, and the others show in
    the tooltip as other options.

    How many to carry: enough for the hours of play of a session (profile.buffs.hours, 2), by how long each effect lasts (an
    elixir an hour, a stone or an oil half an hour, the food a quarter of an hour). The icon says "have/recommended" (5/8), red
    while short; the purchase and the Restock button at a merchant that sells it go up to that number.

    What it does:
      - a small strip of three icons (movable) while a bracket applies: the icon is green and lit while the effect is on, red and
        dim while it is off; the corner has how many of it the bags hold;
      - it tells the player, on the screen and in the chat, each time an effect is not active (when it ends, at login, after
        a death, on a level-up into a new bracket), out of combat, again every few minutes while it stays off;
      - the icon is the way to the buff: with the item in the bags a click uses it (a weapon buff goes on the main hand), without
        it a click leads to where it is bought: the arrow to the nearest vendor that sells it, or else to the nearest auctioneer,
        and the item goes onto a shopping list of Korum Radar (when that is installed) with the number to buy.

    An effect is known from the player's auras (the item's own spell, its icon, or "Well Fed" for food) and from the weapon's
    enchantment. When the module cannot tell which aura an elixir gives (its data not loaded yet) it does not warn.

    The player's own items: a slot may take items of the player's instead of the table's (char.custom = {pot = {{id, name},
    ...}, ...}, up to 3 per slot, per character), chosen on the settings window by dropping them from the bags; the first of the
    list the bags hold is the one used, and they all count together. They stay at every level until put back to the table's.
    An item of the table keeps what the table knows of it (a scope stays a scope).

    Two more slots: the healing potion (only a count to carry, no effect to watch; off until shown) and, for a hunter whose
    game tells the pet's happiness, the pet's food (the player's own item; on while the pet is happy). And two free ones
    (extra1, extra2): empty until the player drops any item with an effect there (a scroll, another elixir); on while its
    aura is. Any slot can be hidden from the strip (char.show). With profile.buffs.onlyMissing the strip shows only what is
    off or short.

    How long a player's item lasts is its own, not the slot's: what the game showed of its effect once it was on
    (char.durations[id], minutes), else what its description says ("for 1 hour"), else the slot's figure.

    Settings (profile.buffs): enabled, warn, hud, sound, point {p, x, y}, druid ("feral" | "caster"). On the screen: the settings window
    (Options.lua; a right click on the strip's tab opens it). /kp [on|off|warn|hud|feral|caster|reset]
]]

local addonName, QM = ...
local L = QM.L
local function T(...) return QM.T(...) end

QM.Buffs = QM.Buffs or {}
local B = QM.Buffs

-- ============================================================================
-- The sheet
-- ============================================================================

-- Item ids are the game's (Classic ones that Forever keeps, and the Forever-only ones the sheet uses); an item given without an id
-- would be found in the bags by its English name only.
local ITEM = {
    minorStrength = {id = 2454,   name = "Elixir of Minor Strength"},
    ogreStrength  = {id = 3391,   name = "Elixir of Ogre's Strength"},
    minorAgility  = {id = 2457,   name = "Elixir of Minor Agility"},
    lesserAgility = {id = 3390,   name = "Elixir of Lesser Agility"},
    agility       = {id = 8949,   name = "Elixir of Agility"},
    minorArcane   = {id = 247754, name = "Minor Arcane Elixir"},
    lesserArcane  = {id = 250342, name = "Lesser Arcane Elixir"},

    heavySharpening = {id = 2871, name = "Heavy Sharpening Stone"},
    solidSharpening = {id = 7964, name = "Solid Sharpening Stone"},
    heavyWeight     = {id = 3241, name = "Heavy Weightstone"},
    solidWeight     = {id = 7965, name = "Solid Weightstone"},
    minorOil        = {id = 20744, name = "Minor Wizard Oil"},

    leanVenison   = {id = 5480,  name = "Lean Venison"},
    hotLionChops  = {id = 3727,  name = "Hot Lion Chops"},
    smokedSagefish = {id = 21072, name = "Smoked Sagefish"},
    bearBrisket   = {id = 250074, name = "Bear Brisket"},       -- Forever-only (Carne de Peito de Urso)
    crocStew      = {id = 20074, name = "Heavy Crocolisk Stew"},
    jungleStew    = {id = 12212, name = "Jungle Stew"},
    nightfinSoup  = {id = 13931, name = "Nightfin Soup"},

    bruteForce     = {id = 13453, name = "Elixir of Brute Force", minLevel = 20},   -- Forever: +8 Strength and Stamina, 1 h

    -- a hunter's weapon slot is a scope on the ranged weapon: it stays (scope = true), so one is enough
    -- dmg: the damage it adds, to tell a weaker scope already on the weapon
    crudeScope    = {id = 4405,   name = "Crude Scope", scope = true, dmg = 1},
    standardScope = {id = 4406,   name = "Standard Scope", scope = true, dmg = 2},
    accurateScope = {id = 4407,   name = "Accurate Scope", scope = true, dmg = 3},
    deadlyScope   = {id = 10546,  name = "Deadly Scope", scope = true, dmg = 5},
    sniperScope   = {id = 10548,  name = "Sniper Scope", scope = true, dmg = 7},
    saftScope     = {id = 279272, name = "SAF-T Ultra Precision Scope", scope = true},   -- Forever (engineering 300); its effect unknown

    -- the end of the leveling (minLevel: what the item asks; the client's own figure wins when it knows the item)
    greaterAgility = {id = 9187,  name = "Elixir of Greater Agility", minLevel = 38},
    mongoose       = {id = 13452, name = "Elixir of the Mongoose", minLevel = 46},
    giants         = {id = 9206,  name = "Elixir of Giants", minLevel = 46},
    arcane         = {id = 9155,  name = "Arcane Elixir", minLevel = 37, dur = 30},
    greaterArcane  = {id = 13454, name = "Greater Arcane Elixir", minLevel = 47, dur = 30},
    denseSharpening = {id = 12404, name = "Dense Sharpening Stone", minLevel = 35},
    denseWeight     = {id = 12643, name = "Dense Weightstone", minLevel = 35},
    elementalSharpening = {id = 18262, name = "Elemental Sharpening Stone", minLevel = 50},
    lesserOil      = {id = 20746, name = "Lesser Wizard Oil", minLevel = 30},
    wizardOil      = {id = 20750, name = "Wizard Oil", minLevel = 40},
    brilliantOil   = {id = 20749, name = "Brilliant Wizard Oil", minLevel = 45},
    grilledSquid   = {id = 13928, name = "Grilled Squid", minLevel = 35},
    dumplings      = {id = 20452, name = "Smoked Desert Dumplings", minLevel = 45},
    tuberSurprise  = {id = 18254, name = "Runn Tum Tuber Surprise", minLevel = 45},
    monsterOmelet  = {id = 12218, name = "Monster Omelet", minLevel = 35},
    wolfSteak      = {id = 18045, name = "Tender Wolf Steak", minLevel = 40},

    -- the healing potion to carry (the potion slot): no effect to watch, only how many
    minorHealing    = {id = 118,   name = "Minor Healing Potion", minLevel = 1},
    lesserHealing   = {id = 858,   name = "Lesser Healing Potion", minLevel = 3},
    healing         = {id = 929,   name = "Healing Potion", minLevel = 12},
    greaterHealing  = {id = 1710,  name = "Greater Healing Potion", minLevel = 21},
    superiorHealing = {id = 3928,  name = "Superior Healing Potion", minLevel = 35},
    majorHealing    = {id = 13446, name = "Major Healing Potion", minLevel = 45},
}
B.ITEM = ITEM
B.HEALING = {ITEM.majorHealing, ITEM.superiorHealing, ITEM.greaterHealing, ITEM.healing, ITEM.lesserHealing, ITEM.minorHealing}
-- the pet's food has no table (it goes by the pet's diet): until the player drops one, the slot says where to choose it
local PET_NONE = {none = true, name = "?"}
B.PET_NONE = PET_NONE

-- bracket -> class key -> {pot, weapon (nil: none), food}
-- A slot is an item, or a list of items with the best first ({"mongoose", "greaterAgility"}).
local function Slot(v)
    if not v then return nil end
    if type(v) == "table" then
        local list = {}
        for _, k in ipairs(v) do list[#list + 1] = ITEM[k] end
        return list
    end
    return {ITEM[v]}
end
local function Row(pot, weapon, food) return {pot = Slot(pot), weapon = Slot(weapon), food = Slot(food)} end
B.PLAN = {
    [15] = {
        WARRIOR = Row("minorStrength", "heavySharpening", "leanVenison"),
        ROGUE = Row("minorAgility", "heavySharpening", "hotLionChops"),
        HUNTER = Row("minorAgility", {"standardScope", "crudeScope"}, "hotLionChops"),
        PALADIN = Row("minorStrength", "heavySharpening", "leanVenison"),
        SHAMAN = Row("minorStrength", "heavyWeight", "leanVenison"),
        DRUID_FERAL = Row("minorStrength", "heavyWeight", "leanVenison"),
        DRUID_CASTER = Row("minorArcane", "minorOil", "smokedSagefish"),
        PRIEST = Row("minorArcane", "minorOil", "smokedSagefish"),
        MAGE = Row("minorArcane", "minorOil", "smokedSagefish"),
        WARLOCK = Row("minorArcane", "minorOil", "smokedSagefish"),
    },
    [25] = {
        WARRIOR = Row({"bruteForce", "ogreStrength"}, "solidSharpening", "bearBrisket"),
        ROGUE = Row("lesserAgility", "solidSharpening", "crocStew"),
        HUNTER = Row("lesserAgility", {"accurateScope", "standardScope"}, "crocStew"),
        PALADIN = Row({"bruteForce", "ogreStrength"}, "solidSharpening", "bearBrisket"),
        SHAMAN = Row({"bruteForce", "ogreStrength"}, "solidWeight", "bearBrisket"),
        DRUID_FERAL = Row({"bruteForce", "ogreStrength"}, "solidWeight", "bearBrisket"),
        DRUID_CASTER = Row("lesserArcane", "minorOil", "smokedSagefish"),
        PRIEST = Row("lesserArcane", "minorOil", "smokedSagefish"),
        MAGE = Row("lesserArcane", "minorOil", "smokedSagefish"),
        WARLOCK = Row("lesserArcane", "minorOil", "smokedSagefish"),
    },
    [35] = {
        WARRIOR = Row({"bruteForce", "ogreStrength"}, "solidSharpening", "jungleStew"),
        ROGUE = Row("agility", "solidSharpening", "jungleStew"),
        HUNTER = Row("agility", {"accurateScope", "standardScope"}, "jungleStew"),
        PALADIN = Row({"bruteForce", "ogreStrength"}, "solidSharpening", "jungleStew"),
        SHAMAN = Row({"bruteForce", "ogreStrength"}, "solidWeight", "jungleStew"),
        DRUID_FERAL = Row("agility", "solidWeight", "jungleStew"),
        DRUID_CASTER = Row("lesserArcane", "minorOil", "nightfinSoup"),
        PRIEST = Row("lesserArcane", "minorOil", "nightfinSoup"),
        MAGE = Row("lesserArcane", "minorOil", "nightfinSoup"),
        WARLOCK = Row("lesserArcane", "minorOil", "nightfinSoup"),
    },
    [45] = {
        WARRIOR = Row({"giants", "bruteForce", "ogreStrength"}, "denseSharpening", {"dumplings", "monsterOmelet"}),
        ROGUE = Row({"mongoose", "greaterAgility"}, "denseSharpening", {"grilledSquid", "monsterOmelet"}),
        HUNTER = Row({"mongoose", "greaterAgility"}, {"deadlyScope", "accurateScope"}, {"grilledSquid", "monsterOmelet"}),
        PALADIN = Row({"giants", "bruteForce", "ogreStrength"}, "denseSharpening", {"dumplings", "monsterOmelet"}),
        SHAMAN = Row({"giants", "bruteForce", "ogreStrength"}, "denseWeight", {"dumplings", "monsterOmelet"}),
        DRUID_FERAL = Row({"mongoose", "greaterAgility"}, "denseWeight", {"grilledSquid", "monsterOmelet"}),
        DRUID_CASTER = Row({"greaterArcane", "arcane"}, {"brilliantOil", "wizardOil"}, {"tuberSurprise", "nightfinSoup"}),
        PRIEST = Row({"greaterArcane", "arcane"}, {"brilliantOil", "wizardOil"}, {"tuberSurprise", "nightfinSoup"}),
        MAGE = Row({"greaterArcane", "arcane"}, {"brilliantOil", "wizardOil"}, {"tuberSurprise", "nightfinSoup"}),
        WARLOCK = Row({"greaterArcane", "arcane"}, {"brilliantOil", "wizardOil"}, {"tuberSurprise", "nightfinSoup"}),
    },
    [55] = {
        WARRIOR = Row("giants", {"elementalSharpening", "denseSharpening"}, {"dumplings", "wolfSteak"}),
        ROGUE = Row("mongoose", {"elementalSharpening", "denseSharpening"}, {"grilledSquid", "wolfSteak"}),
        HUNTER = Row("mongoose", {"sniperScope", "saftScope", "deadlyScope"}, {"grilledSquid", "wolfSteak"}),
        PALADIN = Row("giants", {"elementalSharpening", "denseSharpening"}, {"dumplings", "wolfSteak"}),
        SHAMAN = Row("giants", "denseWeight", {"dumplings", "wolfSteak"}),
        DRUID_FERAL = Row("mongoose", "denseWeight", {"grilledSquid", "wolfSteak"}),
        DRUID_CASTER = Row("greaterArcane", "brilliantOil", {"tuberSurprise", "nightfinSoup"}),
        PRIEST = Row("greaterArcane", "brilliantOil", {"tuberSurprise", "nightfinSoup"}),
        MAGE = Row("greaterArcane", "brilliantOil", {"tuberSurprise", "nightfinSoup"}),
        WARLOCK = Row("greaterArcane", "brilliantOil", {"tuberSurprise", "nightfinSoup"}),
    },
}
B.BRACKETS = {15, 25, 35, 45, 55}
local LAST_LEVEL = 60

-- Consumables of Forever whose effect no site lists (alchemy and cooking of the Forever, from Korum Radar's recipes): the client
-- says what each one does, and /kp efeitos (or the button on the settings window) prints it, to place them in the table.
B.FOREVER_CANDIDATES = {247755, 250349, 250350, 250328, 250348, 250351, 250329, 250339, 250340, 250341, 250330, 250331, 250332,
    250353, 250354, 250342, 247754, 250932, 250938, 250080, 250068, 250071, 250072, 250073, 274971, 250074}

local function SpellText(id)
    if not (C_Item and C_Item.GetItemSpell) then return nil end
    local ok, _, spellId = pcall(C_Item.GetItemSpell, id)
    if not (ok and spellId) then return nil end
    local f = (C_Spell and C_Spell.GetSpellDescription) or _G.GetSpellDescription
    if not f then return nil end
    local ok2, text = pcall(f, spellId)
    return ok2 and text or nil
end

-- One line per item: name, level, what it does. Items the client does not know yet are asked for, and listed again later.
function B:DescribeCandidates(ids)
    ids = ids or B.FOREVER_CANDIDATES
    local lines, missing = {}, 0
    for _, id in ipairs(ids) do
        local name, req
        if C_Item and C_Item.GetItemInfo then
            local ok, n, _, _, _, r = pcall(C_Item.GetItemInfo, id)
            if ok then name, req = n, r end
        end
        local text = SpellText(id)
        if not name or not text or text == "" then
            missing = missing + 1
            if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        else
            lines[#lines + 1] = T("c_effects_line", id, name, tostring(req or "?"), (text:gsub("\n", " ")))
        end
    end
    return lines, missing
end

-- How long each effect lasts (minutes), for the number to carry; an item may say its own (dur).
local DURATION = {pot = 60, weapon = 30, food = 15, petfood = 30, extra1 = 60, extra2 = 60}

-- What the item asks for: the client's figure, or the one written above.
local function MinLevel(item)
    if item.id and C_Item and C_Item.GetItemInfo then
        local ok, name, _, _, _, req = pcall(C_Item.GetItemInfo, item.id)
        if ok and name and type(req) == "number" then return req end
    end
    return item.minLevel or 0
end

-- The first of the slot's list that the level allows (or the last one, the cheapest, when none does).
function B.Pick(list, level)
    if not list then return nil end
    for _, item in ipairs(list) do
        if MinLevel(item) <= level then return item end
    end
    return list[#list]
end

local SLOTS = {"pot", "weapon", "food", "potion", "petfood", "extra1", "extra2"}
B.SLOTS = SLOTS
local function SlotLabel(slot) return T("slot_" .. slot) end
local function SlotEffect(slot) return T("eff_" .. slot) end

-- the names of the Well Fed aura in the client languages
local WELL_FED = {"well fed", "bem alimentado", "bien alimentado", "satisfait", "gut gefüttert", "ben nutrito", "сытость", "포만감", "吃饱了", "餐飲"}

-- ============================================================================
-- Settings
-- ============================================================================

local function Settings()
    local profile = QM.db and QM.db.profile
    if not profile then return {enabled = true, warn = true, hud = true} end
    profile.buffs = profile.buffs or {}
    local s = profile.buffs
    if s.enabled == nil then s.enabled = true end
    if s.warn == nil then s.warn = true end
    if s.hud == nil then s.hud = true end
    return s
end

function B:IsEnabled() return Settings().enabled end
function B:SetEnabled(on)
    Settings().enabled = on and true or false
    self:Refresh()
end
function B:WarnEnabled() return Settings().warn end
function B:SetWarn(on) Settings().warn = on and true or false end

-- ============================================================================
-- The player's own items
-- ============================================================================

local function Char()
    local db = QM.db
    if not db then return {} end
    db.char = db.char or {}
    return db.char
end

local function Custom()
    local c = Char()
    c.custom = c.custom or {}
    return c.custom
end

B.MAX_CHOICES = 3

-- The choices of a slot, in order ({} when none); an older single choice ({id, name}) becomes a list of one.
local function Choices(slot)
    local all = Custom()
    local c = all[slot]
    if type(c) == "number" then c = {{id = c}} end
    if type(c) ~= "table" then return {} end
    if c.id then c = {{id = c.id, name = c.name}} end
    all[slot] = c
    return c
end

local byId, mine = nil, {}
-- The item of an id: the table's own entry when the table has it, else one made for it (kept, so the same item is the same table).
local function ItemById(id, name)
    if not byId then
        byId = {}
        for _, it in pairs(ITEM) do byId[it.id] = it end
    end
    if byId[id] then return byId[id] end
    mine[id] = mine[id] or {id = id, name = name or ("item:" .. id), mine = true}
    return mine[id]
end

-- The player's items for a slot, in order, or nil (the table's).
function B:CustomItems(slot)
    local list = {}
    for _, c in ipairs(Choices(slot)) do
        local id = tonumber(c.id)
        if id then list[#list + 1] = ItemById(id, c.name) end
    end
    return #list > 0 and list or nil
end

function B:CustomItem(slot)
    local list = self:CustomItems(slot)
    return list and list[1] or nil
end

local VALID = {pot = true, weapon = true, food = true, potion = true, petfood = true, extra1 = true, extra2 = true}

-- Puts an item of the player's in a slot: at `index` of its list (replacing what is there), or at the end. Without an id it
-- takes out the item at `index`, or the whole list (back to the table's). -> true, or false; and the words to show.
function B:SetCustom(slot, id, index)
    if not VALID[slot] then return false end
    local label = T("slot_" .. slot)
    local list = Choices(slot)
    if not id then
        if index and list[index] then
            local gone = table.remove(list, index)
            if #list == 0 then Custom()[slot] = nil end
            self:Refresh()
            return true, T("c_custom_removed", label, gone.name or ("item:" .. tostring(gone.id)))
        end
        Custom()[slot] = nil
        self:Refresh()
        return true, T("c_custom_reset", label)
    end
    id = tonumber(id)
    if not id then return false end
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if type(name) ~= "string" or name == "" then name = nil end
    -- an item the game knows and that has no use is not a provision (one the game has not told about yet is taken as it is)
    if name and C_Item and C_Item.GetItemSpell then
        local ok, spellName, spellId = pcall(C_Item.GetItemSpell, id)
        if ok and not spellName and not spellId then return false, T("c_custom_nouse", name) end
    end
    for i, c in ipairs(list) do
        if tonumber(c.id) == id and i ~= index then return false, T("c_custom_has", name or ("item:" .. id)) end
    end
    local at = math.min(index or (#list + 1), #list + 1)
    if at > B.MAX_CHOICES then return false, T("c_custom_full", label, B.MAX_CHOICES) end
    list[at] = {id = id, name = name}
    Custom()[slot] = list
    if mine[id] and name then mine[id].name = name end
    self:Refresh()
    if at == 1 then return true, T("c_custom_set", label, name or ("item:" .. id)) end
    return true, T("c_custom_added", label, name or ("item:" .. id), at)
end

-- Whether a slot is on the strip (char.show; the healing potion starts hidden).
local SHOWN = {pot = true, weapon = true, food = true, potion = false, petfood = true, extra1 = true, extra2 = true}
function B:SlotShown(slot)
    local show = Char().show
    local v = show and show[slot]
    if v == nil then return SHOWN[slot] end
    return v and true or false
end

function B:SetSlotShown(slot, on)
    local c = Char()
    c.show = c.show or {}
    c.show[slot] = on and true or false
    self:Refresh()
end

-- The pet's happiness (1 unhappy, 2 content, 3 happy), or nil: no pet, or a game that does not tell it.
function B:PetHappiness()
    if not (GetPetHappiness and UnitExists and UnitExists("pet")) then return nil end
    local ok, h = pcall(GetPetHappiness)
    return ok and tonumber(h) or nil
end

-- ============================================================================
-- Who and when
-- ============================================================================

local function PlayerLevel()
    local level = UnitLevel and UnitLevel("player") or 1
    if issecretvalue and issecretvalue(level) then return 1 end
    return level or 1
end

-- The class key of the table: a druid is a feral or a caster (by the role the gear module reads from the talents, or the choice).
function B:ClassKey()
    local _, class = UnitClass("player")
    if class ~= "DRUID" then return class end
    local chosen = Settings().druid
    if chosen == "feral" then return "DRUID_FERAL" end
    if chosen == "caster" then return "DRUID_CASTER" end
    local role
    local Gear = QM.Gear
    if Gear and Gear.Role then
        local ok, r = pcall(Gear.Role, Gear)
        role = ok and r or nil
    end
    -- without the guide's gear advice: the talent tree with most points (balance and restoration are casters)
    if not role and GetNumTalentTabs and GetTalentTabInfo then
        local best, most = nil, 0
        for tab = 1, (GetNumTalentTabs() or 0) do
            local ok, _, _, points = pcall(GetTalentTabInfo, tab)
            if ok and type(points) == "number" and points > most then best, most = tab, points end
        end
        if best == 1 or best == 3 then return "DRUID_CASTER" end
    end
    if role == "caster" or role == "healer" then return "DRUID_CASTER" end
    return "DRUID_FERAL"
end

-- The bracket of a level (15, 25, 35) or nil outside the sheet.
function B.BracketOf(level)
    if level < B.BRACKETS[1] or level > LAST_LEVEL then return nil end
    local found
    for _, b in ipairs(B.BRACKETS) do
        if level >= b then found = b end
    end
    return found
end

-- {bracket, classKey, pot, weapon, food} for this character now, or nil. `tableOnly`: without the player's own items.
function B:Plan(tableOnly)
    if QM.isMoP then return nil end
    local level = PlayerLevel()
    local bracket = B.BracketOf(level)
    if not bracket then return nil end
    local key = self:ClassKey()
    local row = B.PLAN[bracket] and B.PLAN[bracket][key]
    if not row then return nil end
    local plan = {bracket = bracket, key = key, pot = B.Pick(row.pot, level), weapon = B.Pick(row.weapon, level), food = B.Pick(row.food, level),
        potion = B.Pick(B.HEALING, level),
        options = {pot = row.pot, weapon = row.weapon, food = row.food, potion = B.HEALING}, custom = {}, lists = {}, picks = {}}
    -- the pet's food: a hunter's, while the game tells the pet's happiness
    local _, class = UnitClass("player")
    if class == "HUNTER" and self:PetHappiness() then plan.petfood = PET_NONE end
    for _, slot in ipairs(SLOTS) do plan.picks[slot] = plan[slot] end
    if not tableOnly then
        for _, slot in ipairs(SLOTS) do
            local list = (slot ~= "petfood" or plan.petfood) and self:CustomItems(slot) or nil
            if list then
                plan.custom[slot], plan.lists[slot] = true, list
                -- the first of the list the bags hold
                plan[slot] = list[1]
                for _, it in ipairs(list) do
                    if self:Count(it) > 0 then plan[slot] = it; break end
                end
            end
            if not self:SlotShown(slot) then plan[slot] = nil end
        end
    end
    return plan
end

-- How many of an item to carry for a session: the hours set, over how long it lasts.
function B:Recommended(slot, item)
    if slot == "potion" then return math.max(0, tonumber(Settings().potions) or 5) end
    local hours = tonumber(Settings().hours) or 2
    local minutes = self:Duration(slot, item)
    return math.max(1, math.ceil(hours * 60 / minutes)) + self:Reserve(slot)
end

-- A spare for each death: the elixir and the food go away when the character dies (the weapon buff stays), so a few more of
-- them are carried than the hours alone ask for (profile.buffs.reserve, 2).
function B:Reserve(slot)
    if slot ~= "pot" and slot ~= "food" and slot ~= "extra1" and slot ~= "extra2" then return 0 end
    return math.max(0, tonumber(Settings().reserve) or 2)
end

-- ============================================================================
-- The bags and the auras
-- ============================================================================

local function ItemName(item)
    if item.none then return T("pet_choose") end
    local name = item.id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(item.id)
    if type(name) ~= "string" or name == "" then name = item.name end
    return name
end
B.ItemName = ItemName

local function ItemIcon(item)
    local icon = item.id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id)
    return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- How many of an item the bags hold; an item with no id is looked for by its English name.
function B:Count(item)
    if item.none then return 0 end
    if item.id then
        local n = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(item.id) or (GetItemCount and GetItemCount(item.id)) or 0
        return tonumber(n) or 0
    end
    local total = 0
    if C_Container and C_Container.GetContainerItemInfo then
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            for slot = 1, (C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag) or 0) do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.itemName == item.name then total = total + (info.stackCount or 1) end
            end
        end
    end
    return total
end

local function Now() return GetTime and GetTime() or 0 end

-- The helpful auras of the player: {name (lower), spellId, icon, expires, duration (seconds)}.
local function PlayerAuras()
    local out = {}
    local function Add(name, spellId, icon, expires, duration)
        if issecretvalue and (issecretvalue(name) or issecretvalue(spellId) or issecretvalue(icon)) then
            out.hidden = true
            return
        end
        if issecretvalue and issecretvalue(expires) then expires = nil end
        if issecretvalue and issecretvalue(duration) then duration = nil end
        out[#out + 1] = {name = type(name) == "string" and name:lower() or "", spellId = spellId, icon = icon, expires = expires,
            duration = tonumber(duration)}
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not a then break end
            Add(a.name, a.spellId, a.icon, a.expirationTime, a.duration)
        end
    elseif UnitBuff then
        for i = 1, 40 do
            local name, icon, _, _, duration, expires, _, _, _, spellId = UnitBuff("player", i)
            if not name then break end
            Add(name, spellId, icon, expires, duration)
        end
    end
    return out
end
B.PlayerAuras = PlayerAuras

-- The aura an elixir gives: {name (lower), spellId, icon}, from the item's own spell and icon; nil while the game has not told yet.
local auraOf = {}
local function ElixirAura(item)
    if not item.id then return nil end
    local cached = auraOf[item.id]
    if cached then return cached end
    local spellName, spellId
    if C_Item and C_Item.GetItemSpell then
        local ok, n, id = pcall(C_Item.GetItemSpell, item.id)
        if ok then spellName, spellId = n, id end
    end
    if not spellName and not spellId then
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, item.id) end
        return nil
    end
    local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id)
    cached = {name = type(spellName) == "string" and spellName:lower() or "", spellId = spellId, icon = icon}
    auraOf[item.id] = cached
    return cached
end

-- ============================================================================
-- How long an item lasts
-- ============================================================================

-- The longest time a text tells, in minutes ("for 1 hour", "por 30 min", "15 Min."), or nil; seconds are left out (the
-- eating of a food: "over 21 sec").
local UNIT_PREFIX = {{"hour", 60}, {"hora", 60}, {"heure", 60}, {"stunde", 60}, {"minut", 1}}
local UNIT_EXACT = {h = 60, hr = 60, hrs = 60, std = 60, ora = 60, ore = 60, min = 1, mins = 1}
function B.ParseMinutes(text)
    if type(text) ~= "string" then return nil end
    local best
    for n, unit in text:lower():gmatch("(%d+)%s*(%a+)") do
        local per = UNIT_EXACT[unit]
        if not per then
            for _, u in ipairs(UNIT_PREFIX) do
                if unit:sub(1, #u[1]) == u[1] then per = u[2]; break end
            end
        end
        local m = per and tonumber(n) * per
        if m and m >= 1 and m <= 1440 and (not best or m > best) then best = m end
    end
    return best
end

local readMinutes = {}
-- What the item's description says it lasts (its spell's text, else its tooltip), or nil while the game has not told.
local function ItemMinutes(item)
    local id = item and item.id
    if not id then return nil end
    if readMinutes[id] then return readMinutes[id] end
    local m
    local aura = ElixirAura(item)
    if aura and aura.spellId then
        local text
        if C_Spell and C_Spell.GetSpellDescription then
            local ok, t = pcall(C_Spell.GetSpellDescription, aura.spellId)
            text = ok and t or nil
        elseif GetSpellDescription then
            local ok, t = pcall(GetSpellDescription, aura.spellId)
            text = ok and t or nil
        end
        m = B.ParseMinutes(text)
        if not m and C_Spell and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, aura.spellId) end
    end
    if not m and C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local ok, data = pcall(C_TooltipInfo.GetItemByID, id)
        for _, line in ipairs(ok and data and data.lines or {}) do
            local found = B.ParseMinutes(line.leftText)
            if found and (not m or found > m) then m = found end
        end
    end
    readMinutes[id] = m
    return m
end

-- How long an item of a slot lasts, in minutes: what the game showed of its effect, the table's figure, what the item's own
-- description says (an item of the player's), or the slot's.
function B:Duration(slot, item)
    local id = item and item.id
    local learned = id and Char().durations and tonumber(Char().durations[id])
    if learned then return learned end
    if item and item.dur then return item.dur end
    if item and item.mine then
        local m = ItemMinutes(item)
        if m then return m end
    end
    return DURATION[slot] or 60
end

-- Whether an item gives an effect that lasts (its time was seen, the table or its description tells one): an elixir does, a
-- healing potion does not.
local function Lasts(item)
    if not (item and item.id) then return false end
    local d = Char().durations
    if d and tonumber(d[item.id]) then return true end
    return (item.dur or ItemMinutes(item)) and true or false
end
B.Lasts = Lasts

-- An effect seen on: how long it lasts is kept for its item (seconds -> minutes).
local function Learn(item, seconds)
    if not (item and item.id and type(seconds) == "number" and seconds >= 60) then return end
    local c = Char()
    c.durations = c.durations or {}
    c.durations[item.id] = math.floor(seconds / 60 + 0.5)
end

local function SameAura(aura, want)
    if want.spellId and aura.spellId == want.spellId then return true end
    if want.name ~= "" and aura.name == want.name then return true end
    if want.icon and aura.icon == want.icon then return true end
    return false
end

-- Every elixir of the sheet for this class, all brackets, and the player's own: any of them counts as the elixir being on.
local function ClassElixirs(key)
    local list, seen = {}, {}
    for _, own in ipairs(B:CustomItems("pot") or {}) do
        if not seen[own] then seen[own] = true; list[#list + 1] = own end
    end
    for _, bracket in ipairs(B.BRACKETS) do
        local row = B.PLAN[bracket][key]
        for _, pot in ipairs(row and row.pot or {}) do
            if not seen[pot] then seen[pot] = true; list[#list + 1] = pot end
        end
    end
    return list
end

-- The scope on the ranged weapon: the enchantment's number and the damage it adds (the game's enchantments of the scopes:
-- 30 +1, 32 +2, 33 +3, 663 +5, 664 +7). -> enchant (0: none), damage or nil (a scope this table does not know); nil without a
-- ranged weapon.
local SCOPE_ENCHANT = {[30] = 1, [32] = 2, [33] = 3, [663] = 5, [664] = 7}
B.SCOPE_ENCHANT = SCOPE_ENCHANT
function B.RangedScope()
    local link = GetInventoryItemLink and GetInventoryItemLink("player", 18)
    if not link then return nil end
    local enchant = tonumber(link:match("item:%d+:(%d*)") or "") or 0
    return enchant, SCOPE_ENCHANT[enchant]
end

-- The aura of one of a list of items: true, the aura and the item; false when none is on; nil when no item's aura is known.
local function ListAura(list, auras)
    local known = false
    for _, item in ipairs(list or {}) do
        local want = ElixirAura(item)
        if want then
            known = true
            for _, a in ipairs(auras) do
                if SameAura(a, want) then return true, a, item end
            end
        end
    end
    if known then return false end
    return nil
end

-- Is the effect of a slot on? true / false, nil when it cannot be told now; then the aura seen and the item it is of.
function B:Active(slot, plan, auras)
    auras = auras or PlayerAuras()
    local own = plan and plan.lists and plan.lists[slot]
    if slot == "weapon" and plan and plan.weapon and plan.weapon.scope then
        local link = GetInventoryItemLink and GetInventoryItemLink("player", 18)
        if not link then return nil end                       -- no ranged weapon: nothing to tell
        local enchant = tonumber(link:match("item:%d+:(%d*)") or "") or 0
        return enchant > 0
    elseif slot == "weapon" then
        if not GetWeaponEnchantInfo then return nil end
        local ok, hasMain, ms = pcall(GetWeaponEnchantInfo)
        if not ok then return nil end
        if hasMain and type(ms) == "number" and not (issecretvalue and issecretvalue(ms)) and ms > 0 then
            return true, {expires = Now() + ms / 1000}
        end
        return hasMain and true or false
    elseif slot == "food" then
        for _, a in ipairs(auras) do
            for _, w in ipairs(WELL_FED) do
                if a.name:find(w, 1, true) then return true, a end
            end
        end
        -- a food of the player's that gives an aura of its own (not Well Fed)
        local on, a, it = ListAura(own, auras)
        if on then return true, a, it end
        return false
    elseif slot == "potion" then
        -- only a count to carry; but an item of the player's there that lasts (an elixir) is watched like the others
        local lasting = {}
        for _, it in ipairs(own or {}) do
            if Lasts(it) then lasting[#lasting + 1] = it end
        end
        if #lasting == 0 then return nil end
        return ListAura(lasting, auras)
    elseif slot == "petfood" then
        local h = self:PetHappiness()
        if not h then return nil end
        return h >= 3
    elseif slot == "pot" then
        -- the player's own elixirs when they chose some (a scroll in that slot is not on because a table's elixir is), else
        -- any elixir of the sheet for the class; nothing to compare with: cannot tell
        return ListAura(own or ClassElixirs(plan.key), auras)
    elseif slot == "extra1" or slot == "extra2" then
        return ListAura(own, auras)
    end
    return nil
end

-- The state of the three slots: {slot = {item, count, active, expires}}.
function B:Status(plan)
    plan = plan or self:Plan()
    if not plan then return nil end
    local auras = PlayerAuras()
    local out = {aurasHidden = auras.hidden}
    for _, slot in ipairs(SLOTS) do
        local item = plan[slot]
        if item then
            local count = 0
            for _, it in ipairs(plan.lists and plan.lists[slot] or {item}) do count = count + self:Count(it) end
            local active, aura, seen = self:Active(slot, plan, auras)
            -- the effect seen: how long it lasts is kept for its item (the food's Well Fed for the slot's item)
            if aura and aura.duration then Learn(seen or item, aura.duration) end
            local state = {slot = slot, item = item, count = count, active = active,
                expires = aura and aura.expires or nil,
                need = self:Recommended(slot, item), options = plan.options and plan.options[slot],
                custom = plan.custom and plan.custom[slot] or nil, list = plan.lists and plan.lists[slot] or nil,
                tablePick = plan.picks and plan.picks[slot] or nil,
                stockOnly = (slot == "potion" and active == nil) or nil}
            if item.scope then
                -- a scope stays: one is needed only while the weapon has none, or a weaker one than the table's
                local enchant, dmg = B.RangedScope()
                state.applied = dmg
                state.upgrade = state.active == true and dmg ~= nil and item.dmg ~= nil and dmg < item.dmg
                state.need = (state.active == false or state.upgrade) and 1 or 0
            end
            out[slot] = state
        end
    end
    return out
end

-- ============================================================================
-- Where to buy
-- ============================================================================

-- The nearest point where a vendor sells the item, on this continent: {mapId, x, y, name} or nil.
function B:VendorPoint(item)
    if not (item and item.id and QM.DB and QM.DB.GetItem) then return nil end
    local ok, data = pcall(QM.DB.GetItem, QM.DB, item.id)
    local vendors = ok and data and data.vendors
    if type(vendors) ~= "table" then return nil end
    local best, bestDist
    for _, npc in ipairs(vendors) do
        local npcId = type(npc) == "table" and npc[1] or npc
        local okL, locations = pcall(QM.DB.GetNPCSpawnLocations, QM.DB, npcId)
        if okL and type(locations) == "table" then
            for _, loc in ipairs(locations) do
                local d = QM.GetDistanceToPoint and QM:GetDistanceToPoint(loc.x, loc.y, loc.mapId)
                if d and (not bestDist or d < bestDist) then
                    local okN, npc = pcall(QM.DB.GetNPC, QM.DB, npcId)
                    local name = okN and npc and npc.name or nil
                    best, bestDist = {mapId = loc.mapId, x = loc.x, y = loc.y, name = name, dist = d}, d
                end
            end
        end
    end
    return best
end

local function Say(text) print(L["MSG_PREFIX"] .. " " .. text) end

-- The purchase of a slot: the arrow to the vendor that sells it, or to the auctioneer with the item on Korum Radar's list.
function B:Buy(slot)
    local plan = self:Plan()
    local item = plan and plan[slot]
    if not item then return false end
    if item.none then
        if QM.Options then QM.Options:Open() end
        return true
    end
    local name = ItemName(item)
    local qty = math.max(1, self:Recommended(slot, item) - self:Count(item))
    local vendor = self:VendorPoint(item)
    if vendor then
        QM:SetWaypoint(0, 0, vendor.x, vendor.y, vendor.mapId, T("buy_waypoint", name), true)
        local dist = QM.FormatDistance and QM:FormatDistance(vendor.dist, true) or T("dist_yd", vendor.dist)
        Say(T("buy_vendor", name, vendor.name or T("vendor_nearest"), dist))
        return true
    end
    local Town = QM.Townsfolk
    local pointed = Town and Town.GoToNearest and Town:GoToNearest("auctioneer")
    local listed = false
    local Radar = _G.GoldRadar
    if Radar and Radar.Buy and item.id then
        local buy = Radar.Buy
        local list = T("radar_list")
        local data = buy.Data and buy:Data()
        if data and data.lists and not data.lists[list] then data.lists[list] = {} end
        local ok = buy.Add and buy:Add(item.id, nil, qty, list)
        if ok then
            listed = true
            if buy.SetActive then buy:SetActive(list) end
        end
    end
    if not QM.DB then
        -- without Korum Leveling Guide there is no list of vendors to look in: the player is told what to buy, and where it may be
        Say(T("buy_unknown", name, qty, listed and T("buy_ah_listed", T("radar_list")) or "."))
        return true
    end
    Say(T("buy_ah", name, qty, pointed and T("buy_ah_arrow") or "", listed and T("buy_ah_listed", T("radar_list")) or "."))
    return true
end

-- ============================================================================
-- What is missing, for the Auction House
-- ============================================================================

-- What the strip is short of: {{id, name, qty}, ...}. A slot with a list of the player's asks for the first of the list; a
-- scope only while the weapon needs it; the pet's food not chosen yet, nothing.
function B:Missing()
    local plan = self:Plan()
    local status = plan and self:Status(plan)
    local out = {}
    for _, slot in ipairs(SLOTS) do
        local s = status and status[slot]
        local item = s and (s.list and s.list[1] or s.item)
        local qty = s and ((s.need or 0) - (s.count or 0)) or 0
        if item and item.id and qty > 0 then out[#out + 1] = {id = item.id, name = ItemName(item), qty = qty, slot = slot} end
    end
    return out
end

-- Korum Radar's shopping list of the leveling buffs made what is missing now (the maximum price of an item already on it is
-- kept; a new one starts at what the Radar saw it at, plus a tenth). -> how many items, or nil without the Radar.
function B:FillRadarList()
    local Radar = _G.GoldRadar
    local buy = Radar and Radar.Buy
    if not (buy and buy.Data and buy.CreateList) then return nil end
    local name = T("radar_list")
    local data = buy:Data()
    local old = {}
    for _, e in ipairs(data and data.lists and data.lists[name] or {}) do old[e.id] = e.max end
    local entries = {}
    for _, m in ipairs(self:Missing()) do
        local max = old[m.id]
        if not max or max == 0 then
            local seen = Radar.Market and Radar.Market.Seen and Radar.Market:Seen(m.id)
            max = seen and seen.price and math.floor(seen.price * 1.1) or 0
        end
        entries[#entries + 1] = {id = m.id, name = m.name, maxPrice = max, quantity = m.qty}
    end
    if #entries == 0 then
        if data and data.lists and data.lists[name] then data.lists[name] = {} end
        return 0
    end
    buy:CreateList(name, entries)
    return #entries
end

-- ============================================================================
-- The warning
-- ============================================================================

local WARN_EVERY = 300            -- seconds before the same effect is told again while it stays off
local lastWarn = {}               -- slot -> time
local lastActive = {}             -- slot -> the last known state

local function Toast(text)
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, text, 1, 0.82, 0.2, 1)
    end
end


-- Tells what is off. `force`: also the ones already told (login, a level-up, a death).
function B:Warn(force)
    if not Settings().enabled or not Settings().warn then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if UnitAffectingCombat and UnitAffectingCombat("player") then return end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return end
    local plan = self:Plan()
    if not plan then return end
    local status = self:Status(plan)
    local lines = {}
    local now = Now()
    for _, slot in ipairs(SLOTS) do
        local s = status[slot]
        if s and s.active == false then
            local dropped = lastActive[slot] == true
            if force or dropped or not lastWarn[slot] or now - lastWarn[slot] >= WARN_EVERY then
                lastWarn[slot] = now
                local name = ItemName(s.item)
                local have = s.item.none and T("warn_pet_choose")
                    or (s.count > 0 and T("warn_have", s.count, s.need or 0) or T("warn_none"))
                local what = s.item.scope and T("eff_scope") or SlotEffect(slot)
                lines[#lines + 1] = T("warn_line", what, name, have)
            end
        end
        if s then lastActive[slot] = s.active end
    end
    for _, text in ipairs(lines) do
        Say(text)
        Toast(text)
    end
    if #lines > 0 and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING and Settings().sound ~= false then
        pcall(PlaySound, SOUNDKIT.RAID_WARNING)
    end
end

-- ============================================================================
-- The strip
-- ============================================================================

-- Korum's colours (Kit.lua): green while the effect is on, red while it is off, grey while it cannot be told
local KC = QM.Kit and QM.Kit.COLORS or {}
local DESIGN = {
    on = KC.success or {0.35, 0.85, 0.45}, off = KC.error or {0.95, 0.35, 0.35}, unknown = KC.textMuted or {0.52, 0.53, 0.58},
    bg = KC.bgDarkest or {0.025, 0.045, 0.055}, accent = KC.accent or {0.25, 0.85, 0.80}, warn = KC.warning or {1, 0.75, 0.3},
}
local SIZE = 38
local GAP, PAD = 10, 8

local function Position()
    local s = Settings()
    return s.point
end

local function UseMacro(slot, item)
    local id = item.id
    if not id then return nil end
    if slot == "weapon" and item.scope then return "/use item:" .. id .. "\n/use 18" end
    if slot == "weapon" then return "/use item:" .. id .. "\n/use 16" end
    if slot == "petfood" then
        -- Feed Pet (6991), then the food
        local feed = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(6991)) or (GetSpellInfo and GetSpellInfo(6991))
        if feed then return "/cast " .. feed .. "\n/use item:" .. id end
    end
    return "/use item:" .. id
end

local function BuildButton(frame, index, slot)
    local b = CreateFrame("Button", "KorumProvisionsBuff" .. slot, frame, "SecureActionButtonTemplate")
    b:SetSize(SIZE, SIZE)
    b:SetPoint("LEFT", frame, "LEFT", PAD + (index - 1) * (SIZE + GAP), 8)
    b:RegisterForClicks("AnyUp", "AnyDown")
    b.slot = slot
    -- the state is the edge of a rounded frame around the icon (Korum's card art); a plain square where the kit is missing
    local Kit = QM.Kit
    if Kit and Kit.NineSlice then
        b.ring = Kit.NineSlice(b, Kit.Icon("border"), 6, nil, nil, "OVERLAY", 2)
        b.ring:SetColor(DESIGN.unknown[1], DESIGN.unknown[2], DESIGN.unknown[3], 1)
        b.ringGlow = Kit.NineSlice(b, Kit.Icon("card"), 6, nil, nil, "BACKGROUND", 0)
        b.ringGlow:SetColor(0, 0, 0, 0.35)
    end
    b.border = {SetColorTexture = function(_, r, g, bl, a)
        if b.ring then b.ring:SetColor(r, g, bl, (a or 1) * 0.9) end
    end}
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 3, -3)
    b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetFont((QM.GetFont and QM:GetFont()) or "Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
    -- "have/recommended" under the icon, in plain coloured words (never over the icon: the edge cut it)
    b.count:SetPoint("TOP", b, "BOTTOM", 0, -3)
    b.time = b:CreateFontString(nil, "OVERLAY")
    b.time:SetFont((QM.GetFont and QM:GetFont()) or "Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    b.time:SetPoint("BOTTOM", b, "BOTTOM", 0, 3)          -- the time left, small, on the icon
    b:SetScript("OnEnter", function(self)
        local s = B.status and B.status[self.slot]
        if not s then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine((s.item.scope and T("slot_scope") or SlotLabel(self.slot)) .. ": " .. ItemName(s.item), 1, 1, 1)
        if s.item.scope then
            GameTooltip:AddLine(T("tip_scope"), 0.7, 0.75, 0.8, true)
            if s.upgrade then
                GameTooltip:AddLine(T("tip_scope_upgrade", s.applied, s.item.dmg),
                    DESIGN.warn[1], DESIGN.warn[2], DESIGN.warn[3], true)
            elseif s.active == true and s.applied then
                GameTooltip:AddLine(T("tip_scope_has", s.applied), 0.7, 0.75, 0.8, true)
            elseif s.active == true then
                GameTooltip:AddLine(T("tip_scope_unknown"), 0.7, 0.75, 0.8, true)
            end
        end
        if s.item.none then
            GameTooltip:AddLine(T("tip_pet_choose"), DESIGN.warn[1], DESIGN.warn[2], DESIGN.warn[3], true)
            GameTooltip:Show()
            return
        end
        if s.stockOnly then
            -- nothing to watch: only how many
        elseif self.slot == "petfood" and s.active ~= nil then
            local c = s.active and DESIGN.on or DESIGN.off
            GameTooltip:AddLine(T(s.active and "tip_pet_happy" or "tip_pet_hungry"), c[1], c[2], c[3])
        elseif s.active == true then
            GameTooltip:AddLine(T("tip_on"), DESIGN.on[1], DESIGN.on[2], DESIGN.on[3])
        elseif s.active == false then
            GameTooltip:AddLine(T("tip_off"), DESIGN.off[1], DESIGN.off[2], DESIGN.off[3])
        else
            GameTooltip:AddLine(T("tip_unknown"), 0.7, 0.7, 0.7)
        end
        local hours = tonumber(Settings().hours) or 2
        local spare = B:Reserve(self.slot)
        if s.stockOnly or self.slot == "potion" then
            GameTooltip:AddLine(T("tip_rec_potion", s.need or 0, s.count), s.count < (s.need or 0) and 1 or 0.8,
                s.count < (s.need or 0) and 0.55 or 0.9, s.count < (s.need or 0) and 0.45 or 1, true)
        elseif s.item.scope then
            -- a scope does not run out: one, and only while the weapon needs it
            GameTooltip:AddLine(T("tip_rec_scope", s.need or 0, s.count), s.count < (s.need or 0) and 1 or 0.8,
                s.count < (s.need or 0) and 0.55 or 0.9, s.count < (s.need or 0) and 0.45 or 1, true)
        else
            GameTooltip:AddLine(T("tip_rec", s.need or 0, hours,
                B:Duration(self.slot, s.item), spare > 0 and T("tip_spare", spare) or "", s.count),
                s.count < (s.need or 0) and 1 or 0.8, s.count < (s.need or 0) and 0.55 or 0.9, s.count < (s.need or 0) and 0.45 or 1, true)
        end
        if s.custom then
            GameTooltip:AddLine(T("tip_custom"), DESIGN.accent[1], DESIGN.accent[2], DESIGN.accent[3], true)
            if s.list and #s.list > 1 then
                local names = {}
                for _, it in ipairs(s.list) do names[#names + 1] = ItemName(it) end
                GameTooltip:AddLine(T("tip_list", table.concat(names, ", ")), 0.7, 0.75, 0.8, true)
            end
            local pick = s.tablePick
            if pick and not pick.none and pick ~= s.item then
                GameTooltip:AddLine(T("tip_table", ItemName(pick)), 0.7, 0.75, 0.8, true)
            end
        elseif s.options and #s.options > 1 then
            local others = {}
            for _, it in ipairs(s.options) do if it ~= s.item then others[#others + 1] = ItemName(it) end end
            if #others > 0 then GameTooltip:AddLine(T("tip_others", table.concat(others, ", ")), 0.7, 0.75, 0.8, true) end
        end
        if s.count > 0 then
            GameTooltip:AddLine(T("tip_use"), 0.8, 0.9, 1)
        else
            GameTooltip:AddLine(T("tip_buy"), 1, 0.82, 0.2)
        end
        GameTooltip:AddLine(T("note"), 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- the purchase is not a secure action: it runs when the click comes up and there was nothing to use
    b:HookScript("PostClick", function(self, _, down)
        if down then return end
        if not self.haveItem then B:Buy(self.slot) end
    end)
    return b
end

function B:BuildFrame()
    if self.frame then return self.frame end
    local f = CreateFrame("Frame", "KorumProvisionsStrip", UIParent)
    f:SetSize(PAD * 2 + 3 * SIZE + 2 * GAP, SIZE + PAD * 2 + 18)
    local Kit = QM.Kit
    if Kit and Kit.Rounded then
        f.surface, f.outline = Kit.Rounded(f, 10, DESIGN.bg[1], DESIGN.bg[2], DESIGN.bg[3], 0.75, 0.1)
    end
    -- the tab is always there (to drag it and to reach the settings); the card behind the icons fades in with the mouse over it
    local shown = 0
    local function Look(a)
        if f.surface then f.surface:SetColor(DESIGN.bg[1], DESIGN.bg[2], DESIGN.bg[3], 0.75 * a) end
        if f.outline then f.outline:SetColor(1, 1, 1, 0.1 * a) end
    end
    f:SetScript("OnUpdate", function(self, elapsed)
        local over = (MouseIsOver and (MouseIsOver(self) or (self.grip and MouseIsOver(self.grip)))) or self.dragging
        local target = over and 1 or 0
        if shown ~= target then
            shown = target > shown and math.min(1, shown + (elapsed or 0) * 6) or math.max(0, shown - (elapsed or 0) * 3)
            Look(shown)
        end
    end)
    f.Look = Look
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    local pos = Position()
    if pos then
        f:SetPoint(pos[1] or "TOP", UIParent, pos[1] or "TOP", pos[2] or 0, pos[3] or -120)
    else
        f:SetPoint("TOP", UIParent, "TOP", 0, -120)
    end
    -- The strip moves by its tab, never by the icons: dragging an icon used the item while it moved
    local grip = CreateFrame("Frame", nil, f)
    grip:SetSize(96, 18)
    grip:SetPoint("BOTTOM", f, "TOP", 0, -2)
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    -- a right click on the tab: the settings
    grip:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and QM.Options then QM.Options:Open() end
    end)
    -- the tab: a pill with the logo and the name, Korum's way
    local function Paint(hover)
        if grip.pill then grip.pill:SetColor(DESIGN.accent[1], DESIGN.accent[2], DESIGN.accent[3], hover and 0.32 or 0.16) end
    end
    if Kit and Kit.PillIn then grip.pill = Kit.PillIn(grip, 16, "BACKGROUND") end
    grip.logo = grip:CreateTexture(nil, "ARTWORK")
    grip.logo:SetSize(14, 14)
    grip.logo:SetPoint("LEFT", 6, 0)
    grip.logo:SetTexture(Kit and Kit.LOGO or nil)
    grip.dots = grip:CreateFontString(nil, "OVERLAY")
    grip.dots:SetFont((Kit and Kit.Font and Kit.Font()) or "Fonts\\FRIZQT__.TTF", 10, "")
    grip.dots:SetPoint("LEFT", grip.logo, "RIGHT", 5, 0)
    grip.dots:SetText(T("grip"))
    grip.dots:SetTextColor(0.75, 0.95, 0.93)
    Paint(false)
    grip:SetScript("OnEnter", function(self)
        Paint(true)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(T("grip_drag"), 1, 1, 1)
        GameTooltip:AddLine(T("grip_right"), 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() Paint(false); GameTooltip:Hide() end)
    grip:SetScript("OnDragStart", function() if not (InCombatLockdown and InCombatLockdown()) then f.dragging = true; f:StartMoving() end end)
    grip:SetScript("OnDragStop", function()
        f.dragging = false
        f:StopMovingOrSizing()
        local p, _, _, x, y = f:GetPoint()
        Settings().point = {p, x, y}
    end)
    f.grip = grip
    -- the tab is as wide as its words
    local words = grip.dots.GetStringWidth and grip.dots:GetStringWidth() or 60
    grip:SetWidth(6 + 14 + 5 + words + 10)
    f.Look(0)
    f.buttons = {}
    for i, slot in ipairs(SLOTS) do f.buttons[slot] = BuildButton(f, i, slot) end
    f:Hide()
    self.frame = f
    return f
end

local function Minutes(expires)
    if not expires or expires <= 0 then return "" end
    local left = expires - Now()
    if left <= 0 then return "" end
    if left >= 3600 then return string.format("%dh", math.floor(left / 3600)) end
    if left >= 60 then return string.format("%dm", math.floor(left / 60)) end
    return string.format("%ds", math.floor(left))
end

-- The look of one icon from its state: the item's picture, the colour of its edge, the count and the time left. None of it is
-- secure, so it is drawn in a fight too.
local function Paint(b, s)
    local short = s.count < (s.need or 0)
    b.icon:SetTexture(ItemIcon(s.item))
    local c = s.upgrade and DESIGN.warn or (s.active == true and DESIGN.on or (s.active == false and DESIGN.off or DESIGN.unknown))
    local off = s.active == false
    if s.stockOnly then
        -- the potion: green with enough, amber while short, red with none
        local none = s.count == 0 and (s.need or 0) > 0
        c = none and DESIGN.off or (short and DESIGN.warn or DESIGN.on)
        off = none
    end
    b.border:SetColorTexture(c[1], c[2], c[3], 1)
    b.icon:SetDesaturated(off)
    b.icon:SetAlpha(off and 0.6 or 1)
    -- what the bags hold over what a session asks for: red while short
    b.count:SetText(string.format("%d/%d", s.count, s.need or 0))
    if short then b.count:SetTextColor(1, 0.5, 0.45) else b.count:SetTextColor(0.6, 0.92, 0.66) end
    b.time:SetText(Minutes(s.expires))
    b.haveItem = s.count > 0
end

-- In a fight the game hides the player's auras from addons (the list comes back empty, or with hidden values): an effect seen
-- on before the fight stays on, with its time, until the moment it was seen to end. The fight's end reads the auras again.
local function InFight()
    return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) or false
end
B.InFight = InFight

local function Hold(status, prev)
    if not (status and prev) then return end
    for _, slot in ipairs(SLOTS) do
        local s, p = status[slot], prev[slot]
        if s and p and s.active == false and p.active == true and not s.stockOnly
            and not (p.expires and p.expires > 0 and p.expires <= Now()) then
            s.active, s.expires = true, p.expires
        end
    end
end

-- In a fight: the icons on the strip are drawn again (colour, count, time), but none is shown, hidden or moved and what a
-- click does stays (the icons are secure buttons: the game blocks that in a fight). Those wait for the fight's end.
function B:RefreshInCombat()
    local f = self.frame
    local prev = self.status
    if not (f and prev and Settings().enabled and Settings().hud) then return end
    local plan = self:Plan()
    local status = plan and self:Status(plan)
    if not status then return end
    Hold(status, prev)
    for _, slot in ipairs(SLOTS) do
        local b, s, p = f.buttons[slot], status[slot], prev[slot]
        if s and b and b:IsShown() then
            Paint(b, s)
            if not (p and p.item == s.item) then b.pending = true end
        end
        if not s then status[slot] = p end
    end
    self.status = status
end

-- Draws the strip from the state; the secure part (shown, hidden, moved, what a click does) only out of combat.
function B:Refresh()
    if InCombatLockdown and InCombatLockdown() then return self:RefreshInCombat() end
    local plan = Settings().enabled and self:Plan() or nil
    if not plan or not Settings().hud then
        if self.frame then self.frame:Hide() end
        self.status = nil
        return
    end
    local f = self:BuildFrame()
    local status = self:Status(plan)
    -- the start of a fight, before the game locks the strip: the auras are already hidden
    if InFight() then Hold(status, self.status) end
    self.status = status
    local inCombat = InCombatLockdown and InCombatLockdown()
    local shownAny = false
    local x = 0
    for _, slot in ipairs(SLOTS) do
        local b = f.buttons[slot]
        local s = status[slot]
        local short = s and s.count < (s.need or 0)
        -- "only what is missing": an icon goes while its effect is on (or, the potion, while enough are carried)
        if s and Settings().onlyMissing and not short and not s.upgrade and (s.active == true or s.stockOnly) then s = nil end
        if s then
            shownAny = true
            b:ClearAllPoints()
            b:SetPoint("LEFT", f, "LEFT", PAD + x * (SIZE + GAP), 8)
            x = x + 1
            Paint(b, s)
            if not inCombat then
                local macro = s.count > 0 and UseMacro(slot, s.item) or nil
                b:SetAttribute("type", macro and "macro" or nil)
                b:SetAttribute("macrotext", macro)
                b.pending = nil
            else
                b.pending = true
            end
            b:Show()
        else
            b:Hide()
        end
    end
    f:SetWidth(PAD * 2 + x * SIZE + math.max(0, x - 1) * GAP)
    f:SetShown(shownAny)
end

-- ============================================================================
-- Command
-- ============================================================================

local function Describe()
    local plan = B:Plan()
    if not plan then
        local level = PlayerLevel()
        Say(level < B.BRACKETS[1] and T("d_start", B.BRACKETS[1])
            or (level > LAST_LEVEL and T("d_end", LAST_LEVEL) or T("d_none")))
        return
    end
    local status = B:Status(plan)
    Say(T("d_head", plan.bracket, plan.key))
    for _, slot in ipairs(SLOTS) do
        local s = status[slot]
        if s then
            local state = s.active == true and ("|cFF59D973" .. T("d_on") .. "|r") or (s.active == false and ("|cFFF25959" .. T("d_off") .. "|r") or "?")
            if s.stockOnly then state = string.format("%d/%d", s.count, s.need or 0) end
            print(T("d_line", s.item.scope and T("slot_scope") or SlotLabel(slot), ItemName(s.item), state, s.count))
        elseif slot == "weapon" and B:SlotShown("weapon") then
            print(T("d_noweapon", SlotLabel(slot)))
        end
    end
end

function B:HandleCommand(arg)
    arg = (arg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local s = Settings()
    if arg == "on" then self:SetEnabled(true); Say(T("c_on"))
    elseif arg == "off" then self:SetEnabled(false); Say(T("c_off"))
    elseif arg == "warn" then s.warn = not s.warn; Say(T(s.warn and "c_warn_on" or "c_warn_off"))
    elseif arg == "hud" then s.hud = not s.hud; self:Refresh(); Say(T(s.hud and "c_hud_on" or "c_hud_off"))
    elseif arg == "feral" or arg == "caster" then s.druid = arg; self:Refresh(); Say(T("c_druid_" .. arg))
    elseif arg == "efeitos" or arg == "effects" then
        local lines, missing = B:DescribeCandidates()
        Say(T("c_effects", #lines))
        for _, line in ipairs(lines) do print("  " .. line) end
        if missing > 0 then Say(T("c_effects_missing", missing)) end
    elseif arg:match("^horas") or arg:match("^hours") then
        local h = tonumber(arg:match("(%d+)"))
        if h and h >= 1 and h <= 12 then s.hours = h; self:Refresh(); Say(T("c_hours", h)) end
    elseif arg == "reset" then s.point = nil; if self.frame then self.frame:ClearAllPoints(); self.frame:SetPoint("TOP", UIParent, "TOP", 0, -120) end
    else
        self:Refresh()
        Describe()
        self:Warn(true)
    end
end

-- ============================================================================
-- Events
-- ============================================================================

function QM:InitializeBuffs()
    if B.events or type(CreateFrame) ~= "function" or QM.isMoP then return end
    local frame = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "UNIT_AURA", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED",
        "PLAYER_ALIVE", "PLAYER_UNGHOST", "UNIT_INVENTORY_CHANGED", "GET_ITEM_INFO_RECEIVED", "PLAYER_TALENT_UPDATE",
        "UNIT_HAPPINESS", "UNIT_PET", "LFG_PROPOSAL_SHOW", "READY_CHECK"}) do
        pcall(frame.RegisterEvent, frame, event)
    end
    local pending
    local function Later(force)
        -- the events come in bursts: one look a moment after the last
        pending = pending or force
        if B.scheduled then return end
        B.scheduled = true
        C_Timer.After(0.6, function()
            B.scheduled = false
            local f = pending
            pending = nil
            B:Refresh()
            B:Warn(f)
        end)
    end
    frame:SetScript("OnEvent", function(_, event, unit)
        if event == "UNIT_AURA" and unit ~= "player" then return end
        if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
        if event == "PLAYER_ENTERING_WORLD" then
            C_Timer.After(5, function() B:Refresh(); B:Warn(true) end)
        elseif event == "PLAYER_LEVEL_UP" then
            C_Timer.After(2, function() B:Refresh(); B:Warn(true) end)
        elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
            C_Timer.After(3, function() B:Refresh(); B:Warn(true) end)
        elseif event == "LFG_PROPOSAL_SHOW" or event == "READY_CHECK" then
            -- a dungeon about to start: everything that is off, told again
            if Settings().queueWarn ~= false then B:Refresh(); B:Warn(true) end
        elseif event == "PLAYER_REGEN_ENABLED" then
            C_Timer.After(1, function() B:Refresh(); B:Warn(false) end)
        else
            Later(false)
        end
    end)
    -- the times on the icons move and an effect may end with no event the module hears: a slow tick
    local acc = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + (elapsed or 0)
        if acc < 10 then return end
        acc = 0
        if B.status then B:Refresh(); B:Warn(false) end
    end)
    B.events = frame
end
