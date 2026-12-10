import unittest
from datetime import datetime, timedelta, timezone
from zoneinfo import ZoneInfo

import fixtures
import ics

PARIS = ZoneInfo("Europe/Paris")


class IcsTest(unittest.TestCase):
    def one(self, text):
        method, events = ics.parse_calendar(text)
        self.assertEqual(len(events), 1)
        return method, events[0]

    def test_teams_romance(self):
        text = fixtures.ics("REQUEST", "u1", "20261209T140000", "20261209T150000", tzid="Romance Standard Time",
                            extra="X-MICROSOFT-SKYPETEAMSMEETINGURL:https://teams.microsoft.com/l/meetup-join/abc")
        method, event = self.one(text)
        self.assertEqual(method, "REQUEST")
        self.assertEqual(event.start.isoformat(), "2026-12-09T14:00:00+01:00")
        self.assertEqual(event.end.isoformat(), "2026-12-09T15:00:00+01:00")
        self.assertEqual(event.conference, "https://teams.microsoft.com/l/meetup-join/abc")
        self.assertFalse(event.all_day)

    def test_folded_lines(self):
        text = fixtures.ics("REQUEST", "u1", "20261209T140000Z", "20261209T150000Z",
                            extra="DESCRIPTION:first part\n  second\\, part\\nline")
        _, event = self.one(text)
        self.assertEqual(event.description, "first part second, part\nline")

    def test_utc_z(self):
        _, event = self.one(fixtures.ics("REQUEST", "u1", "20261209T130000Z", "20261209T140000Z"))
        self.assertEqual(event.start, datetime(2026, 12, 9, 14, 0, tzinfo=PARIS))
        self.assertEqual(event.start.utcoffset(), timedelta(0))

    def test_all_day(self):
        _, event = self.one(fixtures.ics("REQUEST", "u1", "20261210", value_date=True))
        self.assertTrue(event.all_day)
        self.assertEqual((event.start.year, event.start.month, event.start.day, event.start.hour), (2026, 12, 10, 0))
        self.assertEqual(event.end - event.start, timedelta(days=1))
        self.assertIsNotNone(event.start.tzinfo)

    def test_duration(self):
        _, event = self.one(fixtures.ics("REQUEST", "u1", "20261209T140000", tzid="Europe/Paris", extra="DURATION:PT45M"))
        self.assertEqual(event.end - event.start, timedelta(minutes=45))

    def test_unknown_tzid_local(self):
        _, event = self.one(fixtures.ics("REQUEST", "u1", "20261209T140000", "20261209T150000", tzid="Mars Standard Time"))
        local = datetime(2026, 12, 9, 14, 0).astimezone()
        self.assertEqual(event.start, local)

    def test_quoted_tzid(self):
        _, event = self.one(fixtures.ics("REQUEST", "u1", "20261209T140000", "20261209T150000", tzid='"Europe/Paris"'))
        self.assertEqual(event.start.isoformat(), "2026-12-09T14:00:00+01:00")

    def test_organizer_cn(self):
        text = fixtures.ics("REQUEST", "u1", "20261209T130000Z", "20261209T140000Z",
                            extra='ORGANIZER;CN="Dupont, Marie":mailto:marie@client.test')
        _, event = self.one(text)
        self.assertEqual(event.organizer, "Dupont, Marie")
        text = fixtures.ics("REQUEST", "u1", "20261209T130000Z", "20261209T140000Z", extra="ORGANIZER:mailto:bob@client.test")
        _, event = self.one(text)
        self.assertEqual(event.organizer, "bob@client.test")

    def test_partstat(self):
        text = fixtures.ics("REPLY", "u1", "20261209T130000Z", "20261209T140000Z",
                            extra="ATTENDEE;PARTSTAT=DECLINED;CN=Me:mailto:ME@work.test")
        _, event = self.one(text)
        self.assertEqual(event.partstat, {"me@work.test": "DECLINED"})

    def test_exdate_and_rrule_kept(self):
        text = fixtures.ics("REQUEST", "u1", "20261207T100000", "20261207T110000", tzid="Europe/Paris",
                            rrule="FREQ=WEEKLY;BYDAY=MO", extra="EXDATE;TZID=Europe/Paris:20261214T100000,20261221T100000")
        _, event = self.one(text)
        self.assertEqual(event.rrule, "FREQ=WEEKLY;BYDAY=MO")
        self.assertEqual(event.exdates, [datetime(2026, 12, 14, 10, tzinfo=PARIS), datetime(2026, 12, 21, 10, tzinfo=PARIS)])

    def test_recurrence_id(self):
        text = fixtures.ics("REQUEST", "u1", "20261215T120000", "20261215T130000", tzid="Europe/Paris", recurrence_id="20261214T100000")
        _, event = self.one(text)
        self.assertEqual(event.recurrence_id, datetime(2026, 12, 14, 10, tzinfo=PARIS))

    def test_cancel_method(self):
        method, event = self.one(fixtures.ics("CANCEL", "u1", "20261209T130000Z", "20261209T140000Z", sequence=2,
                                              extra="STATUS:CANCELLED"))
        self.assertEqual(method, "CANCEL")
        self.assertEqual(event.sequence, 2)
        self.assertEqual(event.status, "CANCELLED")

    def test_dtstamp(self):
        _, event = self.one(fixtures.ics("REQUEST", "u1", "20261209T130000Z", "20261209T140000Z", dtstamp="20261201T100000Z"))
        self.assertEqual(event.dtstamp, datetime(2026, 12, 1, 10, tzinfo=timezone.utc))

    def test_skips_vtimezone_dtstart(self):
        text = fixtures.ics("REQUEST", "u1", "20261209T140000", "20261209T150000", tzid="Romance Standard Time")
        text = text.replace("BEGIN:VEVENT", "BEGIN:VTIMEZONE\r\nTZID:Romance Standard Time\r\nBEGIN:STANDARD\r\nDTSTART:16010101T030000\r\nEND:STANDARD\r\nEND:VTIMEZONE\r\nBEGIN:VEVENT", 1)
        _, event = self.one(text)
        self.assertEqual(event.start.year, 2026)

    def test_missing_uid_dropped(self):
        text = fixtures.ics("REQUEST", "u1", "20261209T130000Z").replace("UID:u1\r\n", "")
        self.assertEqual(ics.parse_calendar(text), ("REQUEST", []))

    def test_garbage_returns_empty(self):
        self.assertEqual(ics.parse_calendar("BEGIN:VEVENT\nnonsense"), ("", []))
        self.assertEqual(ics.parse_calendar(""), ("", []))
        text = fixtures.ics("REQUEST", "u1", "2026XX09T130000Z")
        self.assertEqual(ics.parse_calendar(text), ("REQUEST", []))


if __name__ == "__main__":
    unittest.main()
