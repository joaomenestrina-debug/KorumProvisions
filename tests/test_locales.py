"""Every text the code asks for exists in English and in Portuguese, and the two languages have the same keys."""
import pathlib
import re
import unittest

from lupa import lua51

ROOT = pathlib.Path(__file__).resolve().parent.parent


class Locales(unittest.TestCase):
    def setUp(self):
        self.lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute("NS = {}")
        self.lua.eval("function(src) assert(loadstring(src, 'Locales.lua'))('KorumProvisions', NS) end")(
            (ROOT / "Locales.lua").read_text(encoding="utf-8"))

    def keys(self, lang):
        t = self.lua.eval(f"NS.LOCALES.{lang}")
        return set(t.keys())

    def test_same_keys(self):
        self.assertEqual(self.keys("en") - self.keys("pt"), set())
        self.assertEqual(self.keys("pt") - self.keys("en"), set())

    def test_every_key_used_exists(self):
        en = self.keys("en")
        for f in ("Buffs.lua", "Restock.lua", "Options.lua", "Core.lua"):
            src = (ROOT / f).read_text(encoding="utf-8")
            for key in re.findall(r'T\("([a-z_A-Z]+)"', src):
                self.assertIn(key, en, f"{f}: {key}")
            # keys built from a slot: slot_<slot>, eff_<slot>, c_druid_<kind>
        for slot in ("pot", "weapon", "food"):
            self.assertIn("slot_" + slot, en)
            self.assertIn("eff_" + slot, en)

    def test_the_formats_take_the_same_values(self):
        en, pt = self.lua.eval("NS.LOCALES.en"), self.lua.eval("NS.LOCALES.pt")
        for k in self.keys("en"):
            self.assertEqual(re.findall(r"%[ds]", en[k]), re.findall(r"%[ds]", pt[k]), k)


if __name__ == "__main__":
    unittest.main()
