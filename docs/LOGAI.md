# LOGAI: AI usage log

| No | Date | AI tool | Prompt (short) | What the AI gave | What I changed / decided |
|----|------|---------|----------------|------------------|--------------------------|
| 1 | 2026-11-28 | Claude | Guide me through Lab 6 step by step; set up the folder, repo, and project | Steps for clone into the folder and `flutter create --project-name` | Followed; fixed my own accidental clone into a subfolder |
| 2 | 2026-11-28 | Claude | Give the Lab 6.1 code files (lib and test) | 5 lib files and 3 test files rebuilt from the lecture slides | Reviewed, ran analyze and the 22 tests before committing |
| 3 | 2026-11-28 | Claude | Write the CI workflow with a 60% coverage gate | ci.yml from the slides | Added to .github/workflows |
| 4 | 2026-11-28 | Claude | CI fails at Analyze: material.dart deprecated | Explained the Flutter 3.47 material_ui change; suggested pinning the CI Flutter version | Pinned flutter-version to my local version; CI turned green |
| 5 | 2026-11-28 | Claude | Make the hotel UI my own: 3 visual changes, 2 animations | Theme, banner, price card, room list styling; 3 animations | Reviewed, ran the app and the tests |
| 6 | 2026-11-28 | Claude Code (VS Code) | Write one widget test for each of AC1 to AC5 (docs/ai_prompt.txt) | 5 named tests, all passing first run; reused patterns from the existing test file | Replaced the CheckboxListTile type finder with a label finder; added a snack bar check to AC4 |