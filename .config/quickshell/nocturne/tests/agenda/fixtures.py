import json
from email.message import EmailMessage
from email.utils import format_datetime
from pathlib import Path

PREFS = [
    ("mail.accountmanager.accounts", "account1,account3,account2"),
    ("mail.account.account1.server", "server1"),
    ("mail.account.account1.identities", "id1"),
    ("mail.account.account2.server", "server2"),
    ("mail.account.account3.server", "server4"),
    ("mail.account.account3.identities", "id2"),
    ("mail.identity.id1.useremail", "me@work.test"),
    ("mail.identity.id1.fcc_folder", "imap://me%40work.test@imap.ionos.fr/Objets envoy&AOk-s"),
    ("mail.identity.id2.useremail", "me@gmail.test"),
    ("mail.identity.id2.fcc_folder", "imap://me%40gmail.test@imap.gmail.com/[Gmail]/Messages envoyés"),
    ("mail.server.server1.hostname", "imap.ionos.fr"),
    ("mail.server.server1.type", "imap"),
    ("mail.server.server1.directory-rel", "[ProfD]ImapMail/imap.gmail.com"),
    ("mail.server.server2.hostname", "Local Folders"),
    ("mail.server.server2.type", "none"),
    ("mail.server.server2.directory-rel", "[ProfD]Mail/Local Folders"),
    ("mail.server.server4.hostname", "imap.gmail.com"),
    ("mail.server.server4.type", "imap"),
    ("mail.server.server4.authMethod", 10),
    ("mail.server.server4.directory-rel", "[ProfD]ImapMail/imap.gmail-1.com"),
]

PROFILES_INI = """[Profile1]
Name=default
IsRelative=1
Path=old.default
Default=1

[Profile0]
Name=default-release
IsRelative=1
Path=abc.default-release

[General]
StartWithLastProfile=1
Version=2

[Install3DDF446CE6CB1A45]
Default=abc.default-release
Locked=1
"""


def write_prefs(profile, prefs):
    lines = ["// Mozilla User Preferences", ""]
    for key, value in prefs:
        lines.append("user_pref(%s, %s);" % (json.dumps(key), json.dumps(value, ensure_ascii=False)))
    (profile / "prefs.js").write_text("\n".join(lines) + "\n", encoding="utf-8")


def make_profile(root, prefs=None, ionos_unread=111, gmail_unread=4336, last_sync=1765280000):
    root = Path(root)
    tb = root / ".thunderbird"
    profile = tb / "abc.default-release"
    (tb / "old.default").mkdir(parents=True, exist_ok=True)
    ionos = profile / "ImapMail" / "imap.gmail.com"
    gmail = profile / "ImapMail" / "imap.gmail-1.com"
    ionos.mkdir(parents=True, exist_ok=True)
    gmail.mkdir(parents=True, exist_ok=True)
    (tb / "profiles.ini").write_text(PROFILES_INI)
    write_prefs(profile, PREFS if prefs is None else prefs)
    for folder in (ionos, gmail):
        (folder / "INBOX").write_bytes(b"")
    (ionos / "Objets envoy&AOk-s").write_bytes(b"")
    cache = {
        str(ionos / "INBOX.msf"): {"totalUnreadMsgs": ionos_unread, "totalMsgs": 252, "lastSyncTimeInSec": last_sync},
        str(gmail / "INBOX.msf"): {"totalUnreadMsgs": gmail_unread, "totalMsgs": 6246, "lastSyncTimeInSec": last_sync - 60},
        str(ionos / "Spam.msf"): {"totalUnreadMsgs": 9, "totalMsgs": 9},
    }
    (profile / "folderCache.json").write_text(json.dumps(cache))
    return profile


def ics(method, uid, start, end=None, tzid=None, sequence=0, summary="S", rrule=None, recurrence_id=None, extra="", dtstamp="20261201T100000Z", value_date=False):
    def stamp(name, value):
        if value_date:
            return "%s;VALUE=DATE:%s" % (name, value)
        if tzid:
            return "%s;TZID=%s:%s" % (name, tzid, value)
        return "%s:%s" % (name, value)
    lines = ["BEGIN:VCALENDAR", "PRODID:-//Test//EN", "VERSION:2.0"]
    if method:
        lines.append("METHOD:" + method)
    lines += ["BEGIN:VEVENT", "UID:" + uid, "SEQUENCE:%d" % sequence, "DTSTAMP:" + dtstamp, stamp("DTSTART", start)]
    if end:
        lines.append(stamp("DTEND", end))
    lines.append("SUMMARY:" + summary)
    if rrule:
        lines.append("RRULE:" + rrule)
    if recurrence_id:
        lines.append(stamp("RECURRENCE-ID", recurrence_id))
    if extra:
        lines += [line for line in extra.split("\n") if line]
    lines += ["END:VEVENT", "END:VCALENDAR"]
    return "\r\n".join(lines) + "\r\n"


def mbox_message(subject, sender, date, ics_text=None, status_flags=0, message_id=None, body="Hello", ics_type="text/calendar"):
    msg = EmailMessage()
    msg["From"] = sender
    msg["To"] = "me@work.test"
    msg["Subject"] = subject
    msg["Date"] = format_datetime(date)
    msg["Message-ID"] = message_id or "<%s@test>" % abs(hash((subject, sender, str(date))))
    msg["X-Mozilla-Status"] = "%04x" % status_flags
    msg.set_content(body)
    if ics_text is not None:
        maintype, subtype = ics_type.split("/")
        if maintype == "text":
            msg.add_alternative(ics_text, subtype=subtype, params={"method": "REQUEST"})
        else:
            msg.add_attachment(ics_text.encode("utf-8"), maintype=maintype, subtype=subtype, filename="invite.ics")
    raw = msg.as_bytes(policy=msg.policy.clone(linesep="\n"))
    escaped = b"\n".join((b">" + line) if line.startswith(b"From ") else line for line in raw.split(b"\n"))
    return b"From - Wed Dec  9 10:00:00 2026\n" + escaped.rstrip(b"\n") + b"\n\n"
