import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
QS = ROOT / ".config/quickshell"
PANELS = [QS / f"nocturne/{name}.qml" for name in (
    "AudioPanel", "VitalPanel", "WifiPanel", "NotificationPanel", "TrayPanel", "PlayerPicker", "CalendarPanel",
)] + [QS / "launcher/LauncherPanel.qml"]
RAIL = [QS / "nocturne/SerpentSurface.qml", QS / "nocturne/VitalPanel.qml"]


class BarBorderTests(unittest.TestCase):
    def test_panels_have_gold_focus_edge(self):
        for path in PANELS:
            text = path.read_text()
            self.assertIn("border.color: Nocturne.goldDim", text, path.name)
            self.assertNotIn("border.width: 2", text, path.name)
            self.assertNotIn("border.color: Nocturne.plum", text, path.name)

    def test_rail_has_no_old_border_colors(self):
        for path in RAIL:
            for number, line in enumerate(path.read_text().splitlines(), 1):
                if "border.color" in line:
                    for old in ("Nocturne.plum", "Nocturne.goldDeep", "Nocturne.surface3"):
                        self.assertNotIn(old, line, f"{path.name}:{number}")

    def test_rail_idle_is_quiet(self):
        lines = (QS / "nocturne/SerpentSurface.qml").read_text().splitlines()
        active = [line for line in lines if "border.color" in line and "borderActive" in line]
        self.assertTrue(active)
        for line in active:
            self.assertIn("?", line)


if __name__ == "__main__":
    unittest.main()
