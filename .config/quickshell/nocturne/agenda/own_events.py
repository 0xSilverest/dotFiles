import json
import os
import secrets
from datetime import datetime
from pathlib import Path

from dateutil.rrule import rrulestr

from agenda_model import occurrence_id

RULES = {
    "daily": "FREQ=DAILY",
    "weekdays": "FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR",
    "weekly": "FREQ=WEEKLY",
}
FIELDS = ("id", "title", "start", "end", "allDay", "link", "notes", "repeat")


def _local(text):
    try:
        value = datetime.strptime(str(text), "%Y-%m-%dT%H:%M")
    except ValueError:
        raise ValueError("Time must look like 2026-12-09T16:30") from None
    return value


def _clean(data):
    if not isinstance(data, dict):
        raise ValueError("Event must be an object")
    title = str(data.get("title", "")).strip()
    if not title:
        raise ValueError("Title is required")
    start = _local(data.get("start"))
    end = _local(data.get("end"))
    if end <= start:
        raise ValueError("End must be after start")
    repeat = data.get("repeat") or "none"
    if repeat != "none" and repeat not in RULES:
        raise ValueError("Repeat must be none, daily, weekdays or weekly")
    return {
        "id": str(data.get("id", "")),
        "title": title,
        "start": start.strftime("%Y-%m-%dT%H:%M"),
        "end": end.strftime("%Y-%m-%dT%H:%M"),
        "allDay": bool(data.get("allDay", False)),
        "link": str(data.get("link", "") or "").strip(),
        "notes": str(data.get("notes", "") or ""),
        "repeat": repeat,
    }


class OwnEvents:
    def __init__(self, path):
        self.path = Path(path)
        self.events = self._load()

    def _load(self):
        try:
            data = json.loads(self.path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return []
        if not isinstance(data, list):
            return []
        return [{k: e.get(k) for k in FIELDS} for e in data if isinstance(e, dict) and e.get("id")]

    def _save(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.path.with_suffix(".tmp")
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(self.events, f, ensure_ascii=False, indent=1)
        os.chmod(tmp, 0o600)
        os.replace(tmp, self.path)

    def all(self):
        return [dict(e) for e in self.events]

    def add(self, data):
        event = _clean(data)
        event["id"] = secrets.token_hex(6)
        self.events.append(event)
        self._save()
        return dict(event)

    def update(self, data):
        event = _clean(data)
        for i, current in enumerate(self.events):
            if current["id"] == event["id"] and event["id"]:
                self.events[i] = event
                self._save()
                return dict(event)
        raise ValueError("Unknown event")

    def delete(self, event_id):
        kept = [e for e in self.events if e["id"] != event_id]
        if len(kept) == len(self.events):
            return False
        self.events = kept
        self._save()
        return True

    def expand(self, window_start, window_end):
        meetings = []
        for event in self.events:
            try:
                start = _local(event["start"]).astimezone()
                end = _local(event["end"]).astimezone()
            except ValueError:
                continue
            duration = end - start
            rule = RULES.get(event.get("repeat") or "none")
            if rule:
                naive = start.replace(tzinfo=None)
                lo = (window_start - duration).astimezone().replace(tzinfo=None)
                hi = window_end.astimezone().replace(tzinfo=None)
                starts = [s.astimezone() for s in rrulestr(rule, dtstart=naive).between(lo, hi, inc=True)]
            else:
                starts = [start]
            for s in starts:
                e = s + duration
                if not (s < window_end and e > window_start):
                    continue
                meetings.append({
                    "id": occurrence_id("own:" + event["id"], s),
                    "title": event["title"],
                    "start": s.isoformat(),
                    "end": e.isoformat(),
                    "allDay": bool(event.get("allDay")),
                    "organizer": "",
                    "location": "",
                    "link": event.get("link") or "",
                    "status": "accepted",
                    "source": "own",
                    "ownId": event["id"],
                    "notes": event.get("notes") or "",
                    "reminded": False,
                    "series": bool(rule),
                    "repeat": event.get("repeat") or "none",
                })
        meetings.sort(key=lambda m: (m["start"], m["title"]))
        return meetings
