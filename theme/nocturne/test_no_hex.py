import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
QUICKSHELL = ROOT / ".config/quickshell"
SCANNED = ("nocturne", "launcher", "lockscreen", "sddm-nocturne")
SKIPPED_PARTS = {"tests", "palette"}
HEX_IN_STRING = re.compile(r"[\"']#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?[\"']")


def hex_hits(dirs):
    hits = []
    for d in dirs:
        for path in sorted((QUICKSHELL / d).rglob("*")):
            if path.suffix not in (".qml", ".js") or SKIPPED_PARTS & set(path.relative_to(QUICKSHELL).parts):
                continue
            for number, line in enumerate(path.read_text().splitlines(), 1):
                if HEX_IN_STRING.search(line):
                    hits.append(f"{path.relative_to(ROOT)}:{number}")
    return hits


class NoHexTests(unittest.TestCase):
    def test_quickshell_has_no_hex_literals(self):
        hits = hex_hits(SCANNED)
        self.assertEqual(hits, [], "\n".join(hits[:40]))

    def test_unused_lockscreen_components_removed(self):
        self.assertFalse((QUICKSHELL / "lockscreen/components").exists())


if __name__ == "__main__":
    unittest.main()
