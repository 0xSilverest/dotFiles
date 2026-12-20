import re
from dataclasses import asdict
from datetime import datetime, timedelta, timezone
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from dateutil.rrule import rrulestr

from ics import VEvent

IGNORED_METHODS = {"REPLY", "COUNTER", "REFRESH", "DECLINECOUNTER"}
LINK_PATTERNS = [
    re.compile(r"https://teams\.microsoft\.com/l/meetup-join/[^\s<>\"']+", re.I),
    re.compile(r"https://teams\.microsoft\.com/meet/[^\s<>\"']+", re.I),
    re.compile(r"https://teams\.live\.com/meet/[^\s<>\"']+", re.I),
    re.compile(r"https://meet\.google\.com/[a-z]{3}-[a-z]{4}-[a-z]{3}[^\s<>\"']*", re.I),
    re.compile(r"https://(?:[\w-]+\.)*zoom\.us/j/[^\s<>\"']+", re.I),
]
TRAILING = '>)".,;'
EARLIEST = datetime.min.replace(tzinfo=timezone.utc)
SERIES_EXPIRY = timedelta(days=365)
STATUS = {"ACCEPTED": "accepted", "TENTATIVE": "tentative", "DECLINED": "declined"}


def _utc_key(value):
    return value.astimezone(timezone.utc).strftime("%Y%m%dT%H%M%SZ") if value else ""


def occurrence_id(uid, start):
    return uid + "|" + _utc_key(start)


def join_link(texts):
    for text in texts:
        if not text:
            continue
        best = None
        for pattern in LINK_PATTERNS:
            match = pattern.search(text)
            if match and (best is None or match.start() < best.start()):
                best = match
        if best:
            return best.group(0).rstrip(TRAILING)
    return ""


def _rank(event, order):
    return (event.sequence, event.dtstamp or EARLIEST, order)


def _event_json(event):
    data = asdict(event)
    for key in ("recurrence_id", "dtstamp", "start", "end"):
        data[key] = data[key].isoformat() if data[key] else None
    data["exdates"] = [d.isoformat() for d in event.exdates]
    data["tz"] = getattr(event.start.tzinfo, "key", None)
    return data


def _event_from_json(data):
    data = dict(data)
    name = data.pop("tz", None)
    try:
        zone = ZoneInfo(name) if name else None
    except (ZoneInfoNotFoundError, ValueError):
        zone = None

    def load(text):
        value = datetime.fromisoformat(text)
        return value.astimezone(zone) if zone else value

    for key in ("recurrence_id", "dtstamp", "start", "end"):
        data[key] = load(data[key]) if data.get(key) else None
    data["exdates"] = [load(d) for d in data.get("exdates", [])]
    return VEvent(**data)


class InviteStore:
    def __init__(self):
        self.records = {}
        self.replies = {}
        self.zoned = True

    @staticmethod
    def key(event):
        return event.uid, _utc_key(event.recurrence_id)

    def apply(self, method, event, order):
        method = (method or "").upper()
        if method in IGNORED_METHODS:
            return
        key = self.key(event)
        current = self.records.get(key)
        if current and _rank(current["event"], current["order"]) > _rank(event, order):
            return
        cancelled = method == "CANCEL" or event.status == "CANCELLED"
        self.records[key] = {"event": event, "order": order, "cancelled": cancelled}

    def apply_own_reply(self, event, my_emails):
        mine = {e.lower() for e in my_emails}
        for email, partstat in event.partstat.items():
            if email in mine:
                key = self.key(event)
                current = self.replies.get(key)
                stamp = event.dtstamp or EARLIEST
                if current is None or datetime.fromisoformat(current["dtstamp"]) <= stamp:
                    self.replies[key] = {"partstat": partstat, "dtstamp": stamp.isoformat()}
                return

    def status(self, uid, recurrence_key):
        reply = self.replies.get((uid, recurrence_key)) or self.replies.get((uid, ""))
        return STATUS.get(reply["partstat"], "pending") if reply else "pending"

    def to_json(self):
        return {
            "records": [{"event": _event_json(r["event"]), "order": r["order"], "cancelled": r["cancelled"]} for r in self.records.values()],
            "replies": [{"uid": k[0], "rid": k[1], **v} for k, v in self.replies.items()],
        }

    @classmethod
    def from_json(cls, data):
        store = cls()
        for item in data.get("records", []):
            if "tz" not in item["event"]:
                store.zoned = False
            event = _event_from_json(item["event"])
            store.records[cls.key(event)] = {"event": event, "order": item["order"], "cancelled": item["cancelled"]}
        for item in data.get("replies", []):
            store.replies[(item["uid"], item["rid"])] = {"partstat": item["partstat"], "dtstamp": item["dtstamp"]}
        return store


def _meeting(event, start, end, status, series=False):
    return {
        "id": occurrence_id(event.uid, start),
        "title": event.summary,
        "start": start.astimezone().isoformat(),
        "end": end.astimezone().isoformat(),
        "allDay": event.all_day,
        "organizer": event.organizer,
        "location": event.location,
        "link": join_link([event.conference, event.url, event.location, event.description]),
        "status": status,
        "source": "invite",
        "ownId": "",
        "notes": "",
        "reminded": False,
        "series": series,
    }


def _occurrences(event, window_start, window_end):
    duration = event.end - event.start
    try:
        rule = rrulestr(event.rrule, dtstart=event.start)
        starts = rule.between(window_start - duration, window_end, inc=True)
    except (ValueError, TypeError):
        naive = event.start.replace(tzinfo=None)
        rule = rrulestr(re.sub(r"(UNTIL=\d{8}T\d{6})Z", r"\1", event.rrule), dtstart=naive)
        lo = (window_start - duration).astimezone(event.start.tzinfo).replace(tzinfo=None)
        hi = window_end.astimezone(event.start.tzinfo).replace(tzinfo=None)
        starts = [s.replace(tzinfo=event.start.tzinfo) for s in rule.between(lo, hi, inc=True)]
    return [(s, s + duration) for s in starts]


def _expired(event, window_start):
    rule = event.rrule.upper()
    if "UNTIL=" in rule or "COUNT=" in rule:
        return False
    stamp = event.dtstamp or event.start
    return stamp < window_start - SERIES_EXPIRY


def _overlaps(start, end, window_start, window_end):
    return start < window_end and (end > window_start or (end == start and start >= window_start))


def expand_invites(store, window_start, window_end):
    meetings = []
    overrides = {}
    for (uid, rid), record in store.records.items():
        if rid:
            overrides.setdefault(uid, {})[rid] = record
    for (uid, rid), record in store.records.items():
        event = record["event"]
        if rid:
            master = store.records.get((uid, ""))
            if master and master["cancelled"]:
                continue
            if record["cancelled"]:
                continue
            status = store.status(uid, rid)
            if status == "declined":
                continue
            if _overlaps(event.start, event.end, window_start, window_end):
                meeting = _meeting(event, event.start, event.end, status, True)
                meeting["id"] = uid + "|" + rid
                meetings.append(meeting)
            continue
        if record["cancelled"]:
            continue
        if event.rrule and _expired(event, window_start):
            continue
        if event.rrule:
            excluded = {_utc_key(d) for d in event.exdates} | set(overrides.get(uid, {}))
            for start, end in _occurrences(event, window_start, window_end):
                key = _utc_key(start)
                if key in excluded:
                    continue
                status = store.status(uid, key)
                if status != "declined" and _overlaps(start, end, window_start, window_end):
                    meetings.append(_meeting(event, start, end, status, True))
        else:
            status = store.status(uid, "")
            if status != "declined" and _overlaps(event.start, event.end, window_start, window_end):
                meetings.append(_meeting(event, event.start, event.end, status))
    meetings.sort(key=lambda m: (m["start"], m["title"]))
    return meetings
