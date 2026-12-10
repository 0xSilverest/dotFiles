import json
from datetime import datetime, timezone
from pathlib import Path

OLDEST = datetime.min.replace(tzinfo=timezone.utc)


def unread(folder_cache, accounts):
    try:
        data = json.loads(Path(folder_cache).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}, 0
    if not isinstance(data, dict):
        return {}, 0
    counts = {}
    last_sync = 0
    for key, account in accounts.items():
        suffix = "/" + account.directory.name + "/INBOX.msf"
        for path, entry in data.items():
            if not isinstance(entry, dict) or not path.replace("\\", "/").endswith(suffix):
                continue
            counts[key] = int(entry.get("totalUnreadMsgs", 0) or 0)
            last_sync = max(last_sync, int(entry.get("lastSyncTimeInSec", 0) or 0))
            break
    return counts, last_sync


def push_recent(recent, messages, limit=5):
    entries = {entry["id"]: entry for entry in recent}
    for message in messages:
        key = message.message_id or "%s|%s|%s" % (message.sender, message.subject, message.date)
        if message.expunged:
            entries.pop(key, None)
            continue
        entries[key] = {
            "id": key,
            "from": message.sender,
            "subject": message.subject,
            "date": message.date.isoformat() if message.date else "",
        }
    ordered = sorted(entries.values(), key=_instant, reverse=True)
    return ordered[:limit]


def _instant(entry):
    try:
        value = datetime.fromisoformat(entry["date"])
    except (KeyError, ValueError):
        return OLDEST
    return value if value.tzinfo else value.astimezone()


def gmail_new(count, seen):
    if count < seen:
        return 0, count
    return count - seen, seen
