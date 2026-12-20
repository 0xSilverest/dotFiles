import json
import os
import stat
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

import agendad
import fixtures

PARIS = ZoneInfo("Europe/Paris")
WHEN = datetime(2026, 12, 9, 8, 0, tzinfo=timezone.utc)


class Clock:
    def __init__(self, value):
        self.value = value

    def __call__(self):
        return self.value


class AgendaTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.profile = fixtures.make_profile(root / "home")
        self.inbox = self.profile / "ImapMail" / "imap.gmail.com" / "INBOX"
        self.sent = self.profile / "ImapMail" / "imap.gmail.com" / "Objets envoy&AOk-s"
        self.cache = root / "cache" / "agenda.json"
        self.state = root / "state"
        self.calls = root / "calls.log"
        self.opened = root / "opened.log"
        notify = root / "notify.sh"
        notify.write_text('#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\necho join\n' % self.calls)
        notify.chmod(0o755)
        opener = root / "open.sh"
        opener.write_text('#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\n' % self.opened)
        opener.chmod(0o755)
        self.notify = str(notify)
        self.opener = str(opener)
        self.clock = Clock(datetime(2026, 12, 9, 13, 0, tzinfo=PARIS))
        self.running = True
        self.counter = 0

    def tearDown(self):
        self.tmp.cleanup()

    def agenda(self):
        return agendad.Agenda(self.profile, self.cache, self.state, self.notify, self.clock,
                              opener=self.opener, thunderbird_running=lambda: self.running)

    def add_invite(self, path=None, **kw):
        self.counter += 1
        method = kw.pop("method", "REQUEST")
        uid = kw.pop("uid", "u1")
        start = kw.pop("start", "20261209T140000")
        end = kw.pop("end", "20261209T150000")
        text = fixtures.ics(method, uid, start, end, tzid=kw.pop("tzid", "Europe/Paris"), **kw)
        with open(path or self.inbox, "ab") as f:
            f.write(fixtures.mbox_message("Invite %d" % self.counter, "Org <org@client.test>", WHEN + timedelta(minutes=self.counter),
                                          ics_text=text, message_id="<i%d@test>" % self.counter))

    def snapshot(self, messages):
        found = [m for m in messages if m["type"] == "snapshot"]
        self.assertTrue(found, messages)
        return found[-1]

    def meetings(self, agenda):
        return self.snapshot(agenda.command("refresh"))["meetings"]

    def wait(self, agenda):
        agenda.join_threads()

    def test_first_tick_indexing_then_ready(self):
        self.add_invite()
        out = self.agenda().tick()
        self.assertEqual([m["state"] for m in out if m["type"] == "snapshot"], ["indexing", "ready"])
        ready = out[-1]
        self.assertEqual(ready["version"], 1)
        self.assertEqual([m["title"] for m in ready["meetings"]], ["S"])
        self.assertEqual(ready["mail"], {"ionos": {"unread": 111, "recent": ready["mail"]["ionos"]["recent"]}, "gmail": {"unread": 4336, "newSinceSeen": 0}})
        self.assertEqual(ready["mail"]["ionos"]["recent"][0]["subject"], "Invite 1")
        self.assertFalse(ready["stale"])

    def test_unchanged_tick_emits_nothing(self):
        agenda = self.agenda()
        agenda.tick()
        self.assertEqual(agenda.tick(), [])

    def test_invite_appears_after_append(self):
        agenda = self.agenda()
        agenda.tick()
        self.add_invite(uid="late", summary="Late one")
        out = agenda.tick()
        self.assertIn("Late one", [m["title"] for m in self.snapshot(out)["meetings"]])

    def test_cancel_removes(self):
        agenda = self.agenda()
        self.add_invite()
        agenda.tick()
        self.add_invite(method="CANCEL", sequence=1)
        self.assertEqual(self.snapshot(agenda.tick())["meetings"], [])

    def test_compaction_keeps_meetings(self):
        agenda = self.agenda()
        self.add_invite(summary="Keep me")
        agenda.tick()
        replacement = self.inbox.with_name("INBOX.new")
        replacement.write_bytes(fixtures.mbox_message("Other", "X <x@t>", WHEN, message_id="<o@t>"))
        os.replace(replacement, self.inbox)
        out = agenda.tick()
        self.assertEqual([m["title"] for m in self.snapshot(out)["meetings"]], ["Keep me"])

    def test_reminder_sent_once(self):
        self.add_invite(summary="Standup", extra="X-MICROSOFT-SKYPETEAMSMEETINGURL:https://teams.microsoft.com/meet/42?p=x\nORGANIZER;CN=Org Name:mailto:o@c.test")
        agenda = self.agenda()
        agenda.tick()
        self.clock.value = datetime(2026, 12, 9, 13, 56, tzinfo=PARIS)
        out = agenda.tick()
        self.wait(agenda)
        calls = self.calls.read_text().splitlines()
        self.assertEqual(len(calls), 1)
        self.assertIn("-u critical", calls[0])
        self.assertIn("--action=join=Join", calls[0])
        self.assertIn("Standup", calls[0])
        self.assertIn("14:00 · Org Name", calls[0])
        self.assertEqual(self.opened.read_text().strip(), "https://teams.microsoft.com/meet/42?p=x")
        self.assertTrue(self.snapshot(out)["meetings"][0]["reminded"])
        agenda.tick()
        self.wait(agenda)
        self.assertEqual(len(self.calls.read_text().splitlines()), 1)

    def test_reminder_without_link_has_no_action(self):
        self.add_invite(summary="Chat")
        agenda = self.agenda()
        self.clock.value = datetime(2026, 12, 9, 13, 57, tzinfo=PARIS)
        agenda.tick()
        self.wait(agenda)
        call = self.calls.read_text()
        self.assertNotIn("--action", call)
        self.assertFalse(self.opened.exists())

    def test_reminder_once_across_restart(self):
        self.add_invite()
        self.clock.value = datetime(2026, 12, 9, 13, 56, tzinfo=PARIS)
        first = self.agenda()
        first.tick()
        self.wait(first)
        second = self.agenda()
        out = second.tick()
        self.wait(second)
        self.assertEqual(len(self.calls.read_text().splitlines()), 1)
        self.assertTrue(self.snapshot(out)["meetings"][0]["reminded"])

    def test_no_reminder_before_window(self):
        self.add_invite()
        self.clock.value = datetime(2026, 12, 9, 13, 54, tzinfo=PARIS)
        agenda = self.agenda()
        agenda.tick()
        self.wait(agenda)
        self.assertFalse(self.calls.exists())

    def test_no_reminder_all_day(self):
        self.add_invite(start="20261209", end="20261210", tzid=None, value_date=True)
        self.clock.value = datetime(2026, 12, 8, 23, 56, tzinfo=PARIS)
        agenda = self.agenda()
        agenda.tick()
        self.clock.value = datetime(2026, 12, 9, 0, 1, tzinfo=PARIS)
        agenda.tick()
        self.wait(agenda)
        self.assertFalse(self.calls.exists())

    def test_hide_persists(self):
        self.add_invite()
        agenda = self.agenda()
        [meeting] = self.snapshot(agenda.tick())["meetings"]
        self.assertEqual(self.snapshot(agenda.command("hide " + meeting["id"]))["meetings"], [])
        self.assertEqual(self.snapshot(self.agenda().tick())["meetings"], [])
        self.assertEqual(len(self.snapshot(agenda.command("unhide-all"))["meetings"]), 1)

    def test_hide_series(self):
        self.add_invite(start="20261209T140000", end="20261209T150000", rrule="FREQ=DAILY;COUNT=5")
        agenda = self.agenda()
        meetings = self.snapshot(agenda.tick())["meetings"]
        self.assertEqual(len(meetings), 5)
        self.assertTrue(meetings[0]["series"])
        self.assertEqual(self.snapshot(agenda.command("hide-series " + meetings[0]["id"]))["meetings"], [])

    def test_own_event_add_via_command(self):
        agenda = self.agenda()
        agenda.tick()
        data = {"title": "Dentist", "start": "2026-12-09T16:30", "end": "2026-12-09T17:00", "link": "", "notes": "", "repeat": "none"}
        meetings = self.snapshot(agenda.command("add " + json.dumps(data)))["meetings"]
        self.assertEqual([(m["title"], m["source"]) for m in meetings], [("Dentist", "own")])
        events = self.state / "events.json"
        self.assertEqual(stat.S_IMODE(os.stat(events).st_mode), 0o600)
        own_id = meetings[0]["ownId"]
        updated = dict(data, id=own_id, title="Dentist (moved)")
        self.assertEqual(self.snapshot(agenda.command("update " + json.dumps(updated)))["meetings"][0]["title"], "Dentist (moved)")
        self.assertEqual(self.snapshot(agenda.command("delete " + own_id))["meetings"], [])

    def test_bad_add_returns_error(self):
        agenda = self.agenda()
        agenda.tick()
        out = agenda.command('add {"title": "", "start": "2026-12-09T16:30", "end": "2026-12-09T17:00"}')
        self.assertEqual(out, [{"type": "error", "message": "Title is required"}])
        self.assertEqual(agenda.command("add {nope")[0]["type"], "error")
        self.assertEqual(agenda.command("frobnicate")[0]["type"], "error")

    def test_day_command_outside_window(self):
        agenda = self.agenda()
        agenda.tick()
        agenda.command("add " + json.dumps({"title": "Gym", "start": "2026-12-09T18:00", "end": "2026-12-09T19:00", "repeat": "weekly"}))
        [day] = agenda.command("day 2026-12-23")
        self.assertEqual(day["type"], "day")
        self.assertEqual(day["date"], "2026-12-23")
        self.assertEqual([m["title"] for m in day["meetings"]], ["Gym"])
        self.assertEqual(agenda.command("day 2026-13-40")[0]["type"], "error")

    def test_month_days(self):
        self.add_invite(start="20261215T100000", end="20261215T110000", uid="m1")
        self.add_invite(start="20270105T100000", end="20270105T110000", uid="m2")
        agenda = self.agenda()
        self.assertEqual(self.snapshot(agenda.tick())["days"], ["2026-12-15"])
        snap = self.snapshot(agenda.command("month 2027-01"))
        self.assertEqual((snap["month"], snap["days"]), ("2027-01", ["2027-01-05"]))

    def test_stale_when_thunderbird_absent(self):
        agenda = self.agenda()
        self.assertFalse(self.snapshot(agenda.tick())["stale"])
        self.running = False
        snap = self.snapshot(agenda.command("refresh"))
        self.assertTrue(snap["stale"])
        self.assertFalse(snap["thunderbird"])

    def test_gmail_seen(self):
        agenda = self.agenda()
        agenda.tick()
        cache = json.loads((self.profile / "folderCache.json").read_text())
        for key in cache:
            if key.endswith("imap.gmail-1.com/INBOX.msf"):
                cache[key]["totalUnreadMsgs"] = 4340
        (self.profile / "folderCache.json").write_text(json.dumps(cache))
        self.assertEqual(self.snapshot(agenda.command("refresh"))["mail"]["gmail"]["newSinceSeen"], 4)
        self.assertEqual(self.snapshot(agenda.command("seen gmail"))["mail"]["gmail"]["newSinceSeen"], 0)

    def test_own_reply_declined_in_sent_hides(self):
        self.add_invite(summary="Skip")
        self.add_invite(path=self.sent, method="REPLY", extra="ATTENDEE;PARTSTAT=DECLINED:mailto:me@work.test")
        self.assertEqual(self.snapshot(self.agenda().tick())["meetings"], [])

    def test_expunged_invite_ignored(self):
        text = fixtures.ics("REQUEST", "gone", "20261209T140000", "20261209T150000", tzid="Europe/Paris")
        self.inbox.write_bytes(fixtures.mbox_message("Gone", "X <x@t>", WHEN, ics_text=text, status_flags=0x0008, message_id="<g@t>"))
        self.assertEqual(self.snapshot(self.agenda().tick())["meetings"], [])

    def test_cache_version_mismatch_rescans(self):
        self.add_invite()
        self.agenda().tick()
        data = json.loads(self.cache.read_text())
        data["version"] = 0
        data["store"] = {"records": [], "replies": []}
        self.cache.write_text(json.dumps(data))
        out = self.agenda().tick()
        self.assertEqual(out[0]["state"], "indexing")
        self.assertEqual(len(self.snapshot(out)["meetings"]), 1)

    def test_cache_without_zones_rescans_and_keeps_old_records(self):
        self.add_invite(summary="Weekly", start="20260707T113000", end="20260707T120000", rrule="FREQ=WEEKLY;BYDAY=WE")
        self.agenda().tick()
        data = json.loads(self.cache.read_text())
        for record in data["store"]["records"]:
            record["event"].pop("tz", None)
            for key in ("start", "end"):
                record["event"][key] = datetime.fromisoformat(record["event"][key]).astimezone(timezone(timedelta(hours=2))).isoformat()
        gone = dict(data["store"]["records"][0])
        gone["event"] = dict(gone["event"], uid="gone", summary="Gone mail", rrule=None)
        data["store"]["records"].append(gone)
        self.cache.write_text(json.dumps(data))
        meetings = self.snapshot(self.agenda().tick())["meetings"]
        weekly = [m for m in meetings if m["title"] == "Weekly"]
        self.assertEqual(datetime.fromisoformat(weekly[0]["start"]), datetime(2026, 12, 9, 11, 30, tzinfo=PARIS))
        self.assertTrue(self.agenda().store.zoned)
        self.assertIn("gone", {k[0] for k in self.agenda().store.records})

    def test_missing_profile_does_not_crash(self):
        agenda = agendad.Agenda(Path(self.tmp.name) / "nowhere", self.cache, self.state, self.notify, self.clock,
                                opener=self.opener, thunderbird_running=lambda: False)
        snap = self.snapshot(agenda.tick())
        self.assertEqual(snap["meetings"], [])
        self.assertTrue(snap["stale"])


if __name__ == "__main__":
    unittest.main()
