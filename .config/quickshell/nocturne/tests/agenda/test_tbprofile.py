import tempfile
import unittest
from pathlib import Path

import fixtures
import tbprofile


class ProfileTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_find_profile_uses_install_default(self):
        fixtures.make_profile(self.home)
        self.assertEqual(tbprofile.find_profile(self.home).name, "abc.default-release")

    def test_accounts_maps_misnamed_dirs(self):
        profile = fixtures.make_profile(self.home)
        found = tbprofile.accounts(profile)
        self.assertEqual(found["ionos"].directory.name, "imap.gmail.com")
        self.assertEqual(found["gmail"].directory.name, "imap.gmail-1.com")
        self.assertEqual(found["ionos"].sent.name, "Objets envoy&AOk-s")
        self.assertEqual(found["ionos"].emails, ["me@work.test"])
        self.assertEqual(found["ionos"].hostname, "imap.ionos.fr")

    def test_missing_gmail_absent(self):
        prefs = [p for p in fixtures.PREFS if not p[0].startswith("mail.server.server4.")]
        profile = fixtures.make_profile(self.home, prefs=prefs)
        found = tbprofile.accounts(profile)
        self.assertNotIn("gmail", found)
        self.assertIn("ionos", found)

    def test_read_prefs_types(self):
        profile = fixtures.make_profile(self.home)
        prefs = tbprofile.read_prefs(profile)
        self.assertEqual(prefs["mail.server.server4.authMethod"], 10)
        self.assertEqual(prefs["mail.server.server1.hostname"], "imap.ionos.fr")


if __name__ == "__main__":
    unittest.main()
