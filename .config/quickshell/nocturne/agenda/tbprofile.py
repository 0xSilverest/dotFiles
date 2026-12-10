import configparser
import json
import re
from dataclasses import dataclass, field
from pathlib import Path

PREF_LINE = re.compile(r'^\s*user_pref\(\s*("(?:[^"\\]|\\.)*")\s*,\s*(.*?)\s*\)\s*;\s*$')
HOSTS = {"imap.ionos.fr": "ionos", "imap.gmail.com": "gmail"}


@dataclass
class Account:
    key: str
    hostname: str
    directory: Path
    sent: Path | None
    emails: list[str] = field(default_factory=list)


def find_profile(home):
    root = Path(home) / ".thunderbird"
    parser = configparser.ConfigParser(interpolation=None)
    parser.optionxform = str
    parser.read(root / "profiles.ini", encoding="utf-8")
    for section in parser.sections():
        if section.startswith("Install") and parser.has_option(section, "Default"):
            return _resolve(root, parser.get(section, "Default"), True)
    fallback = None
    for section in parser.sections():
        if not section.startswith("Profile") or not parser.has_option(section, "Path"):
            continue
        relative = parser.get(section, "IsRelative", fallback="1") == "1"
        candidate = _resolve(root, parser.get(section, "Path"), relative)
        if parser.get(section, "Default", fallback="0") == "1":
            return candidate
        fallback = fallback or candidate
    if fallback is None:
        raise FileNotFoundError("no Thunderbird profile in " + str(root))
    return fallback


def _resolve(root, path, relative):
    return root / path if relative else Path(path)


def read_prefs(profile):
    prefs = {}
    text = (Path(profile) / "prefs.js").read_text(encoding="utf-8", errors="replace")
    for line in text.splitlines():
        match = PREF_LINE.match(line)
        if not match:
            continue
        try:
            prefs[json.loads(match.group(1))] = json.loads(match.group(2))
        except ValueError:
            continue
    return prefs


def _directory(profile, value):
    if value.startswith("[ProfD]"):
        return Path(profile) / value[len("[ProfD]"):]
    return Path(value)


def accounts(profile):
    profile = Path(profile)
    prefs = read_prefs(profile)
    names = [n.strip() for n in str(prefs.get("mail.accountmanager.accounts", "")).split(",") if n.strip()]
    found = {}
    for name in names:
        server = prefs.get("mail.account.%s.server" % name)
        if not server:
            continue
        hostname = prefs.get("mail.server.%s.hostname" % server)
        key = HOSTS.get(hostname)
        if key is None or key in found:
            continue
        rel = prefs.get("mail.server.%s.directory-rel" % server) or prefs.get("mail.server.%s.directory" % server)
        if not rel:
            continue
        directory = _directory(profile, rel)
        emails = []
        sent = None
        for identity in [i.strip() for i in str(prefs.get("mail.account.%s.identities" % name, "")).split(",") if i.strip()]:
            email = prefs.get("mail.identity.%s.useremail" % identity)
            if email:
                emails.append(email.lower())
            fcc = prefs.get("mail.identity.%s.fcc_folder" % identity)
            if sent is None and fcc and "://" in fcc:
                folder = fcc.split("://", 1)[1].split("/", 1)
                if len(folder) == 2 and folder[1]:
                    sent = directory.joinpath(*folder[1].split("/"))
        found[key] = Account(key, hostname, directory, sent, emails)
    return found
