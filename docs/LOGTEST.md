# LOGTEST: test run log

| No | Date | Command | Result | Action |
|----|------|---------|--------|--------|
| 1 | 2026-11-28 | flutter analyze (CI) | 6 infos: material.dart deprecated, job failed | Pinned the Flutter version in ci.yml |
| 2 | 2026-11-28 | flutter test | 22 passed | Committed the original app |
| 3 | 2026-11-28 | flutter test --coverage | 22 passed, coverage <97.3>% | Checked the 60% target |
| 4 | 2026-11-28 | flutter test (after UI changes) | 22 passed | Committed the custom UI |
| 5 | 2026-11-28 | flutter test (AI draft) | 22 passed | Reviewed the draft: weak checkbox finder, no confirmation check |
| 6 | 2026-11-28 | flutter test --coverage (after the fix) | 22 passed, 97.3% | Final check before the release |