import json
import unittest
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo

import agenda_model
import fixtures
import ics

PARIS = ZoneInfo("Europe/Paris")
START = datetime(2026, 12, 7, 0, 0, tzinfo=PARIS)
END = datetime(2026, 12, 31, 0, 0, tzinfo=PARIS)


def apply(store, text, order=0):
    method, events = ics.parse_calendar(text)
    for event in events:
        store.apply(method, event, order)


def invite(uid="u1", start="20261209T140000", end="20261209T150000", method="REQUEST", **kw):
    return fixtures.ics(method, uid, start, end, tzid=kw.pop("tzid", "Europe/Paris"), **kw)


def titles(store, start=START, end=END):
    return [(m["title"], m["start"]) for m in agenda_model.expand_invites(store, start, end)]


class StoreTest(unittest.TestCase):
    def setUp(self):
        self.store = agenda_model.InviteStore()

    def test_meeting_dict_shape(self):
        apply(self.store, invite(summary="Point dev", extra="ORGANIZER;CN=Marie:mailto:m@c.test\nLOCATION:Salle 2"))
        [m] = agenda_model.expand_invites(self.store, START, END)
        self.assertEqual(m, {
            "id": "u1|20261209T130000Z", "title": "Point dev", "start": "2026-12-09T14:00:00+01:00",
            "end": "2026-12-09T15:00:00+01:00", "allDay": False, "organizer": "Marie", "location": "Salle 2",
            "link": "", "status": "pending", "source": "invite", "ownId": "", "notes": "", "reminded": False, "series": False,
        })

    def test_higher_sequence_wins(self):
        apply(self.store, invite(summary="A", sequence=0), 1)
        apply(self.store, invite(summary="B", sequence=1, start="20261209T160000", end="20261209T170000"), 2)
        self.assertEqual(titles(self.store), [("B", "2026-12-09T16:00:00+01:00")])

    def test_same_sequence_later_dtstamp_wins(self):
        apply(self.store, invite(summary="A", dtstamp="20261202T100000Z"), 2)
        apply(self.store, invite(summary="B", dtstamp="20261201T100000Z"), 3)
        self.assertEqual([t for t, _ in titles(self.store)], ["A"])

    def test_older_update_ignored(self):
        apply(self.store, invite(summary="New", sequence=3), 1)
        apply(self.store, invite(summary="Old", sequence=1), 2)
        self.assertEqual([t for t, _ in titles(self.store)], ["New"])

    def test_cancel_series(self):
        apply(self.store, invite(rrule="FREQ=WEEKLY"), 1)
        apply(self.store, invite(method="CANCEL", sequence=1), 2)
        self.assertEqual(titles(self.store), [])

    def test_cancel_one_occurrence(self):
        apply(self.store, invite(start="20261207T100000", end="20261207T110000", rrule="FREQ=WEEKLY;COUNT=3"), 1)
        apply(self.store, invite(method="CANCEL", start="20261214T100000", end="20261214T110000", recurrence_id="20261214T100000", sequence=1), 2)
        self.assertEqual([s for _, s in titles(self.store)], ["2026-12-07T10:00:00+01:00", "2026-12-21T10:00:00+01:00"])

    def test_override_moves_occurrence(self):
        apply(self.store, invite(start="20261207T100000", end="20261207T110000", rrule="FREQ=WEEKLY;COUNT=2", summary="Weekly"), 1)
        apply(self.store, invite(start="20261215T120000", end="20261215T130000", recurrence_id="20261214T100000", summary="Moved"), 2)
        self.assertEqual(titles(self.store), [("Weekly", "2026-12-07T10:00:00+01:00"), ("Moved", "2026-12-15T12:00:00+01:00")])

    def test_series_flag(self):
        apply(self.store, invite(start="20261207T100000", end="20261207T110000", rrule="FREQ=WEEKLY;COUNT=2", summary="Weekly"), 1)
        apply(self.store, invite(start="20261215T120000", end="20261215T130000", recurrence_id="20261214T100000", summary="Moved"), 2)
        self.assertEqual([m["series"] for m in agenda_model.expand_invites(self.store, START, END)], [True, True])

    def test_exdate_skipped(self):
        apply(self.store, invite(start="20261207T100000", end="20261207T110000", rrule="FREQ=WEEKLY;COUNT=3",
                                 extra="EXDATE;TZID=Europe/Paris:20261214T100000"), 1)
        self.assertEqual(len(titles(self.store)), 2)

    def test_rrule_until_utc(self):
        apply(self.store, invite(start="20261207T100000", end="20261207T110000", rrule="FREQ=DAILY;UNTIL=20261209T090000Z"), 1)
        self.assertEqual(len(titles(self.store)), 3)

    def test_open_ended_series_older_than_a_year_dropped(self):
        apply(self.store, invite(uid="old", start="20220914T180000", end="20220914T183000", rrule="FREQ=DAILY", dtstamp="20220914T100000Z"), 1)
        apply(self.store, invite(uid="recent", start="20260105T090000", end="20260105T100000", rrule="FREQ=WEEKLY", dtstamp="20260105T100000Z"), 2)
        apply(self.store, invite(uid="bounded", start="20220914T120000", end="20220914T130000", rrule="FREQ=WEEKLY;UNTIL=20271231T000000Z", dtstamp="20220914T100000Z"), 3)
        uids = {m["id"].split("|")[0] for m in agenda_model.expand_invites(self.store, START, END)}
        self.assertEqual(uids, {"recent", "bounded"})

    def test_incoming_reply_ignored(self):
        apply(self.store, invite(summary="A"), 1)
        apply(self.store, invite(method="REPLY", summary="Reply", sequence=5), 2)
        apply(self.store, invite(method="COUNTER", summary="Counter", sequence=6), 3)
        self.assertEqual([t for t, _ in titles(self.store)], ["A"])

    def own_reply(self, partstat, **kw):
        _, [event] = ics.parse_calendar(invite(method="REPLY", extra="ATTENDEE;PARTSTAT=%s:mailto:Me@Work.test" % partstat, **kw))
        self.store.apply_own_reply(event, ["me@work.test"])

    def test_own_decline_hides(self):
        apply(self.store, invite(summary="A"), 1)
        self.own_reply("DECLINED")
        self.assertEqual(titles(self.store), [])

    def test_accepted_status(self):
        apply(self.store, invite(summary="A"), 1)
        self.own_reply("ACCEPTED")
        [m] = agenda_model.expand_invites(self.store, START, END)
        self.assertEqual(m["status"], "accepted")

    def test_reply_for_other_attendee_ignored(self):
        apply(self.store, invite(summary="A"), 1)
        _, [event] = ics.parse_calendar(invite(method="REPLY", extra="ATTENDEE;PARTSTAT=DECLINED:mailto:other@x.test"))
        self.store.apply_own_reply(event, ["me@work.test"])
        self.assertEqual(len(titles(self.store)), 1)

    def test_window_bounds(self):
        apply(self.store, invite(uid="in", start="20261209T140000", end="20261209T150000"), 1)
        apply(self.store, invite(uid="before", start="20261201T140000", end="20261201T150000"), 2)
        apply(self.store, invite(uid="after", start="20270109T140000", end="20270109T150000"), 3)
        apply(self.store, invite(uid="spans", start="20261206T230000", end="20261207T010000"), 4)
        ids = [m["id"].split("|")[0] for m in agenda_model.expand_invites(self.store, START, END)]
        self.assertEqual(ids, ["spans", "in"])

    def test_all_day(self):
        apply(self.store, fixtures.ics("REQUEST", "d", "20261210", value_date=True), 1)
        [m] = agenda_model.expand_invites(self.store, START, END)
        self.assertTrue(m["allDay"])

    def test_link_from_fields(self):
        apply(self.store, invite(extra="X-MICROSOFT-SKYPETEAMSMEETINGURL:https://teams.microsoft.com/l/meetup-join/19%3ameeting_x%40thread.v2/0?context=a"), 1)
        [m] = agenda_model.expand_invites(self.store, START, END)
        self.assertTrue(m["link"].startswith("https://teams.microsoft.com/l/meetup-join/"))

    def test_roundtrip_json(self):
        apply(self.store, invite(start="20261207T100000", end="20261207T110000", rrule="FREQ=WEEKLY;COUNT=3", extra="EXDATE;TZID=Europe/Paris:20261214T100000"), 1)
        apply(self.store, invite(uid="u2", summary="Z"), 2)
        self.own_reply("ACCEPTED")
        restored = agenda_model.InviteStore.from_json(json.loads(json.dumps(self.store.to_json())))
        self.assertEqual(agenda_model.expand_invites(restored, START, END), agenda_model.expand_invites(self.store, START, END))

    def test_roundtrip_keeps_zone_across_dst(self):
        apply(self.store, invite(start="20260707T113000", end="20260707T120000", rrule="FREQ=WEEKLY;BYDAY=TU;UNTIL=20261222T103000Z"), 1)
        restored = agenda_model.InviteStore.from_json(json.loads(json.dumps(self.store.to_json())))
        starts = [m["start"] for m in agenda_model.expand_invites(restored, START, END)]
        self.assertIn(datetime(2026, 12, 15, 11, 30, tzinfo=PARIS), [datetime.fromisoformat(s) for s in starts])
        self.assertTrue(restored.zoned)

    def test_old_cache_without_zone_flagged(self):
        apply(self.store, invite(), 1)
        data = json.loads(json.dumps(self.store.to_json()))
        for record in data["records"]:
            record["event"].pop("tz", None)
        self.assertFalse(agenda_model.InviteStore.from_json(data).zoned)


class LinkTest(unittest.TestCase):
    def test_link_teams_meetup_join(self):
        url = "https://teams.microsoft.com/l/meetup-join/19%3ameeting_abc%40thread.v2/0?context=%7b%22Tid%22%7d"
        self.assertEqual(agenda_model.join_link(["Join: <" + url + ">"]), url)

    def test_link_teams_meet_new(self):
        self.assertEqual(agenda_model.join_link(["Rejoindre https://teams.microsoft.com/meet/123?p=abc."]), "https://teams.microsoft.com/meet/123?p=abc")

    def test_link_google_meet(self):
        self.assertEqual(agenda_model.join_link(["<https://meet.google.com/abc-defg-hij>"]), "https://meet.google.com/abc-defg-hij")

    def test_link_zoom(self):
        self.assertEqual(agenda_model.join_link(["(https://us02web.zoom.us/j/8812345?pwd=xy)"]), "https://us02web.zoom.us/j/8812345?pwd=xy")

    def test_link_priority(self):
        self.assertEqual(agenda_model.join_link(["https://meet.google.com/aaa-bbbb-ccc", "https://teams.microsoft.com/meet/9"]), "https://meet.google.com/aaa-bbbb-ccc")
        self.assertEqual(agenda_model.join_link(["", "see https://meet.google.com/aaa-bbbb-ccc"]), "https://meet.google.com/aaa-bbbb-ccc")

    def test_no_link(self):
        self.assertEqual(agenda_model.join_link(["Salle 2", "https://example.com/doc"]), "")

    def test_occurrence_id(self):
        self.assertEqual(agenda_model.occurrence_id("x", datetime(2026, 12, 9, 14, tzinfo=PARIS)), "x|20261209T130000Z")


if __name__ == "__main__":
    unittest.main()
