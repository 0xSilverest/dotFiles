import re
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta, timezone, tzinfo
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

WINDOWS_ZONES = {
    "Romance Standard Time": "Europe/Paris",
    "Central Europe Standard Time": "Europe/Budapest",
    "Central European Standard Time": "Europe/Warsaw",
    "W. Europe Standard Time": "Europe/Berlin",
    "GMT Standard Time": "Europe/London",
    "Greenwich Standard Time": "Atlantic/Reykjavik",
    "UTC": "UTC",
    "Coordinated Universal Time": "UTC",
    "Morocco Standard Time": "Africa/Casablanca",
    "W. Central Africa Standard Time": "Africa/Lagos",
    "E. Europe Standard Time": "Europe/Chisinau",
    "FLE Standard Time": "Europe/Kiev",
    "GTB Standard Time": "Europe/Bucharest",
    "Turkey Standard Time": "Europe/Istanbul",
    "Russian Standard Time": "Europe/Moscow",
    "Arabian Standard Time": "Asia/Dubai",
    "India Standard Time": "Asia/Kolkata",
    "China Standard Time": "Asia/Shanghai",
    "Tokyo Standard Time": "Asia/Tokyo",
    "Singapore Standard Time": "Asia/Singapore",
    "AUS Eastern Standard Time": "Australia/Sydney",
    "Eastern Standard Time": "America/New_York",
    "Central Standard Time": "America/Chicago",
    "Mountain Standard Time": "America/Denver",
    "Pacific Standard Time": "America/Los_Angeles",
    "E. South America Standard Time": "America/Sao_Paulo",
}

DURATION = re.compile(r"^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$")


@dataclass
class VEvent:
    uid: str
    recurrence_id: datetime | None
    sequence: int
    dtstamp: datetime | None
    start: datetime
    end: datetime
    all_day: bool
    summary: str = ""
    organizer: str = ""
    location: str = ""
    description: str = ""
    url: str = ""
    conference: str = ""
    rrule: str | None = None
    exdates: list[datetime] = field(default_factory=list)
    status: str = ""
    partstat: dict[str, str] = field(default_factory=dict)


def zone(tzid):
    if not tzid:
        return _local()
    name = tzid.strip().strip('"')
    name = WINDOWS_ZONES.get(name, name)
    if name.startswith("/"):
        name = name.lstrip("/")
    try:
        return ZoneInfo(name)
    except (ZoneInfoNotFoundError, ValueError):
        return _local()


def _local():
    return datetime.now().astimezone().tzinfo


def _unfold(text):
    return re.sub(r"\r?\n[ \t]", "", text).replace("\r\n", "\n").replace("\r", "\n").split("\n")


def _split(line):
    quoted = False
    for i, ch in enumerate(line):
        if ch == '"':
            quoted = not quoted
        elif ch == ":" and not quoted:
            head, value = line[:i], line[i + 1:]
            break
    else:
        return None
    parts = []
    current = ""
    quoted = False
    for ch in head:
        if ch == '"':
            quoted = not quoted
            current += ch
        elif ch == ";" and not quoted:
            parts.append(current)
            current = ""
        else:
            current += ch
    parts.append(current)
    params = {}
    for part in parts[1:]:
        if "=" in part:
            key, val = part.split("=", 1)
            params[key.upper()] = val.strip('"')
    return parts[0].upper(), params, value


def _text(value):
    out = []
    i = 0
    while i < len(value):
        ch = value[i]
        if ch == "\\" and i + 1 < len(value):
            nxt = value[i + 1]
            out.append("\n" if nxt in "nN" else nxt)
            i += 2
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def _when(value, params):
    value = value.strip()
    if params.get("VALUE", "").upper() == "DATE" or re.fullmatch(r"\d{8}", value):
        d = datetime.strptime(value, "%Y%m%d")
        return datetime(d.year, d.month, d.day).astimezone(), True
    if value.endswith("Z"):
        return datetime.strptime(value[:-1], "%Y%m%dT%H%M%S").replace(tzinfo=timezone.utc), False
    naive = datetime.strptime(value, "%Y%m%dT%H%M%S")
    tz = zone(params.get("TZID"))
    if params.get("TZID") is None:
        return naive.astimezone(), False
    return naive.replace(tzinfo=tz), False


def _duration(value):
    match = DURATION.match(value.strip())
    if not match:
        raise ValueError("bad duration " + value)
    sign, weeks, days, hours, minutes, seconds = match.groups()
    delta = timedelta(weeks=int(weeks or 0), days=int(days or 0), hours=int(hours or 0), minutes=int(minutes or 0), seconds=int(seconds or 0))
    return -delta if sign == "-" else delta


def _event(props):
    first = {}
    for name, params, value in props:
        first.setdefault(name, (params, value))
    if "UID" not in first or "DTSTART" not in first:
        return None
    start, all_day = _when(first["DTSTART"][1], first["DTSTART"][0])
    if "DTEND" in first:
        end, _ = _when(first["DTEND"][1], first["DTEND"][0])
    elif "DURATION" in first:
        end = start + _duration(first["DURATION"][1])
    else:
        end = start + (timedelta(days=1) if all_day else timedelta(0))
    recurrence_id = None
    if "RECURRENCE-ID" in first:
        recurrence_id, _ = _when(first["RECURRENCE-ID"][1], first["RECURRENCE-ID"][0])
    dtstamp = None
    if "DTSTAMP" in first:
        try:
            dtstamp, _ = _when(first["DTSTAMP"][1], first["DTSTAMP"][0])
        except ValueError:
            dtstamp = None
    organizer = ""
    if "ORGANIZER" in first:
        params, value = first["ORGANIZER"]
        organizer = params.get("CN") or re.sub(r"^mailto:", "", value, flags=re.I)
    exdates = []
    partstat = {}
    for name, params, value in props:
        if name == "EXDATE":
            for item in value.split(","):
                if item.strip():
                    exdates.append(_when(item, params)[0])
        elif name == "ATTENDEE" and "PARTSTAT" in params:
            partstat[re.sub(r"^mailto:", "", value.strip(), flags=re.I).lower()] = params["PARTSTAT"].upper()
    conference = ""
    for key in ("X-MICROSOFT-SKYPETEAMSMEETINGURL", "X-GOOGLE-CONFERENCE"):
        if key in first:
            conference = first[key][1].strip()
            break
    try:
        sequence = int(first.get("SEQUENCE", ({}, "0"))[1].strip() or 0)
    except ValueError:
        sequence = 0

    def text(key):
        return _text(first[key][1]) if key in first else ""

    return VEvent(
        uid=first["UID"][1].strip(),
        recurrence_id=recurrence_id,
        sequence=sequence,
        dtstamp=dtstamp,
        start=start,
        end=end,
        all_day=all_day,
        summary=text("SUMMARY"),
        organizer=_text(organizer),
        location=text("LOCATION"),
        description=text("DESCRIPTION"),
        url=first["URL"][1].strip() if "URL" in first else "",
        conference=conference,
        rrule=first["RRULE"][1].strip() if "RRULE" in first else None,
        exdates=exdates,
        status=first["STATUS"][1].strip().upper() if "STATUS" in first else "",
        partstat=partstat,
    )


def parse_calendar(text):
    method = ""
    events = []
    stack = []
    props = None
    try:
        for line in _unfold(text or ""):
            if not line.strip():
                continue
            parsed = _split(line)
            if parsed is None:
                continue
            name, params, value = parsed
            if name == "BEGIN":
                stack.append(value.strip().upper())
                if stack[-1] == "VEVENT":
                    props = []
                continue
            if name == "END":
                kind = value.strip().upper()
                if stack and stack[-1] == kind:
                    stack.pop()
                if kind == "VEVENT" and props is not None:
                    try:
                        event = _event(props)
                    except (ValueError, OverflowError):
                        event = None
                    if event is not None:
                        events.append(event)
                    props = None
                continue
            if stack == ["VCALENDAR"] and name == "METHOD":
                method = value.strip().upper()
            elif props is not None and stack and stack[-1] == "VEVENT":
                props.append((name, params, value))
    except Exception:
        return "", []
    return method, events
