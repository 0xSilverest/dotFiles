import email
import email.policy
import os
from dataclasses import dataclass, field
from datetime import datetime
from email.utils import getaddresses, parsedate_to_datetime
from pathlib import Path

CALENDAR_TYPES = ("text/calendar", "application/ics")


@dataclass
class Message:
    offset: int
    message_id: str
    sender: str
    subject: str
    date: datetime | None
    calendars: list[str] = field(default_factory=list)
    expunged: bool = False


@dataclass
class FileMark:
    inode: int
    size: int
    offset: int


def _header(msg, name):
    try:
        value = msg.get(name)
    except Exception:
        value = msg.get_all(name, [None])[0] if hasattr(msg, "get_all") else None
    return str(value).strip() if value is not None else ""


def _sender(msg):
    raw = _header(msg, "From")
    pairs = getaddresses([raw]) if raw else []
    if not pairs:
        return raw
    name, address = pairs[0]
    return name or address or raw


def _date(msg):
    raw = _header(msg, "Date")
    if not raw:
        return None
    try:
        value = parsedate_to_datetime(raw)
    except (TypeError, ValueError, IndexError):
        return None
    return value if value.tzinfo else value.astimezone()


def _calendars(msg):
    found = []
    for part in msg.walk():
        if part.get_content_type() not in CALENDAR_TYPES:
            continue
        try:
            payload = part.get_payload(decode=True)
        except Exception:
            continue
        if not payload:
            continue
        charset = part.get_content_charset() or "utf-8"
        try:
            text = payload.decode(charset, "replace")
        except LookupError:
            text = payload.decode("utf-8", "replace")
        if "BEGIN:VCALENDAR" in text.upper() and "END:VCALENDAR" in text.upper():
            found.append(text)
    return found


def _parse(offset, raw):
    body = raw.split(b"\n", 1)[1] if b"\n" in raw else b""
    try:
        msg = email.message_from_bytes(body, policy=email.policy.default)
    except Exception:
        return Message(offset, "", "", "", None)
    status = _header(msg, "X-Mozilla-Status")
    try:
        expunged = bool(int(status, 16) & 0x0008) if status else False
    except ValueError:
        expunged = False
    try:
        calendars = _calendars(msg)
    except Exception:
        calendars = []
    return Message(offset, _header(msg, "Message-ID"), _sender(msg), _header(msg, "Subject"), _date(msg), calendars, expunged)


def scan(path, mark):
    path = Path(path)
    try:
        info = os.stat(path)
    except FileNotFoundError:
        return [], FileMark(0, 0, 0), False
    reset = mark is None or mark.inode != info.st_ino or info.st_size < mark.size or info.st_size < mark.offset
    start = 0 if reset else mark.offset
    messages = []
    starts = []
    with open(path, "rb") as f:
        if not reset and start:
            f.seek(start)
            if not f.read(5) == b"From ":
                reset = True
                start = 0
            f.seek(start)
        position = start
        current = None
        current_start = start
        previous_blank = True
        limit = info.st_size
        while position < limit:
            line = f.readline()
            if not line:
                break
            if line.startswith(b"From - ") or (line.startswith(b"From ") and previous_blank):
                if current is not None:
                    messages.append(_parse(current_start, b"".join(current)))
                current = []
                current_start = position
                starts.append(position)
            if current is not None:
                current.append(line)
            previous_blank = line in (b"\n", b"\r\n")
            position += len(line)
        if current is not None:
            messages.append(_parse(current_start, b"".join(current)))
    offset = starts[-1] if starts else start
    return messages, FileMark(info.st_ino, info.st_size, offset), reset
