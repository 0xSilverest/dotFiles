import json
import os
import select
import subprocess
import sys
import threading
from datetime import datetime, timedelta
from pathlib import Path

import agenda_model
import ics
import mail
import mbox_scan
import tbprofile
from own_events import OwnEvents

VERSION = 1
WINDOW_BEFORE = timedelta(hours=12)
WINDOW_AFTER = timedelta(days=7)
REMIND_BEFORE = timedelta(minutes=5)
REMIND_AFTER = timedelta(minutes=5)
MAIL_EVERY = 30
REMINDED_KEEP = timedelta(days=30)


def thunderbird_running():
    try:
        entries = os.listdir("/proc")
    except OSError:
        return False
    for entry in entries:
        if not entry.isdigit():
            continue
        try:
            with open("/proc/%s/comm" % entry, encoding="utf-8", errors="replace") as f:
                if f.read().strip().startswith("thunderbird"):
                    return True
        except OSError:
            continue
    return False


def _series_key(meeting_id):
    return meeting_id.rsplit("|", 1)[0]


def _mark_json(mark):
    return {"inode": mark.inode, "size": mark.size, "offset": mark.offset} if mark else None


def _mark_from(data):
    return mbox_scan.FileMark(data["inode"], data["size"], data["offset"]) if data else None


def _mtime(path):
    try:
        return int(os.stat(path).st_mtime)
    except OSError:
        return 0


class Agenda:
    def __init__(self, profile, cache, state_dir, notify, now, opener="xdg-open", thunderbird_running=thunderbird_running):
        self.profile = Path(profile) if profile else None
        self.cache_path = Path(cache)
        self.state_dir = Path(state_dir)
        self.notify = notify
        self.opener = opener
        self.now = now
        self.running = thunderbird_running
        self.own = OwnEvents(self.state_dir / "events.json")
        self.accounts = {}
        self.threads = []
        self.last_emitted = None
        self.last_saved = None
        self.mail_checked = None
        self.mail_cache_mtime = None
        self.unread = {}
        self.last_sync = 0
        self.month = None
        self._load()

    def _load(self):
        try:
            data = json.loads(self.cache_path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            data = None
        if not isinstance(data, dict) or data.get("version") != VERSION:
            data = None
        self.fresh = data is None
        data = data or {}
        self.marks = {k: _mark_from(v) for k, v in (data.get("marks") or {}).items()}
        self.store = agenda_model.InviteStore.from_json(data.get("store") or {})
        if not self.store.zoned:
            self.marks = {}
        self.recent = data.get("recent") or []
        self.order = int(data.get("order") or 0)
        self.gmail_seen = data.get("gmailSeen")
        self.hidden = set(data.get("hidden") or [])
        self.hidden_series = set(data.get("hiddenSeries") or [])
        self.reminded = dict(data.get("reminded") or {})

    def _save(self):
        cutoff = (self.now() - REMINDED_KEEP).isoformat()
        self.reminded = {k: v for k, v in self.reminded.items() if v >= cutoff}
        data = {
            "version": VERSION,
            "marks": {k: _mark_json(v) for k, v in self.marks.items()},
            "store": self.store.to_json(),
            "recent": self.recent,
            "order": self.order,
            "gmailSeen": self.gmail_seen,
            "hidden": sorted(self.hidden),
            "hiddenSeries": sorted(self.hidden_series),
            "reminded": self.reminded,
        }
        text = json.dumps(data, ensure_ascii=False, sort_keys=True)
        if text == self.last_saved:
            return
        self.cache_path.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.cache_path.with_suffix(".tmp")
        tmp.write_text(text, encoding="utf-8")
        os.replace(tmp, self.cache_path)
        self.last_saved = text

    def _discover(self):
        if self.accounts:
            return
        try:
            profile = self.profile or tbprofile.find_profile(Path.home())
            self.accounts = tbprofile.accounts(profile)
            self.profile = profile
        except (OSError, ValueError):
            self.accounts = {}

    def _scan(self, name, path):
        mark = self.marks.get(name)
        try:
            info = os.stat(path)
        except OSError:
            return []
        if mark and mark.inode == info.st_ino and mark.size == info.st_size:
            return []
        messages, self.marks[name], _ = mbox_scan.scan(path, mark)
        return messages

    def _scan_mail(self):
        ionos = self.accounts.get("ionos")
        if not ionos:
            return
        for message in self._scan("inbox", ionos.directory / "INBOX"):
            if message.expunged:
                continue
            for text in message.calendars:
                method, events = ics.parse_calendar(text)
                for event in events:
                    self.order += 1
                    self.store.apply(method, event, self.order)
            self.recent = mail.push_recent(self.recent, [message])
        if ionos.sent:
            for message in self._scan("sent", ionos.sent):
                if message.expunged:
                    continue
                for text in message.calendars:
                    method, events = ics.parse_calendar(text)
                    if method != "REPLY":
                        continue
                    for event in events:
                        self.store.apply_own_reply(event, ionos.emails)

    def _check_counts(self, force):
        if not self.profile or not self.accounts:
            return
        cache = self.profile / "folderCache.json"
        mtime = _mtime(cache)
        now = self.now().timestamp()
        if not force and self.mail_checked is not None and now - self.mail_checked < MAIL_EVERY and mtime == self.mail_cache_mtime:
            return
        self.mail_checked = now
        self.mail_cache_mtime = mtime
        self.unread, synced = mail.unread(cache, self.accounts)
        times = [synced]
        for account in self.accounts.values():
            times += [_mtime(account.directory / "INBOX"), _mtime(account.directory / "INBOX.msf")]
        self.last_sync = max(times)
        if self.gmail_seen is None and "gmail" in self.unread:
            self.gmail_seen = self.unread["gmail"]

    def _visible(self, meetings):
        out = []
        for meeting in meetings:
            if meeting["id"] in self.hidden or _series_key(meeting["id"]) in self.hidden_series:
                continue
            meeting["reminded"] = meeting["id"] in self.reminded
            out.append(meeting)
        return out

    def meetings_between(self, start, end):
        meetings = agenda_model.expand_invites(self.store, start, end) + self.own.expand(start, end)
        meetings.sort(key=lambda m: (datetime.fromisoformat(m["start"]), m["title"]))
        return self._visible(meetings)

    def _window(self):
        now = self.now()
        return self.meetings_between(now - WINDOW_BEFORE, now + WINDOW_AFTER)

    def _month_days(self):
        now = self.now().astimezone()
        year, month = (int(p) for p in (self.month or now.strftime("%Y-%m")).split("-"))
        start = datetime(year, month, 1).astimezone()
        end = datetime(year + (month == 12), month % 12 + 1, 1).astimezone()
        days = set()
        for meeting in self.meetings_between(start, end):
            day = datetime.fromisoformat(meeting["start"]).astimezone().date()
            if start.date() <= day < end.date():
                days.add(day.isoformat())
        return sorted(days)

    def _remind(self, meetings):
        now = self.now()
        for meeting in meetings:
            if meeting["allDay"] or meeting["reminded"]:
                continue
            start = datetime.fromisoformat(meeting["start"])
            if not (start - REMIND_BEFORE <= now < start + REMIND_AFTER):
                continue
            self.reminded[meeting["id"]] = now.isoformat()
            meeting["reminded"] = True
            self._send(meeting, start)

    def _send(self, meeting, start):
        who = "yours" if meeting["source"] == "own" else meeting["organizer"]
        body = start.astimezone().strftime("%H:%M") + (" · " + who if who else "")
        args = [self.notify, "-a", "Agenda", "-u", "critical"]
        if meeting["link"]:
            args.append("--action=join=Join")
        args += [meeting["title"] or "Meeting", body]
        link = meeting["link"]

        def run():
            try:
                result = subprocess.run(args, capture_output=True, text=True, timeout=3600)
            except (OSError, subprocess.SubprocessError):
                return
            if link and result.stdout.strip() == "join":
                try:
                    subprocess.Popen([self.opener, link], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                except OSError:
                    pass

        thread = threading.Thread(target=run, daemon=True)
        thread.start()
        self.threads = [t for t in self.threads if t.is_alive()] + [thread]

    def join_threads(self):
        for thread in self.threads:
            thread.join(10)

    def _snapshot(self, state):
        meetings = self._window()
        if state == "ready":
            self._remind(meetings)
        running = bool(self.running())
        gmail_unread = self.unread.get("gmail", 0)
        new_gmail, seen = mail.gmail_new(gmail_unread, self.gmail_seen if self.gmail_seen is not None else gmail_unread)
        if self.gmail_seen is not None:
            self.gmail_seen = seen
        return {
            "type": "snapshot",
            "version": VERSION,
            "state": state,
            "stale": not running,
            "thunderbird": running,
            "lastSync": self.last_sync,
            "meetings": meetings,
            "month": self.month or self.now().astimezone().strftime("%Y-%m"),
            "days": self._month_days(),
            "mail": {
                "ionos": {"unread": self.unread.get("ionos", 0), "recent": self.recent},
                "gmail": {"unread": gmail_unread, "newSinceSeen": new_gmail},
            },
        }

    def _update(self, force=False):
        self._discover()
        out = []
        if self.fresh:
            out.append(self._snapshot("indexing"))
            self.fresh = False
        self._scan_mail()
        self._check_counts(force)
        return out

    def _emit(self, snapshot, force):
        text = json.dumps(snapshot, sort_keys=True)
        self._save()
        if not force and text == self.last_emitted:
            return []
        self.last_emitted = text
        return [snapshot]

    def tick(self):
        out = self._update()
        for message in out:
            self.last_emitted = json.dumps(message, sort_keys=True)
        return out + self._emit(self._snapshot("ready"), False)

    def command(self, line):
        line = line.strip()
        if not line:
            return []
        name, _, arg = line.partition(" ")
        arg = arg.strip()
        try:
            if name == "refresh":
                out = self._update(force=True)
                return out + self._emit(self._snapshot("ready"), True)
            if name == "seen" and arg == "gmail":
                self._check_counts(True)
                self.gmail_seen = self.unread.get("gmail", 0)
            elif name == "hide" and arg:
                self.hidden.add(arg)
            elif name == "hide-series" and arg:
                self.hidden_series.add(_series_key(arg))
            elif name == "unhide-all":
                self.hidden.clear()
                self.hidden_series.clear()
            elif name == "month":
                datetime.strptime(arg, "%Y-%m")
                self.month = arg
            elif name == "day":
                day = datetime.strptime(arg, "%Y-%m-%d")
                start = day.astimezone()
                end = (day + timedelta(days=1)).astimezone()
                return [{"type": "day", "date": arg, "meetings": self.meetings_between(start, end)}]
            elif name == "add":
                self.own.add(json.loads(arg))
            elif name == "update":
                self.own.update(json.loads(arg))
            elif name == "delete" and arg:
                if not self.own.delete(arg):
                    raise ValueError("Unknown event")
            else:
                raise ValueError("Unknown command: " + name)
        except ValueError as error:
            return [{"type": "error", "message": str(error)}]
        return self._emit(self._snapshot("ready"), True)


def _env_path(name, default):
    value = os.environ.get(name)
    return Path(value).expanduser() if value else Path(default).expanduser()


def _clock():
    fixed = os.environ.get("NOCTURNE_AGENDA_NOW")
    if fixed:
        value = datetime.fromisoformat(fixed)
        return lambda: value
    return lambda: datetime.now().astimezone()


def main():
    profile = os.environ.get("NOCTURNE_AGENDA_PROFILE")
    agenda = Agenda(
        Path(profile).expanduser() if profile else None,
        _env_path("NOCTURNE_AGENDA_CACHE", "~/.cache/nocturne/agenda.json"),
        _env_path("NOCTURNE_AGENDA_STATE", "~/.local/state/nocturne"),
        os.environ.get("NOCTURNE_AGENDA_NOTIFY", "notify-send"),
        _clock(),
        opener=os.environ.get("NOCTURNE_AGENDA_OPEN", "xdg-open"),
    )
    fd = sys.stdin.fileno()
    pending = b""

    def emit(messages):
        for message in messages:
            sys.stdout.write(json.dumps(message, ensure_ascii=False) + "\n")
        sys.stdout.flush()

    try:
        while True:
            emit(agenda.tick())
            ready, _, _ = select.select([fd], [], [], 5)
            if not ready:
                continue
            chunk = os.read(fd, 65536)
            if not chunk:
                break
            pending += chunk
            while b"\n" in pending:
                line, pending = pending.split(b"\n", 1)
                emit(agenda.command(line.decode("utf-8", "replace")))
    except (BrokenPipeError, KeyboardInterrupt):
        pass


if __name__ == "__main__":
    main()
