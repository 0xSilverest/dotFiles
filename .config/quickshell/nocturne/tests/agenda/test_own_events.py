import json
import os
import stat
import tempfile
import unittest
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

import own_events

PARIS = ZoneInfo("Europe/Paris")
WINDOW = (datetime(2026, 12, 7, 0, 0, tzinfo=PARIS), datetime(2026, 12, 21, 0, 0, tzinfo=PARIS))


def event(**kw):
    data = {"title": "Call client", "start": "2026-12-09T16:30", "end": "2026-12-09T17:00", "allDay": False,
            "link": "https://meet.google.com/abc-defg-hij", "notes": "PIN 1234", "repeat": "none"}
    data.update(kw)
    return data


class OwnEventsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "state" / "events.json"
        self.store = own_events.OwnEvents(self.path)

    def tearDown(self):
        self.tmp.cleanup()

    def test_add_persists_mode_600(self):
        added = self.store.add(event())
        self.assertRegex(added["id"], r"^[0-9a-f]{12}$")
        self.assertEqual(stat.S_IMODE(os.stat(self.path).st_mode), 0o600)
        self.assertEqual(own_events.OwnEvents(self.path).all(), [added])
        self.assertEqual(json.loads(self.path.read_text())[0]["notes"], "PIN 1234")

    def test_add_ignores_given_id(self):
        added = self.store.add(event(id="chosen"))
        self.assertNotEqual(added["id"], "chosen")

    def test_update_and_delete(self):
        added = self.store.add(event())
        updated = self.store.update(dict(added, title="Renamed"))
        self.assertEqual(updated["title"], "Renamed")
        self.assertEqual(self.store.all()[0]["title"], "Renamed")
        self.assertTrue(self.store.delete(added["id"]))
        self.assertFalse(self.store.delete(added["id"]))
        self.assertEqual(self.store.all(), [])

    def test_expand_meeting_dict(self):
        added = self.store.add(event())
        [m] = self.store.expand(*WINDOW)
        self.assertEqual(m, {
            "id": "own:%s|20261209T153000Z" % added["id"], "title": "Call client",
            "start": "2026-12-09T16:30:00+01:00", "end": "2026-12-09T17:00:00+01:00", "allDay": False,
            "organizer": "", "location": "", "link": "https://meet.google.com/abc-defg-hij", "status": "accepted",
            "source": "own", "ownId": added["id"], "notes": "PIN 1234", "reminded": False, "series": False, "repeat": "none",
        })

    def test_weekly_expands(self):
        self.store.add(event(start="2026-12-07T09:00", end="2026-12-07T09:30", repeat="weekly"))
        starts = [m["start"][:10] for m in self.store.expand(*WINDOW)]
        self.assertEqual(starts, ["2026-12-07", "2026-12-14"])
        self.assertTrue(self.store.expand(*WINDOW)[0]["series"])

    def test_weekdays_skips_weekend(self):
        self.store.add(event(start="2026-12-11T09:00", end="2026-12-11T09:30", repeat="weekdays"))
        days = [m["start"][:10] for m in self.store.expand(*WINDOW)]
        self.assertEqual(days, ["2026-12-11", "2026-12-14", "2026-12-15", "2026-12-16", "2026-12-17", "2026-12-18"])

    def test_daily(self):
        self.store.add(event(start="2026-12-18T09:00", end="2026-12-18T09:30", repeat="daily"))
        self.assertEqual(len(self.store.expand(*WINDOW)), 3)

    def test_all_day(self):
        self.store.add(event(start="2026-12-10T00:00", end="2026-12-11T00:00", allDay=True, link="", notes=""))
        [m] = self.store.expand(*WINDOW)
        self.assertTrue(m["allDay"])

    def test_atomic_write(self):
        self.store.add(event())
        self.assertEqual(sorted(p.name for p in self.path.parent.iterdir()), ["events.json"])

    def test_corrupt_file_reads_empty(self):
        self.path.parent.mkdir(parents=True)
        self.path.write_text("{oops")
        self.assertEqual(own_events.OwnEvents(self.path).all(), [])

    def test_rejects_bad_event(self):
        for bad in (event(title="  "), event(end="2026-12-09T16:30"), event(end="2026-12-09T16:00"),
                    event(start="25:99"), event(start="2026-12-09T25:99"), event(repeat="hourly")):
            with self.assertRaises(ValueError):
                self.store.add(bad)
        with self.assertRaises(ValueError):
            self.store.update(event(id="nope"))
        self.assertFalse(self.path.exists())


if __name__ == "__main__":
    unittest.main()
