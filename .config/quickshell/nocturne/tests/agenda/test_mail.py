import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

import fixtures
import mail
import tbprofile
from mbox_scan import Message

T0 = datetime(2026, 12, 9, 9, 0, tzinfo=timezone.utc)


def msg(n, minutes, expunged=False):
    return Message(n * 100, "<m%d@test>" % n, "Person %d" % n, "Subject %d" % n, T0 + timedelta(minutes=minutes), [], expunged)


class MailTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.profile = fixtures.make_profile(Path(self.tmp.name))
        self.accounts = tbprofile.accounts(self.profile)

    def tearDown(self):
        self.tmp.cleanup()

    def test_unread_by_directory(self):
        counts, last_sync = mail.unread(self.profile / "folderCache.json", self.accounts)
        self.assertEqual(counts, {"ionos": 111, "gmail": 4336})
        self.assertEqual(last_sync, 1765280000)

    def test_broken_cache(self):
        (self.profile / "folderCache.json").write_text("{not json")
        self.assertEqual(mail.unread(self.profile / "folderCache.json", self.accounts), ({}, 0))
        self.assertEqual(mail.unread(self.profile / "missing.json", self.accounts), ({}, 0))

    def test_recent_dedupe_and_limit(self):
        recent = mail.push_recent([], [msg(1, 1), msg(2, 2), msg(3, 3)], limit=5)
        recent = mail.push_recent(recent, [msg(3, 3), msg(4, 4), msg(5, 5), msg(6, 6)], limit=5)
        self.assertEqual([r["subject"] for r in recent], ["Subject 6", "Subject 5", "Subject 4", "Subject 3", "Subject 2"])
        self.assertEqual(recent[0], {"id": "<m6@test>", "from": "Person 6", "subject": "Subject 6", "date": (T0 + timedelta(minutes=6)).isoformat()})

    def test_recent_skips_expunged(self):
        recent = mail.push_recent([], [msg(1, 1), msg(2, 2, expunged=True)])
        self.assertEqual([r["subject"] for r in recent], ["Subject 1"])

    def test_recent_drops_entry_later_expunged(self):
        recent = mail.push_recent([], [msg(1, 1), msg(2, 2)])
        recent = mail.push_recent(recent, [msg(2, 2, expunged=True)])
        self.assertEqual([r["subject"] for r in recent], ["Subject 1"])

    def test_recent_orders_by_instant_across_offsets(self):
        paris = timezone(timedelta(hours=1))
        early = Message(1, "<a@t>", "A", "Early", datetime(2026, 12, 9, 10, 30, tzinfo=paris), [], False)
        late = Message(2, "<b@t>", "B", "Late", datetime(2026, 12, 9, 9, 45, tzinfo=timezone.utc), [], False)
        recent = mail.push_recent([], [early, late])
        self.assertEqual([r["subject"] for r in recent], ["Late", "Early"])

    def test_gmail_new(self):
        self.assertEqual(mail.gmail_new(4340, 4336), (4, 4336))
        self.assertEqual(mail.gmail_new(4300, 4336), (0, 4300))


if __name__ == "__main__":
    unittest.main()
