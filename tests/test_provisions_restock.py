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
                Plan = function() return {} end,
                Status = function() return STATUS end}
            STATUS = {food = {item = {id = 9001}, list = {{id = 9001}, {id = 9002}, {id = 9003}}, need = 10, count = 2}}
        """)

    def test_a_list_of_the_players_buys_the_first_this_merchant_sells_up_to_the_amount(self):
        self.merchant()
        self.call(self.B, "Restock")
        self.assertEqual(self.lua.eval("#BOUGHT"), 1)
        self.assertEqual(self.lua.eval("BOUGHT[1][1]"), 9002)                       # 9001 is not sold here
        self.assertEqual(self.lua.eval("BOUGHT[1][2]"), 8)                          # 10 minus the 2 in the bags

    def test_restock_by_itself_when_the_merchant_opens(self):
        self.merchant()
        self.lua.execute("C_Timer = {After = function(_, f) f() end}; KP.db.profile.buffs = {autoRestock = true}")
        self.lua.execute("KP.Kit = {Button = function() local b = NewFrame(); b.SetAccent = function() end; return b end}")
        self.lua.execute("KP:InitializeRestock(); KP.Restock.events._scripts.OnEvent()")
        self.assertEqual(self.lua.eval("#BOUGHT"), 1)
        self.lua.execute("BOUGHT = {}; PRINTS = {}; STATUS.food.count = 12")
        self.lua.execute("KP.Restock.events._scripts.OnEvent()")
        self.assertEqual(self.lua.eval("#BOUGHT"), 0)
        self.assertEqual(self.lua.eval("#PRINTS"), 0)                               # quiet when there is nothing to buy

    def test_a_scope_is_bought_once_and_an_item_with_its_own_amount_is_left_to_it(self):
        self.merchant()
        self.lua.execute("""
            STATUS = {weapon = {item = {id = 9002, scope = true}, need = 1, count = 0}}
        """)
        self.call(self.B, "Restock")
        self.assertEqual(self.lua.eval("BOUGHT[1][2]"), 1)                          # one scope, not a session's worth
        self.lua.execute("""
            BOUGHT = {}
            STATUS = {food = {item = {id = 9002}, list = {{id = 9002}, {id = 9003}}, need = 10, count = 0}}
            KP.db.char.restock = {items = {[9002] = 3}}
        """)
        self.call(self.B, "Restock")
        bought = [(self.lua.eval(f"BOUGHT[{i}][1]"), self.lua.eval(f"BOUGHT[{i}][2]")) for i in range(1, self.lua.eval("#BOUGHT") + 1)]
        self.assertEqual(bought, [(9002, 3)])                                        # its own amount, and nothing more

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
