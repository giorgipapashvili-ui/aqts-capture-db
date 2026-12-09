import re
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHANGELOGS = ROOT / "liquibase" / "changeLogs"
INCLUDE_PATTERN = re.compile(
    r"""(?m)^\s*-\s*include:\s*\n\s+file:\s*["']?([^"'\n]+)"""
)


class LiquibaseChangelogIncludeTests(unittest.TestCase):
    def test_all_include_targets_exist(self):
        for changelog in CHANGELOGS.rglob("*.yml"):
            content = changelog.read_text(encoding="utf-8")
            for included_file in INCLUDE_PATTERN.findall(content):
                target = changelog.parent / included_file.strip()
                with self.subTest(changelog=changelog, target=included_file):
                    self.assertTrue(target.is_file(), f"Missing include target: {target}")

    def test_groundwater_timestamp_trigger_is_included(self):
        trigger_changelog = (
            CHANGELOGS / "capture" / "triggers" / "changeLog.yml"
        ).read_text(encoding="utf-8")
        expected = (
            "triggerSetTimestampGroundwaterStatisticalDailyValue/changeLog.yml"
        )

        self.assertIn(expected, INCLUDE_PATTERN.findall(trigger_changelog))

    def test_groundwater_timestamp_trigger_changelog_creates_expected_trigger(self):
        trigger_dir = (
            CHANGELOGS
            / "capture"
            / "triggers"
            / "triggerSetTimestampGroundwaterStatisticalDailyValue"
        )
        changelog = (trigger_dir / "changeLog.yml").read_text(encoding="utf-8")
        sql_path = re.search(
            r"""(?m)^\s+path:\s*["']?([^"'\n]+)""", changelog
        ).group(1)
        sql = (trigger_dir / sql_path).read_text(encoding="utf-8")

        self.assertIn(
            "create trigger set_timestamp_groundwater_statistical_daily_value",
            sql.lower(),
        )


if __name__ == "__main__":
    unittest.main()
