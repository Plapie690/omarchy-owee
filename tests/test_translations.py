import json
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[1]
CATALOGS = ROOT / "i18n"
PLACEHOLDER = re.compile(r"%[1-9][0-9]?")


class TranslationTests(unittest.TestCase):
    def test_catalogs_use_known_keys_and_keep_placeholders(self):
        english = json.loads((CATALOGS / "en.json").read_text(encoding="utf-8"))
        for path in CATALOGS.glob("*.json"):
            translations = json.loads(path.read_text(encoding="utf-8"))
            for key, value in translations.items():
                with self.subTest(locale=path.stem, key=key):
                    self.assertIn(key, english)
                    self.assertIsInstance(value, str)
                    self.assertTrue(value.strip())
                    self.assertEqual(sorted(PLACEHOLDER.findall(value)),
                                     sorted(PLACEHOLDER.findall(english[key])))

    def test_requested_languages_cover_the_main_interface(self):
        main_strings = ("Weather", "Maps", "Settings", "Partly cloudy",
                        "Daily forecast", "Refresh to load weather")
        for locale in ("ru", "es", "fr", "zh-CN", "zh-TW", "ja"):
            translations = json.loads((CATALOGS / f"{locale}.json").read_text(encoding="utf-8"))
            for key in main_strings:
                with self.subTest(locale=locale, key=key):
                    self.assertNotEqual(translations[key], key)
