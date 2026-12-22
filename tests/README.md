# Test Infrastructure

**Engine**: Godot 4.7.1 (Compatibility)
**Godot project root**: `godot/` — every `res://` path is relative to this directory.
**Test Framework**: gdUnit4 6.2.3 (tag `v6.2.3`, commit `f2e4f8679ebd28e27ef523a4fb7b09e8337bfce9`, vendored under `godot/addons/gdUnit4/`)
**CI**: `.github/workflows/tests.yml`
**Setup date**: 2026-12-22

## Directory Layout

```text
godot/tests/
  unit/           # isolated formulas, state, ownership logic (gdUnit4 suites)
  integration/    # cross-system and save/load suites (gdUnit4 suites)
  slice/          # existing standalone 215-check headless slice regression; do not edit to make a new test pass

<repo>/tests/
  README.md       # this file
  smoke/          # manual critical-path checklist for /smoke-check

<repo>/production/qa/
  evidence/       # screenshots, logs, manual sign-off (not under tests/)
```

The executable Godot test root is `godot/tests/{unit,integration}` because `project.godot` lives in `godot/`. Paths such as `tests/unit/[system]/` below mean under that Godot project root. The repository-level `tests/` stays the discoverable home for this README and smoke docs; it does not contain duplicate executable tests.

## Running Tests

Run from the repository root. Import first after a fresh checkout or a new `class_name`:

```bash
GODOT=/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path godot --import
"$GODOT" --headless --path godot -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode
```

The same two commands are in `commands.test` in `project.yaml`. `-a res://tests` discovers unit, integration and the existing slice-documentation directories; the gdUnit4 runner scans for `_test.gd` suites. To run only the new scaffold: use `-a res://tests/unit` and `-a res://tests/integration`. The existing slice regression remains independently runnable with `bash godot/tests/slice/run_all.sh` (isolated HOME/XDG wrapper; 215 assertions).

**Exit codes**: `0` all tests passed; `100` one or more failed; `101` all passed but a test leaked nodes (warning, not a failure). `103`/`104` mean gdUnit4 could not run headless or the Godot version is unsupported; `105` means a test script did not parse. `No test cases found` with exit 0 is not a pass. Run the runner with the flags above: `--ignoreHeadlessMode` is required for gdUnit4 6.x in headless mode, and `--remote-debug tcp://127.0.0.1:0` keeps script errors from stopping at Godot's interactive debugger. Expected remote-port `ERROR:` lines are harmless.

The workflow runs on Ubuntu with Godot 4.7.1 and the vendored plugin (`version: installed`), with `project_dir: ./godot/`. It uploads `godot/reports/` even on failure. The action requests `checks: write` to publish its check run. The YAML and local runner are verified; the GitHub-hosted workflow has not yet been run, and this file does not claim branch-protection enforcement.

`.dsh/scripts/test-run.sh` assumes the repository root is the Godot project root (it checks root `addons/` and imports with `--path .`). This repository nests the project under `godot/`, so invoke the configured `commands.test` or the two commands above; pass `--root godot` only if also supplying a compatible `--cmd`.

## Test Naming

Follows `.dsh/rules/test-standards.md`: Godot file `[system]_[feature]_test.gd`, function `test_[scenario]_[expected]` — for example `foundation_units_test.gd` with `test_round1_ties_go_up_at_tenth()`. Suites extend `GdUnitTestSuite`.

## Story Type → Test Evidence

| Story Type | Required Evidence | Location |
|---|---|---|
| Logic | Automated unit test — must pass | `godot/tests/unit/[system]/` |
| Integration | Integration test OR playtest doc | `godot/tests/integration/[system]/` or `production/qa/evidence/` |
| Visual/Feel | Screenshot + lead sign-off | `production/qa/evidence/` |
| UI | Retained screenshot of each screen touched | `production/qa/evidence/` |
| Config/Data | Smoke check pass | `production/qa/smoke-*.md` |

## Installing GdUnit4 (reinstall reference)

The pinned addon is present in this working tree (it has not been git-committed). To reinstall manually from a clean checkout:

1. Open Godot → AssetLib → search "GdUnit4" → Download & Install (or fetch release tag `v6.2.3`).
2. Enable the plugin: Project → Project Settings → Plugins → GdUnit4 ✓. In this repo the enabled entry is `[editor_plugins] enabled=PackedStringArray("res://addons/gdUnit4/plugin.cfg")` in `godot/project.godot`.
3. Restart the editor (or run the headless `--import` above).
4. Verify `res://addons/gdUnit4/bin/GdUnitCmdTool.gd` exists (capital U).

The vendored copy includes upstream `LICENSE`, sources, and its own test resources. Upstream tag: `https://github.com/godot-gdunit-labs/gdUnit4/releases/tag/v6.2.3`.

## CI

The workflow is configured for every push to `main` and every pull request. A red check is a merge blocker by team policy; GitHub branch protection is not configured by this repository.
