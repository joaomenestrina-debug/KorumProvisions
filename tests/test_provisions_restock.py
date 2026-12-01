"""Korum Provisions, the restock at the merchant (Restock.lua; moved from the guide's Modules/Bags.lua)."""
import pathlib
import sys
import unittest

from lupa import lua51

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from client_mock import FRAMES

ROOT = pathlib.Path(__file__).resolve().parent.parent


class RestockTest(unittest.TestCase):
    def setUp(self):
        lua = self.lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        lua.execute(FRAMES)
        lua.execute("""
            KP = {db = {profile = {}, char = {}}}
            function KP:Say(text) print(text) end
            C_Item = {GetItemNameByID = function(id) return "item" .. id end}
        """)
        lua.execute("GetLocale = function() return 'ptBR' end")
        lua.eval("function(src, ns) assert(loadstring(src, 'Locales.lua'))('KorumProvisions', ns) end")(
            (ROOT / "Locales.lua").read_text(encoding="utf-8"), lua.eval("KP"))
        lua.eval("function(src) assert(loadstring(src, 'Restock.lua'))('KorumProvisions', KP) end")(
            (ROOT / "Restock.lua").read_text(encoding="utf-8"))
        self.B = lua.eval("KP.Restock")
        self.call = lua.eval("function(o, m, ...) return o[m](o, ...) end")

    # ------------------------------------------------------------------ restock
    def test_the_best_good_is_the_highest_usable_level_then_the_dearest(self):
        self.lua.execute("""
            CANDS = {{id = 1, minLevel = 5, price = 25}, {id = 2, minLevel = 15, price = 100}, {id = 3, minLevel = 25, price = 400},
                     {id = 4, minLevel = 15, price = 120}, {id = 5, minLevel = 1, price = 999, usable = false}}
        """)
        best = self.lua.eval("function(level) local b = KP.Restock.PickBest(CANDS, level); return b and b.id end")
        self.assertEqual(best(20), 4)
        self.assertEqual(best(3), None)
        self.assertEqual(best(30), 3)

    def calls(self, *args):
        t = self.lua.eval("KP.Restock.PlanPurchase")(*args)
        return [t[i] for i in range(1, len(t) + 1)]

    def test_purchases_come_in_whole_stacks_within_money_and_stock(self):
        self.assertEqual(self.calls(20, 1, 20, 25, 10000, -1), [20])
        self.assertEqual(self.calls(45, 1, 20, 25, 10000, -1), [20, 20, 5])
        self.assertEqual(self.calls(45, 1, 20, 100, 1000, -1), [10])            # money for ten
        self.assertEqual(self.calls(450, 200, 1, 10, 10000, -1), [1, 1, 1])      # arrows: stacks of 200
        self.assertEqual(self.calls(20, 1, 20, 1, 10000, 3), [3])               # three left in stock
        self.assertEqual(self.calls(0, 1, 20, 1, 10000, -1), [])

    def test_the_ammunition_fits_the_weapon(self):
        ammo = self.lua.eval("KP.Restock.AmmoFor")
        self.assertEqual((ammo(2), ammo(18), ammo(3)), (2, 2, 3))
        self.assertIsNone(ammo(16))

    def merchant(self):
        self.lua.execute("""
            MerchantFrame = NewFrame(); MerchantFrame.IsShown = function() return true end
            GOODS = {9002, 9003}
            GetMerchantNumItems = function() return #GOODS end
            GetMerchantItemLink = function(i) return "|Hitem:" .. GOODS[i] .. "::|h[x]|h" end
            GetMerchantItemInfo = function(i) return "x", 1, 10, 1, -1, true, false end
            GetMerchantItemMaxStack = function() return 20 end
            GetMoney = function() return 100000 end
            BAGS = {[9001] = 2}
            C_Item.GetItemCount = function(id) return BAGS[id] or 0 end
            BOUGHT = {}
            BuyMerchantItem = function(i, n) BOUGHT[#BOUGHT + 1] = {GOODS[i], n} end
            UnitLevel = function() return 20 end
            KP.Buffs = {SLOTS = {"pot", "weapon", "food"},
                Plan = function() return {food = {id = 9002}} end, Missing = function() return {} end}
        """)

    def test_the_leveling_buffs_are_not_looked_for_at_the_merchant(self):
        self.merchant()
        self.call(self.B, "Restock")
        self.assertEqual(self.lua.eval("#BOUGHT"), 0)                                # they are bought at the Auction House

    def test_restock_by_itself_when_the_merchant_opens(self):
        self.merchant()
        self.lua.execute("C_Timer = {After = function(_, f) f() end}; KP.db.profile.buffs = {autoRestock = true}")
        self.lua.execute("KP.db.char.restock = {items = {[9002] = 5}}")
        self.lua.execute("KP.Kit = {Button = function() local b = NewFrame(); b.SetAccent = function() end; return b end}")
        self.lua.execute("KP:InitializeRestock(); KP.Restock.events._scripts.OnEvent(nil, 'MERCHANT_SHOW')")
        self.assertEqual(self.lua.eval("BOUGHT[1][2]"), 5)
        self.lua.execute("BOUGHT = {}; PRINTS = {}; BAGS[9002] = 5")
        self.lua.execute("KP.Restock.events._scripts.OnEvent(nil, 'MERCHANT_SHOW')")
        self.assertEqual(self.lua.eval("#BOUGHT"), 0)
        self.assertEqual(self.lua.eval("#PRINTS"), 0)                               # quiet when there is nothing to buy

    def bought(self):
        return sum(self.lua.eval(f"BOUGHT[{i}][2]") for i in range(1, self.lua.eval("#BOUGHT") + 1))

    def test_the_players_own_item_of_a_kind_is_bought_without_guessing_the_kind(self):
        self.merchant()
        # no ranged weapon the game tells about, and an item whose kind is not known: the chosen one is bought all the same
        self.lua.execute("KP.db.char.restock = {ammo = 40, pick = {ammo = 9003}}; BAGS[9003] = 5")
        self.call(self.B, "Restock")
        self.assertEqual(self.lua.eval("BOUGHT[1][1]"), 9003)
        self.assertEqual(self.bought(), 35)                                          # 40 minus the 5 in the bags
        # a merchant that does not sell it: nothing of that kind is guessed for it
        self.lua.execute("BOUGHT = {}; KP.db.char.restock.pick.ammo = 7777")
        self.call(self.B, "Restock")
        self.assertEqual(self.lua.eval("#BOUGHT"), 0)

    def test_nothing_bought_because_the_bags_already_have_more_says_how_many(self):
        self.merchant()
        self.lua.execute("PRINTS = {}; KP.db.char.restock = {ammo = 1000, pick = {ammo = 9003}}; BAGS[9003] = 1240")
        self.call(self.B, "Restock")
        self.assertEqual(self.lua.eval("#BOUGHT"), 0)
        self.assertIn("Munição (caçador): você tem 1240 (pedido: 1000)", self.lua.eval("PRINTS[1]"))

    def test_the_item_is_taken_from_the_bags_or_from_the_merchants_window(self):
        self.merchant()
        self.lua.execute("GetCursorInfo = function() return CUR[1], CUR[2] end; CUR = {'item', 4540}")
        self.assertEqual(self.lua.eval("KP.Restock.CursorItem()"), 4540)
        self.lua.execute("CUR = {'merchant', 2}")
        self.assertEqual(self.lua.eval("KP.Restock.CursorItem()"), 9003)            # from its link
        self.assertIn("compra item9003", self.call(self.B, "SetPick", "drink", 9003))
        self.assertEqual(self.call(self.B, "Pick", "drink"), 9003)
        self.call(self.B, "SetPick", "drink", None)
        self.assertIsNone(self.call(self.B, "Pick", "drink"))

    def test_the_auction_house_button_says_what_is_missing(self):
        self.lua.execute("""
            PRINTS = {}
            MISSING = {{id = 1, name = 'Elixir', qty = 3}, {id = 2, name = 'Pedra', qty = 4}}
            KP.Buffs = {Missing = function() return MISSING end, FillRadarList = function() return RADAR end}
        """)
        self.call(self.B, "ShowMissing")
        said = [self.lua.eval(f"PRINTS[{i}]") for i in range(1, self.lua.eval("#PRINTS") + 1)]
        self.assertIn("  3 Elixir", said)                                           # alone: in the chat
        self.lua.execute("PRINTS = {}; RADAR = 2")
        self.call(self.B, "ShowMissing")
        self.assertIn("Korum Radar", self.lua.eval("PRINTS[1]"))
        self.lua.execute("PRINTS = {}; MISSING = {}")
        self.call(self.B, "ShowMissing")
        self.assertIn("Não falta nada", self.lua.eval("PRINTS[1]"))

    def test_the_restock_command_keeps_amounts_per_character(self):
        self.call(self.B, "HandleCommand", "bebida 20")
        self.call(self.B, "HandleCommand", "municao 1000")
        self.call(self.B, "HandleCommand", "|Hitem:4540::|h[Pão] 10")
        self.assertEqual(self.lua.eval("KP.db.char.restock.drink"), 20)
        self.assertEqual(self.lua.eval("KP.db.char.restock.ammo"), 1000)
        self.assertEqual(self.lua.eval("KP.db.char.restock.items[4540]"), 10)
        self.call(self.B, "HandleCommand", "4540 0")
        self.assertIsNone(self.lua.eval("KP.db.char.restock.items[4540]"))


if __name__ == "__main__":
    unittest.main()
