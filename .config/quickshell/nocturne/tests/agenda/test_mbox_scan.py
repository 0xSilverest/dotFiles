import os
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path

import fixtures
import mbox_scan

WHEN = datetime(2026, 12, 9, 9, 0, tzinfo=timezone.utc)


def message(n, ics_text=None, **kw):
    return fixtures.mbox_message("Subject %d" % n, "Person %d <p%d@client.test>" % (n, n), WHEN, ics_text=ics_text,
                                 message_id="<m%d@test>" % n, **kw)


class MboxScanTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "INBOX"

    def tearDown(self):
        self.tmp.cleanup()

    def append(self, data):
        with open(self.path, "ab") as f:
            f.write(data)

    def test_missing_file(self):
        self.assertEqual(mbox_scan.scan(self.path, None), ([], mbox_scan.FileMark(0, 0, 0), False))

    def test_full_then_incremental(self):
        self.append(message(1) + message(2))
        messages, mark, reset = mbox_scan.scan(self.path, None)
        self.assertEqual([m.subject for m in messages], ["Subject 1", "Subject 2"])
        self.assertEqual(messages[0].sender, "Person 1")
        self.assertEqual(messages[0].message_id, "<m1@test>")
        self.assertEqual(messages[0].date, WHEN)
        self.assertTrue(reset)
        self.append(message(3))
        messages, mark2, reset = mbox_scan.scan(self.path, mark)
        self.assertFalse(reset)
        self.assertEqual([m.subject for m in messages], ["Subject 2", "Subject 3"])
        self.assertGreater(mark2.offset, mark.offset)
        messages, _, _ = mbox_scan.scan(self.path, mark2)
        self.assertEqual([m.subject for m in messages], ["Subject 3"])

    def test_partial_tail_reread(self):
        invite = fixtures.ics("REQUEST", "u2", "20261209T130000Z", "20261209T140000Z")
        full = message(2, ics_text=invite)
        self.append(message(1) + full[: len(full) * 2 // 3])
        messages, mark, _ = mbox_scan.scan(self.path, None)
        self.assertEqual(messages[-1].calendars, [])
        self.append(full[len(full) * 2 // 3:])
        messages, _, _ = mbox_scan.scan(self.path, mark)
        self.assertEqual(len(messages[-1].calendars), 1)
        self.assertIn("UID:u2", messages[-1].calendars[0])

    def test_shrink_triggers_rescan(self):
        self.append(message(1) + message(2) + message(3))
        _, mark, _ = mbox_scan.scan(self.path, None)
        self.path.write_bytes(message(1))
        os.utime(self.path)
        messages, _, reset = mbox_scan.scan(self.path, mark)
        self.assertTrue(reset)
        self.assertEqual([m.subject for m in messages], ["Subject 1"])

    def test_inode_change_triggers_rescan(self):
        self.append(message(1))
        _, mark, _ = mbox_scan.scan(self.path, None)
        replacement = self.path.with_name("INBOX.new")
        replacement.write_bytes(message(1) + message(2) + message(3) + message(4))
        os.replace(replacement, self.path)
        messages, _, reset = mbox_scan.scan(self.path, mark)
        self.assertTrue(reset)
        self.assertEqual(len(messages), 4)

    def test_expunged_flag(self):
        self.append(message(1, status_flags=0x0008) + message(2, status_flags=0x0001))
        messages, _, _ = mbox_scan.scan(self.path, None)
        self.assertEqual([m.expunged for m in messages], [True, False])

    def test_application_ics_attachment(self):
        invite = fixtures.ics("REQUEST", "u9", "20261209T130000Z", "20261209T140000Z")
        self.append(message(1, ics_text=invite, ics_type="application/ics"))
        messages, _, _ = mbox_scan.scan(self.path, None)
        self.assertEqual(len(messages[0].calendars), 1)
        self.assertIn("UID:u9", messages[0].calendars[0])

    def test_from_line_in_body_escaped(self):
        self.append(message(1, body="Hi\n\nFrom the team\nbye") + message(2))
        messages, _, _ = mbox_scan.scan(self.path, None)
        self.assertEqual([m.subject for m in messages], ["Subject 1", "Subject 2"])

    def test_thunderbird_separator_without_blank_line(self):
        self.append(message(1).rstrip(b"\n") + b"\n" + message(2) + message(3))
        messages, _, _ = mbox_scan.scan(self.path, None)
        self.assertEqual([m.subject for m in messages], ["Subject 1", "Subject 2", "Subject 3"])

    def test_encoded_subject(self):
        self.append(fixtures.mbox_message("Réunion équipe", "Équipe <e@client.test>", WHEN, message_id="<x@test>"))
        messages, _, _ = mbox_scan.scan(self.path, None)
        self.assertEqual(messages[0].subject, "Réunion équipe")
        self.assertEqual(messages[0].sender, "Équipe")


if __name__ == "__main__":
    unittest.main()
