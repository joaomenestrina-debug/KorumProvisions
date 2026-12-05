"""Korum Provisions, buffs of the leveling (Buffs.lua; moved from the guide's Modules/Buffs.lua): the sheet by level and class, the effects read from the auras, the warning, and the
way to buy what is missing."""
import pathlib
import sys
import unittest

from lupa import lua51

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from client_mock import FRAMES

ROOT = pathlib.Path(__file__).resolve().parent.parent


class BuffsTest(unittest.TestCase):
    def setUp(self):
        lua = self.lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        lua.execute(FRAMES)
        lua.execute("""
            QM = {L = setmetatable({MSG_PREFIX = "KLG"}, {__index = function(_, k) return k end}), db = {profile = {}}, isMoP = false}
            LEVEL, CLASS, COMBAT, DEAD = 20, "WARRIOR", false, false
            NOW = 1000
            function GetTime() return NOW end
            function UnitLevel() return LEVEL end
            function UnitClass() return "Guerreiro", CLASS end
            function InCombatLockdown() return COMBAT end
            function UnitIsDeadOrGhost() return DEAD end
            UIErrorsFrame = NewFrame(); TOASTS = {}
            UIErrorsFrame.AddMessage = function(_, text) TOASTS[#TOASTS + 1] = text end
            -- the bags: id -> count
            BAGS = {}
            ICONS = {[2454] = 111, [3391] = 112, [2457] = 113, [5480] = 114, [2871] = 115}
            SPELLS = {[2454] = {"Força Menor", 9000}, [3391] = {"Força de Ogro", 9001}}
            C_Item = {
                GetItemCount = function(id) return BAGS[id] or 0 end,
                GetItemNameByID = function(id) return "item" .. id end,
                GetItemIconByID = function(id) return ICONS[id] end,
                GetItemSpell = function(id) local s = SPELLS[id]; if s then return s[1], s[2] end end,
                RequestLoadItemDataByID = function() end,
            }
            AURAS = {}
            C_UnitAuras = {GetAuraDataByIndex = function(_, i) return AURAS[i] end}
            WEAPON = false
            function GetWeaponEnchantInfo() return WEAPON end
            GameTooltip = NewFrame()
            -- where to buy
            VENDOR = nil
            QM.DB = {GetItem = function(_, id) return VENDOR and {vendors = {777}} or {} end,
                     GetNPCSpawnLocations = function() return VENDOR and {{mapId = 1, x = 40, y = 50}} or nil end,
                     GetNPC = function() return {name = "Ferreiro Brann"} end}
            function QM:GetDistanceToPoint() return 120 end
            function QM:FormatDistance(d) return d .. " jardas" end
            WAYPOINTS = {}
            function QM:SetWaypoint(q, o, x, y, map, text) WAYPOINTS[#WAYPOINTS + 1] = {x = x, y = y, map = map, text = text}; return true end
            QM.Townsfolk = {GoToNearest = function(_, key) AH_CALLS = (AH_CALLS or 0) + 1; return true end}
            ADDED = {}
            GoldRadar = {Buy = {Data = function() return {lists = {}} end, Add = function(_, id, max, qty, list) ADDED[#ADDED + 1] = {id = id, qty = qty, list = list}; return true end,
                                SetActive = function() end}}
        """)
        lua.execute("GetLocale = function() return 'ptBR' end")
        lua.eval("function(src, ns) assert(loadstring(src, 'Locales.lua'))('KorumProvisions', ns) end")(
            (ROOT / "Locales.lua").read_text(encoding="utf-8"), lua.eval("QM"))
        lua.eval("function(src) assert(loadstring(src, 'Buffs.lua'))('KorumProvisions', QM) end")(
            (ROOT / "Buffs.lua").read_text(encoding="utf-8"))
        self.B = lua.eval("QM.Buffs")
        self.call = lua.eval("function(o, m, ...) return o[m](o, ...) end")

    def said(self):
        return [self.lua.eval(f"PRINTS[{i}]") for i in range(1, self.lua.eval("#PRINTS") + 1)]

    # ------------------------------------------------------------------ the sheet
    def test_the_brackets(self):
        f = self.lua.eval("QM.Buffs.BracketOf")
        self.assertIsNone(f(14))
        self.assertEqual((f(15), f(24), f(25), f(34), f(35), f(44), f(45), f(54), f(55), f(60)), (15, 15, 25, 25, 35, 35, 45, 45, 55, 55))
        self.assertIsNone(f(61))

    def plan(self):
        return self.call(self.B, "Plan")

    def test_a_warrior_at_level_20(self):
        p = self.plan()
        self.assertEqual((p.bracket, p.key), (15, "WARRIOR"))
        self.assertEqual((p.pot.id, p.weapon.id, p.food.id), (2454, 2871, 5480))

    def test_levels_outside_the_sheet_have_no_plan(self):
        self.lua.execute("LEVEL = 10")
        self.assertIsNone(self.plan())
        self.lua.execute("LEVEL = 61")
        self.assertIsNone(self.plan())

    def test_a_hunters_weapon_slot_is_a_scope_on_the_ranged_weapon(self):
        self.lua.execute("CLASS = 'HUNTER'; LEVEL = 30")
        p = self.plan()
        self.assertEqual(p.pot.id, 3390)                  # Lesser Agility
        self.assertEqual(p.weapon.name, "Accurate Scope")
        self.lua.execute("RANGED = 'item:2825::::::::30:::::'; function GetInventoryItemLink(_, slot) return slot == 18 and RANGED or nil end")
        self.assertFalse(self.active("weapon"))           # no enchantment on the bow
        self.lua.execute("RANGED = 'item:2825:33:::::::30:::::'")
        self.assertTrue(self.active("weapon"))
        self.lua.execute("BAGS[4407] = 1; RANGED = 'item:2825::::::::30:::::'")
        self.call(self.B, "Refresh")
        weapon = self.lua.eval("KorumProvisionsBuffweapon")
        self.assertEqual(weapon._attr["macrotext"], "/use item:4407\n/use 18")   # onto the ranged weapon
        self.assertEqual(weapon.count._text, "1/1")
        # a weaker scope on the bow (+2, Standard): it is told apart, and one Accurate is asked for
        self.lua.execute("RANGED = 'item:2825:32:::::::30:::::'")
        self.call(self.B, "Refresh")
        s = self.lua.eval("QM.Buffs.status.weapon")
        self.assertTrue(s.upgrade)
        self.assertEqual(s.applied, 2)
        self.assertEqual(weapon.count._text, "1/1")
        # the same scope as the table's: nothing to do
        self.lua.execute("RANGED = 'item:2825:33:::::::30:::::'")
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval("QM.Buffs.status.weapon").upgrade)
        self.assertEqual(weapon.count._text, "1/0")

    def test_the_sheet_by_bracket_and_class(self):
        names = {}
        for level, cls in ((15, "ROGUE"), (25, "SHAMAN"), (35, "MAGE"), (35, "PRIEST"), (25, "WARLOCK"), (15, "PALADIN")):
            self.lua.execute(f"LEVEL = {level}; CLASS = '{cls}'")
            p = self.plan()
            names[(level, cls)] = (p.pot.name, p.weapon and p.weapon.name, p.food.name)
        self.assertEqual(names[(15, "ROGUE")], ("Elixir of Minor Agility", "Heavy Sharpening Stone", "Hot Lion Chops"))
        self.assertEqual(names[(25, "SHAMAN")], ("Elixir of Brute Force", "Solid Weightstone", "Bear Brisket"))
        self.assertEqual(names[(35, "MAGE")], ("Lesser Arcane Elixir", "Minor Wizard Oil", "Nightfin Soup"))
        self.assertEqual(names[(35, "PRIEST")], ("Lesser Arcane Elixir", "Minor Wizard Oil", "Nightfin Soup"))
        self.assertEqual(names[(25, "WARLOCK")], ("Lesser Arcane Elixir", "Minor Wizard Oil", "Smoked Sagefish"))
        self.assertEqual(names[(15, "PALADIN")], ("Elixir of Minor Strength", "Heavy Sharpening Stone", "Lean Venison"))

    def test_every_item_of_the_sheet_has_an_id(self):
        missing = self.lua.eval("(function() local out = {} for k, v in pairs(QM.Buffs.ITEM) do if not v.id then out[#out + 1] = k end end return table.concat(out, ',') end)()")
        self.assertEqual(missing, "")
        self.assertEqual(self.lua.eval("QM.Buffs.ITEM.bearBrisket.id"), 250074)

    def test_a_druid_is_a_feral_or_a_caster(self):
        self.lua.execute("CLASS = 'DRUID'; LEVEL = 36")
        self.lua.execute("QM.Gear = {Role = function() return 'agimelee' end}")
        self.assertEqual(self.plan().key, "DRUID_FERAL")
        self.assertEqual(self.plan().pot.name, "Elixir of Agility")
        self.lua.execute("QM.Gear = {Role = function() return 'caster' end}")
        self.assertEqual(self.plan().key, "DRUID_CASTER")
        self.lua.execute("QM.db.profile.buffs.druid = 'feral'")                       # the choice wins
        self.assertEqual(self.plan().key, "DRUID_FERAL")

    def test_mop_has_no_plan(self):
        self.lua.execute("QM.isMoP = true")
        self.assertIsNone(self.plan())

    # ------------------------------------------------------------------ the effects
    def active(self, slot):
        return self.lua.eval(f"function() return (QM.Buffs:Active('{slot}', QM.Buffs:Plan())) end")()

    def test_food_is_well_fed_in_any_language(self):
        self.assertFalse(self.active("food"))
        self.lua.execute("AURAS = {{name = 'Bem alimentado', spellId = 1, icon = 5}}")
        self.assertTrue(self.active("food"))
        self.lua.execute("AURAS = {{name = 'Well Fed', spellId = 1, icon = 5}}")
        self.assertTrue(self.active("food"))

    def test_the_weapon_buff_is_the_enchantment_of_the_weapon(self):
        self.assertFalse(self.active("weapon"))
        self.lua.execute("WEAPON = true")
        self.assertTrue(self.active("weapon"))

    def test_the_elixir_by_the_spell_of_the_item_its_name_or_its_icon(self):
        self.assertFalse(self.active("pot"))
        self.lua.execute("AURAS = {{name = 'outra coisa', spellId = 9000, icon = 1}}")
        self.assertTrue(self.active("pot"))                                            # by the spell id
        self.lua.execute("AURAS = {{name = 'Força Menor', spellId = 1, icon = 1}}")
        self.assertTrue(self.active("pot"))                                            # by the name
        self.lua.execute("AURAS = {{name = 'x', spellId = 1, icon = 111}}")
        self.assertTrue(self.active("pot"))                                            # by the icon
        self.lua.execute("AURAS = {{name = 'Força de Ogro', spellId = 9001, icon = 1}}")
        self.assertTrue(self.active("pot"))                                            # another elixir of the class counts too

    def test_an_elixir_whose_aura_is_unknown_is_not_taken_for_off(self):
        self.lua.execute("SPELLS = {}")
        self.assertIsNone(self.active("pot"))

    # ------------------------------------------------------------------ the player's own items
    def test_an_item_of_the_players_takes_the_slot_until_put_back(self):
        self.lua.execute("SPELLS[9999] = {'Frasco Próprio', 8888}; ICONS[9999] = 333")
        ok, msg = self.call(self.B, "SetCustom", "pot", 9999)
        self.assertTrue(ok)
        self.assertIn("item9999", msg)
        p = self.plan()
        self.assertEqual(p.pot.id, 9999)
        self.assertTrue(p.custom.pot)
        self.assertEqual(self.call(self.B, "Plan", True).pot.id, 2454)               # the table's, for the settings page
        self.assertEqual(self.lua.eval("QM.db.char.custom.pot[1].id"), 9999)        # kept per character
        # its aura is the elixir being on; the table's elixirs still count too
        self.assertFalse(self.active("pot"))
        self.lua.execute("AURAS = {{name = 'x', spellId = 8888, icon = 1}}")
        self.assertTrue(self.active("pot"))
        # at another level it stays
        self.lua.execute("LEVEL = 50")
        self.assertEqual(self.plan().pot.id, 9999)
        ok, msg = self.call(self.B, "SetCustom", "pot", None)
        self.assertTrue(ok)
        self.assertEqual(self.plan().pot.id, 9206)                                   # back to the table: Giants

    def test_an_item_with_no_use_is_refused(self):
        ok, msg = self.call(self.B, "SetCustom", "food", 1234)                       # known to the game, no spell
        self.assertFalse(ok)
        self.assertIn("item1234", msg)
        self.assertIsNone(self.call(self.B, "CustomItem", "food"))

    def test_an_item_of_the_table_keeps_what_the_table_knows(self):
        self.lua.execute("CLASS = 'HUNTER'; LEVEL = 30; SPELLS[10546] = {'Mira', 1}")
        self.call(self.B, "SetCustom", "weapon", 10546)
        item = self.plan().weapon
        self.assertTrue(item.scope)
        self.assertEqual(item.dmg, 5)

    def test_a_food_of_the_players_is_on_by_its_own_aura(self):
        self.lua.execute("SPELLS[7777] = {'Pão Doce', 6666}")
        self.call(self.B, "SetCustom", "food", 7777)
        self.assertFalse(self.active("food"))
        self.lua.execute("AURAS = {{name = 'pão doce', spellId = 6666, icon = 1}}")
        self.assertTrue(self.active("food"))

    def test_the_tooltip_says_it_is_the_players_and_what_the_table_suggests(self):
        self.lua.execute("""
            SPELLS[9999] = {'Frasco', 8888}
            LINES = {}
            GameTooltip.AddLine = function(_, t) LINES[#LINES + 1] = t end
        """)
        self.call(self.B, "SetCustom", "pot", 9999)
        self.call(self.B, "Refresh")
        self.lua.execute("local b = KorumProvisionsBuffpot; b._scripts.OnEnter(b)")
        lines = [self.lua.eval(f"LINES[{i}]") for i in range(1, self.lua.eval("#LINES") + 1)]
        self.assertIn("Sua escolha (janela de opções).", lines)
        self.assertIn("A tabela sugere: item2454", lines)

    def test_a_list_uses_the_first_in_the_bags_and_counts_them_together(self):
        self.lua.execute("SPELLS[9001] = {'A', 1}; SPELLS[9002] = {'B', 2}; SPELLS[9003] = {'C', 3}; SPELLS[9004] = {'D', 4}")
        self.call(self.B, "SetCustom", "food", 9001)
        ok, msg = self.call(self.B, "SetCustom", "food", 9002)
        self.assertTrue(ok)
        self.assertIn("opção 2", msg)
        self.call(self.B, "SetCustom", "food", 9003)
        ok, msg = self.call(self.B, "SetCustom", "food", 9004)                      # a fourth: full
        self.assertFalse(ok)
        ok, msg = self.call(self.B, "SetCustom", "food", 9002)                      # already there
        self.assertFalse(ok)
        self.assertEqual(self.plan().food.id, 9001)                                  # none in the bags: the first
        self.lua.execute("BAGS[9002] = 3; BAGS[9003] = 4")
        self.assertEqual(self.plan().food.id, 9002)                                  # the first the bags hold
        status = self.call(self.B, "Status")
        self.assertEqual(status.food.count, 7)                                       # they count together
        # a right click takes one out; dropping on a square replaces it
        self.call(self.B, "SetCustom", "food", None, 2)
        self.assertEqual(self.plan().food.id, 9003)
        self.call(self.B, "SetCustom", "food", 9004, 1)
        self.assertEqual(self.lua.eval("QM.db.char.custom.food[1].id"), 9004)

    def test_an_old_single_choice_becomes_a_list(self):
        self.lua.execute("QM.db.char = {custom = {pot = {id = 2457, name = 'x'}}}")
        self.assertEqual(self.plan().pot.id, 2457)
        self.assertEqual(self.lua.eval("QM.db.char.custom.pot[1].id"), 2457)

    def test_a_slot_can_be_hidden_from_the_strip(self):
        self.call(self.B, "SetSlotShown", "weapon", False)
        self.assertIsNone(self.plan().weapon)
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval("KorumProvisionsBuffweapon:IsShown()"))
        self.call(self.B, "SetSlotShown", "weapon", True)
        self.assertEqual(self.plan().weapon.id, 2871)

    def test_the_healing_potion_is_a_count_to_carry_shown_on_demand(self):
        self.assertIsNone(self.plan().potion)                                        # hidden at first
        self.call(self.B, "SetSlotShown", "potion", True)
        self.assertEqual(self.plan().potion.id, 929)                                 # level 20: Healing Potion
        self.lua.execute("LEVEL = 50")
        self.assertEqual(self.plan().potion.id, 13446)                               # Major
        self.lua.execute("QM.db.profile.buffs = {potions = 8}; BAGS[13446] = 3")
        s = self.call(self.B, "Status").potion
        self.assertEqual((s.need, s.count, s.active), (8, 3, None))
        self.assertTrue(s.stockOnly)
        self.lua.execute("PRINTS = {}")
        self.call(self.B, "Warn", True)
        self.assertFalse(any("Poção" in (t or "") for t in self.said()))            # never an "effect off"

    def test_the_pets_food_for_a_hunter_whose_game_tells_the_happiness(self):
        self.lua.execute("CLASS = 'HUNTER'; LEVEL = 30")
        self.assertIsNone(self.plan().petfood)                                       # no happiness in the game
        self.lua.execute("HAPPY = 1; GetPetHappiness = function() return HAPPY end; UnitExists = function() return true end")
        p = self.plan()
        self.assertTrue(p.petfood.none)                                              # not chosen yet
        self.assertFalse(self.active("petfood"))
        self.lua.execute("HAPPY = 3")
        self.assertTrue(self.active("petfood"))
        self.lua.execute("SPELLS[4540] = {'Pão', 1}; C_Spell = {GetSpellName = function() return 'Alimentar Ajudante' end}")
        self.call(self.B, "SetCustom", "petfood", 4540)
        self.assertEqual(self.plan().petfood.id, 4540)
        self.lua.execute("BAGS[4540] = 5")
        self.call(self.B, "Refresh")
        self.assertEqual(self.lua.eval("KorumProvisionsBuffpetfood")._attr["macrotext"], "/cast Alimentar Ajudante\n/use item:4540")

    def test_two_free_slots_take_any_item_with_an_effect(self):
        self.assertIsNone(self.plan().extra1)                                        # empty: not on the strip
        self.lua.execute("SPELLS[3012] = {'Agilidade', 8115}; ICONS[3012] = 131")
        self.call(self.B, "SetCustom", "extra1", 3012)
        self.assertEqual(self.plan().extra1.id, 3012)
        self.assertFalse(self.active("extra1"))
        self.lua.execute("AURAS = {{name = 'agilidade', spellId = 8115, icon = 131, expirationTime = NOW + 1500, duration = 1800}}")
        self.assertTrue(self.active("extra1"))
        self.lua.execute("BAGS[3012] = 2")
        self.call(self.B, "Refresh")
        b = self.lua.eval("KorumProvisionsBuffextra1")
        self.assertTrue(b.IsShown(b))
        self.assertEqual(b._attr["macrotext"], "/use item:3012")
        self.assertEqual(b.time._text, "25m")
        # it lasts 30 min (what the game showed): 2 h ask for 4, and 2 spare for the deaths
        self.assertEqual(self.lua.eval("QM.Buffs.status.extra1.need"), 6)
        self.assertIsNone(self.plan().extra2)

    def test_a_dropped_item_counts_with_its_own_duration_not_the_slots(self):
        # an elixir of the player's whose description says 2 hours, in the Elixir slot (the table's last 1 hour)
        self.lua.execute("""
            SPELLS[9100] = {'Elixir Grande', 9101}
            C_Spell = {GetSpellDescription = function(id) return id == 9101 and 'Aumenta a agilidade em 25 por 2 horas.' or '' end}
        """)
        self.call(self.B, "SetCustom", "pot", 9100)
        self.assertEqual(self.call(self.B, "Duration", "pot", self.plan().pot), 120)
        self.assertEqual(self.call(self.B, "Recommended", "pot", self.plan().pot), 3)    # 2 h: 1, and 2 spare
        # once on, what the game shows wins, and is kept
        self.lua.execute("AURAS = {{name = 'elixir grande', spellId = 9101, icon = 1, expirationTime = NOW + 60, duration = 5400}}")
        self.call(self.B, "Status")
        self.assertEqual(self.lua.eval("QM.db.char.durations[9100]"), 90)
        self.assertEqual(self.call(self.B, "Duration", "pot", self.plan().pot), 90)
        # a table's elixir on does not stand for the player's own choice
        self.lua.execute("AURAS = {{name = 'força menor', spellId = 9000, icon = 111}}")
        self.assertFalse(self.active("pot"))

    def test_the_time_a_description_tells(self):
        f = self.lua.eval("QM.Buffs.ParseMinutes")
        self.assertEqual(f("Increases Agility by 25 for 1 hour."), 60)
        self.assertEqual(f("Restores 552 health over 21 sec. Well fed: +10 Stamina for 15 min."), 15)
        self.assertEqual(f("Aumenta o dano em 6 por 30 minutos."), 30)
        self.assertEqual(f("Erhöht Beweglichkeit um 5. Hält 1 Std. an."), 60)
        self.assertIsNone(f("Restores 552 health."))

    def test_only_what_is_missing_on_the_strip(self):
        self.lua.execute("QM.db.profile.buffs = {onlyMissing = true}; WEAPON = true; BAGS[2871] = 4")
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval("KorumProvisionsBuffweapon:IsShown()"))     # on, and enough in the bags
        self.assertTrue(self.lua.eval("KorumProvisionsBuffpot:IsShown()"))           # off

    def test_a_hidden_strip_waits_for_the_end_of_the_fight(self):
        self.lua.execute("QM.db.profile.buffs = {onlyMissing = true}; WEAPON = true; BAGS[2871] = 4; BAGS[2454] = 9; BAGS[5480] = 12")
        self.lua.execute("AURAS = {{name = 'x', spellId = 9000, icon = 1}, {name = 'Well Fed', spellId = 2, icon = 2}}")
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval("KorumProvisionsStrip:IsShown()"))          # all on: nothing to show
        self.lua.execute("COMBAT = true; AURAS = {}")
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval("KorumProvisionsStrip:IsShown()"))          # an effect ends in a fight: wait
        self.lua.execute("COMBAT = false")
        self.call(self.B, "Refresh")
        self.assertTrue(self.lua.eval("KorumProvisionsStrip:IsShown()"))

    def test_in_combat_the_icons_are_drawn_again_but_not_shown_hidden_or_moved(self):
        self.lua.execute("BAGS[2454] = 9; BAGS[5480] = 12")
        self.lua.execute("AURAS = {{name = 'x', spellId = 9000, icon = 1, expirationTime = NOW + 30}, {name = 'Well Fed', spellId = 2, icon = 2}}")
        self.call(self.B, "Refresh")
        pot = "KorumProvisionsBuffpot"
        self.assertFalse(self.lua.eval(pot + ".icon._desat or false"))
        self.lua.execute(pot + ".icon.SetDesaturated = function(self, v) self._desat = v end")
        shown = self.lua.eval("KorumProvisionsBuffweapon:IsShown()")
        # a fight: the game hides the auras (the list comes back empty): what was on stays on, with its time
        self.lua.execute("COMBAT = true; BAGS[2454] = 8; AURAS = {}")
        self.call(self.B, "Refresh")
        self.assertTrue(self.lua.eval(pot + ".count:GetText()").startswith("8/"))
        self.assertFalse(self.lua.eval(pot + ".icon._desat"))                        # still green
        self.assertEqual(self.lua.eval(pot + ".time._text"), "30s")
        # until the moment it was seen to end
        self.lua.execute("NOW = NOW + 31")
        self.call(self.B, "Refresh")
        self.assertTrue(self.lua.eval(pot + ".icon._desat"))                         # off: red
        self.assertEqual(self.lua.eval("KorumProvisionsBuffweapon:IsShown()"), shown)  # nothing shown or hidden
        # an aura the game hides in a fight is not an effect that ended
        self.lua.execute("AURAS = {{name = 'x', spellId = 9000, icon = 1}}; COMBAT = false")
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval(pot + ".icon._desat"))                        # the fight's end reads them again
        self.call(self.B, "Refresh")
        self.lua.execute("COMBAT = true; issecretvalue = function(v) return v == 'S' end")
        self.lua.execute("AURAS = {{name = 'S', spellId = 'S', icon = 'S'}}")
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval(pot + ".icon._desat"))

    def test_the_start_of_a_fight_before_the_lock_keeps_what_was_on(self):
        self.lua.execute("BAGS[2454] = 9; AURAS = {{name = 'x', spellId = 9000, icon = 1}, {name = 'Well Fed', spellId = 2, icon = 2}}")
        self.call(self.B, "Refresh")
        # the fight has begun (the player is in combat) but the strip is not locked yet; the auras are already hidden
        self.lua.execute("UnitAffectingCombat = function() return true end; AURAS = {}; PRINTS = {}")
        self.call(self.B, "Refresh")
        self.assertTrue(self.lua.eval("QM.Buffs.status.pot.active"))
        self.assertTrue(self.lua.eval("QM.Buffs.status.food.active"))
        self.call(self.B, "Warn", True)
        self.assertEqual(self.said(), [])                                            # no warning in a fight

    def test_an_elixir_in_the_potion_slot_shows_its_effect_and_time(self):
        self.call(self.B, "SetSlotShown", "potion", True)
        # a healing potion of the player's: only a count, as before
        self.lua.execute("SPELLS[929] = {'Cura', 441}")
        self.call(self.B, "SetCustom", "potion", 929)
        self.lua.execute("BAGS[929] = 3")
        self.assertTrue(self.call(self.B, "Status").potion.stockOnly)
        # an elixir that lasts: watched, with its time
        self.lua.execute("""
            SPELLS[3382] = {'Sangue de Troll', 3219}
            C_Spell = {GetSpellDescription = function(id) return id == 3219 and 'Regenera 2 de vida a cada 5 s por 1 hora.' or '' end}
            BAGS[3382] = 4
        """)
        self.call(self.B, "SetCustom", "potion", 3382, 1)
        s = self.call(self.B, "Status").potion
        self.assertIsNone(s.stockOnly)
        self.assertFalse(s.active)
        self.lua.execute("AURAS = {{name = 'sangue de troll', spellId = 3219, icon = 1, expirationTime = NOW + 600, duration = 3600}}")
        self.call(self.B, "Refresh")
        self.assertTrue(self.lua.eval("QM.Buffs.status.potion.active"))
        self.assertEqual(self.lua.eval("KorumProvisionsBuffpotion.time._text"), "10m")

    def test_a_potion_none_asked_for_is_not_red(self):
        self.lua.execute("QM.db.profile.buffs = {potions = 0}")
        self.call(self.B, "SetSlotShown", "potion", True)
        self.lua.execute("KorumProvisionsBuffpotion.icon.SetDesaturated = function(self, v) self._desat = v end")
        self.call(self.B, "Refresh")
        self.assertEqual(self.lua.eval("KorumProvisionsBuffpotion.icon._desat"), False)
        self.lua.execute("QM.db.profile.buffs.potions = 5")
        self.call(self.B, "Refresh")
        self.assertEqual(self.lua.eval("KorumProvisionsBuffpotion.icon._desat"), True)   # 0 of 5: red

    def test_what_is_missing_goes_on_the_radars_list_keeping_its_prices(self):
        self.lua.execute("BAGS[2454] = 1; WEAPON = true; BAGS[2871] = 4; BAGS[5480] = 10")
        missing = self.call(self.B, "Missing")
        got = {(missing[i].id, missing[i].qty) for i in range(1, len(missing) + 1)}
        self.assertEqual(got, {(2454, 3)})                                           # 4 elixirs asked for, 1 carried
        self.lua.execute("""
            GoldRadar = {Market = {Seen = function(_, id) return {price = 1000} end},
                Buy = {DATA = {lists = {['Buffs do leveling'] = {{id = 2454, max = 777}}}},
                       Data = function(self) return self.DATA end,
                       CreateList = function(self, name, entries) CREATED_LIST = {name = name, entries = entries} end}}
        """)
        self.assertEqual(self.call(self.B, "FillRadarList"), 1)
        self.assertEqual(self.lua.eval("CREATED_LIST.name"), "Buffs do leveling")
        self.assertEqual(self.lua.eval("CREATED_LIST.entries[1].maxPrice"), 777)    # the price set before is kept
        self.assertEqual(self.lua.eval("CREATED_LIST.entries[1].quantity"), 3)
        self.lua.execute("GoldRadar.Buy.DATA.lists['Buffs do leveling'] = {}")
        self.call(self.B, "FillRadarList")
        self.assertEqual(self.lua.eval("CREATED_LIST.entries[1].maxPrice"), 1100)   # new: what the Radar saw, plus a tenth
        self.lua.execute("BAGS[2454] = 9")
        self.assertEqual(self.call(self.B, "FillRadarList"), 0)                      # nothing missing: the list is emptied

    # ------------------------------------------------------------------ the warning
    def test_the_warning_names_what_is_off_and_what_is_in_the_bags(self):
        self.lua.execute("BAGS[2454] = 3")
        self.call(self.B, "Warn", True)
        said = " ".join(self.said())
        self.assertIn("o elixir", said)
        self.assertIn("você tem 3", said)
        self.assertIn("a comida", said)
        self.assertIn("não tem na bolsa", said)
        self.assertEqual(self.lua.eval("#TOASTS"), 3)                                  # on the screen too

    def test_no_warning_in_combat_when_dead_or_off(self):
        self.lua.execute("COMBAT = true")
        self.call(self.B, "Warn", True)
        self.lua.execute("COMBAT = false; DEAD = true")
        self.call(self.B, "Warn", True)
        self.lua.execute("DEAD = false; QM.db.profile.buffs = {warn = false}")
        self.call(self.B, "Warn", True)
        self.assertEqual(self.said(), [])

    def test_the_same_effect_is_told_again_only_after_a_while_or_when_it_drops(self):
        self.lua.execute("WEAPON = true; AURAS = {{name = 'Well Fed', spellId = 1, icon = 1}, {name = 'x', spellId = 9000, icon = 1}}")
        self.call(self.B, "Warn", True)
        self.assertEqual(self.said(), [])                                              # everything is on
        self.lua.execute("WEAPON = false")                                              # the weapon buff ends
        self.call(self.B, "Warn", False)
        self.assertEqual(len(self.said()), 1)
        self.call(self.B, "Warn", False)
        self.assertEqual(len(self.said()), 1)                                           # not again at once
        self.lua.execute("NOW = NOW + 301")
        self.call(self.B, "Warn", False)
        self.assertEqual(len(self.said()), 2)                                           # and again after five minutes
        self.lua.execute("WEAPON = true")
        self.call(self.B, "Warn", False)
        self.lua.execute("WEAPON = false")
        self.call(self.B, "Warn", False)
        self.assertEqual(len(self.said()), 3)                                           # an effect that came back and dropped: at once

    # ------------------------------------------------------------------ the strip
    def test_the_strip_shows_the_slots_and_what_a_click_does(self):
        self.lua.execute("BAGS[5480] = 12")
        self.call(self.B, "Refresh")
        f = self.lua.eval("KorumProvisionsStrip")
        self.assertTrue(f._shown)
        food = self.lua.eval("KorumProvisionsBufffood")
        self.assertEqual(food._attr["type"], "macro")
        self.assertEqual(food._attr["macrotext"], "/use item:5480")
        pot = self.lua.eval("KorumProvisionsBuffpot")
        self.assertIsNone(pot._attr["type"])                                        # nothing to use: the click goes to the purchase
        weapon = self.lua.eval("KorumProvisionsBuffweapon")
        self.lua.execute("BAGS[2871] = 1")
        self.call(self.B, "Refresh")
        self.assertEqual(weapon._attr["macrotext"], "/use item:2871\n/use 16")         # on the main hand

    def test_the_icon_says_have_over_recommended(self):
        self.lua.execute("BAGS[5480] = 5")
        self.call(self.B, "Refresh")
        self.assertEqual(self.lua.eval("KorumProvisionsBufffood").count._text, "5/10")       # 8 for 2 h, and 2 spare for a death
        self.lua.execute("QM.db.profile.buffs.hours = 1")
        self.call(self.B, "Refresh")
        self.assertEqual(self.lua.eval("KorumProvisionsBufffood").count._text, "5/6")
        self.assertEqual(self.lua.eval("KorumProvisionsBuffpot").count._text, "0/3")
        self.assertEqual(self.lua.eval("KorumProvisionsBuffweapon").count._text, "0/2")    # the weapon buff stays through death
        self.lua.execute("QM.db.profile.buffs.reserve = 0")
        self.call(self.B, "Refresh")
        self.assertEqual(self.lua.eval("KorumProvisionsBuffpot").count._text, "0/1")

    def test_the_end_of_the_leveling_picks_what_the_level_allows(self):
        self.lua.execute("LEVEL = 45; CLASS = 'ROGUE'")
        p = self.plan()
        self.assertEqual(p.pot.name, "Elixir of Greater Agility")           # the Mongoose asks for 46
        self.assertEqual(p.food.name, "Grilled Squid")
        self.lua.execute("LEVEL = 47")
        self.assertEqual(self.plan().pot.name, "Elixir of the Mongoose")
        self.lua.execute("LEVEL = 56; CLASS = 'MAGE'")
        p = self.plan()
        self.assertEqual((p.pot.name, p.weapon.name, p.food.name), ("Greater Arcane Elixir", "Brilliant Wizard Oil", "Runn Tum Tuber Surprise"))

    def test_a_hunter_gets_three_icons(self):
        self.lua.execute("CLASS = 'HUNTER'; LEVEL = 30")
        self.call(self.B, "Refresh")
        self.assertTrue(self.lua.eval("KorumProvisionsBuffpot")._shown)
        self.assertTrue(self.lua.eval("KorumProvisionsBuffweapon")._shown)

    def test_the_strip_is_hidden_outside_the_sheet_or_when_turned_off(self):
        self.call(self.B, "Refresh")
        self.assertTrue(self.lua.eval("KorumProvisionsStrip")._shown)
        self.lua.execute("LEVEL = 61")
        self.call(self.B, "Refresh")
        self.assertFalse(self.lua.eval("KorumProvisionsStrip")._shown)
        self.lua.execute("LEVEL = 20")
        self.call(self.B, "SetEnabled", False)
        self.assertFalse(self.lua.eval("KorumProvisionsStrip")._shown)

    # ------------------------------------------------------------------ buying
    def test_the_purchase_goes_to_the_auction_house_and_the_list_of_the_radar(self):
        self.assertTrue(self.call(self.B, "Buy", "pot"))
        self.assertEqual(self.lua.eval("AH_CALLS"), 1)
        self.assertEqual(self.lua.eval("#WAYPOINTS"), 0)
        added = self.lua.eval("ADDED[1]")
        self.assertEqual((added.id, added.qty, added.list), (2454, 4, "Buffs do leveling"))      # 2 h, an elixir an hour, 2 spare
        self.assertIn("Casa de Leilões", " ".join(self.said()))

    def test_the_food_is_bought_by_the_stack(self):
        self.lua.execute("BAGS[5480] = 3")
        self.call(self.B, "Buy", "food")
        self.assertEqual(self.lua.eval("ADDED[1].qty"), 7)                     # 8 for 2 h (15 min each) and 2 spare, 3 in the bags

    def test_what_a_vendor_sells_sends_the_arrow_to_the_vendor(self):
        self.lua.execute("VENDOR = true")
        self.call(self.B, "Buy", "weapon")
        way = self.lua.eval("WAYPOINTS[1]")
        self.assertEqual((way.x, way.y, way.map), (40, 50, 1))
        self.assertIsNone(self.lua.eval("AH_CALLS"))
        self.assertIn("Ferreiro Brann", " ".join(self.said()))

    def test_alone_it_says_what_to_buy_and_where_it_may_be(self):
        self.lua.execute("GoldRadar = nil; QM.DB = nil; QM.Townsfolk = nil; QM.db.profile.lang = 'en'")
        self.assertTrue(self.call(self.B, "Buy", "pot"))
        said = " ".join(self.said())
        self.assertIn("buy 4", said)
        self.assertIn("Auction House", said)
        self.assertEqual(self.lua.eval("#WAYPOINTS"), 0)

    def test_without_the_radar_the_arrow_still_goes_to_the_auctioneer(self):
        self.lua.execute("GoldRadar = nil")
        self.call(self.B, "Buy", "pot")
        self.assertEqual(self.lua.eval("AH_CALLS"), 1)
        self.assertNotIn("Radar", " ".join(self.said()))


if __name__ == "__main__":
    unittest.main()
