"""Korum Provisions loads alone and with the guide: its own saved data, what it takes over from the guide, what it borrows."""
import pathlib
import sys
import unittest

from lupa import lua51

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from client_mock import FRAMES

ROOT = pathlib.Path(__file__).resolve().parent.parent
FILES = ["Core.lua", "Locales.lua", "Kit.lua", "Buffs.lua", "Restock.lua", "Options.lua"]


class ProvisionsCore(unittest.TestCase):
    def load(self, guide):
        lua = self.lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        lua.execute(FRAMES)
        lua.execute("""
            C_Timer = {After = function() end}
            SlashCmdList = {}
            Mixin = function(t, m) for k, v in pairs(m or {}) do t[k] = v end return t end
            BackdropTemplateMixin = {}
            UnitClass = function() return "Guerreiro", "WARRIOR" end
            UnitLevel = function() return 20 end
            NS = {}
            GetLocale = function() return 'ptBR' end
        """)
        if guide:
            lua.execute("""
                ForeverSpeedGuide = {db = {profile = {buffs = {warn = false, druid = 'caster'}},
                                           char = {bags = {restock = {drink = 40, items = {[4540] = 10}}}}},
                                     DB = {tag = 'guide db'}}
                function ForeverSpeedGuide:SetWaypoint(a, b, x) WAY = {self = self, x = x}; return true end
            """)
        for name in FILES:
            src = (ROOT / name).read_text(encoding="utf-8")
            lua.eval("function(src, name) assert(loadstring(src, name))('KorumProvisions', NS) end")(src, name)
        lua.execute("""
            for _, f in ipairs(FRAMES_MADE or {}) do end
            local f = NS.frame
            f._scripts.OnEvent(f, 'ADDON_LOADED', 'KorumProvisions')
            f._scripts.OnEvent(f, 'PLAYER_LOGIN')
        """)

    def test_it_loads_alone(self):
        self.load(False)
        self.assertIsNotNone(self.lua.eval("KorumProvisions.Buffs"))
        self.assertIsNone(self.lua.eval("KorumProvisions.DB"))                       # nothing to borrow
        self.assertIsNotNone(self.lua.eval("SlashCmdList.KORUMPROVISIONS"))
        self.assertIsNotNone(self.lua.eval("KorumProvisions.Options.panel"))          # the settings window was built
        self.assertIsNotNone(self.lua.eval("KorumProvisions.Options.stub"))           # and its page in Options > AddOns

    def test_the_settings_are_a_window_of_their_own(self):
        self.load(False)
        self.lua.execute("UISpecialFrames = UISpecialFrames or {}")
        w = "KorumProvisions.Options.panel"
        self.assertFalse(self.lua.eval(w + ":IsShown()"))
        self.lua.execute("SlashCmdList.KORUMPROVISIONS('opcoes')")
        self.assertTrue(self.lua.eval(w + ":IsShown()"))
        self.lua.execute("KorumProvisions.Options:Toggle()")
        self.assertFalse(self.lua.eval(w + ":IsShown()"))

    def test_an_item_dropped_on_a_square_of_the_settings_takes_the_slot(self):
        self.load(False)
        self.lua.execute("""
            C_Item = {GetItemNameByID = function(id) return 'Meu Elixir' end, GetItemSpell = function() return 'x', 1 end,
                      GetItemIconByID = function() return 99 end, GetItemCount = function() return 0 end}
            CURSOR = {'item', 9999}
            GetCursorInfo = function() return CURSOR[1], CURSOR[2] end
            ClearCursor = function() CURSOR = {} end
        """)
        row = "KorumProvisions.Options.items.pot"
        self.lua.execute("KorumProvisions.Buffs:SetCustom('pot', nil)")
        # the square takes the item on the cursor
        self.lua.execute(f"{row}.Take()")
        self.assertEqual(self.lua.eval("KorumProvisionsCharDB.custom.pot[1].id"), 9999)
        self.assertEqual(self.lua.eval("CURSOR[1]"), None)
        self.lua.execute(f"{row}:Sync()")
        self.assertEqual(self.lua.eval(f"{row}.what._text"), "Meu Elixir (seu, 60 min)")

    def test_card_titles_keep_their_accents_in_upper_case(self):
        self.load(False)
        self.assertEqual(self.lua.eval("KorumProvisions.Kit.Upper('No leilão: ação')"), "NO LEILÃO: AÇÃO")

    def test_the_language_follows_the_game_or_the_choice(self):
        self.load(False)
        self.assertEqual(self.lua.eval("NS.T('r_button')"), "Reabastecer")           # ptBR client
        self.lua.execute("KorumProvisionsDB.lang = 'en'")
        self.assertEqual(self.lua.eval("NS.T('r_button')"), "Restock")
        self.lua.execute("KorumProvisionsDB.lang = nil; GetLocale = function() return 'deDE' end")
        self.assertEqual(self.lua.eval("NS.T('r_button')"), "Restock")

    def test_with_the_guide_it_takes_over_the_settings_once_and_borrows_the_arrow(self):
        self.load(True)
        self.assertEqual(self.lua.eval("KorumProvisionsDB.buffs.druid"), "caster")
        self.assertEqual(self.lua.eval("KorumProvisionsCharDB.restock.drink"), 40)
        self.assertEqual(self.lua.eval("KorumProvisionsCharDB.restock.items[4540]"), 10)
        self.assertEqual(self.lua.eval("KorumProvisions.DB.tag"), "guide db")
        self.lua.execute("KorumProvisions:SetWaypoint(0, 0, 33)")
        self.assertEqual(self.lua.eval("WAY.x"), 33)
        self.assertTrue(self.lua.eval("WAY.self == ForeverSpeedGuide"))
        # later changes in the guide do not come over again
        self.lua.execute("KorumProvisionsDB.buffs.druid = 'feral'; NS:Migrate()")
        self.assertEqual(self.lua.eval("KorumProvisionsDB.buffs.druid"), "feral")


if __name__ == "__main__":
    unittest.main()
