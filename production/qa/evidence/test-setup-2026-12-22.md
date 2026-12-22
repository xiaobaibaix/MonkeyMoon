# Test-setup verification — 2026-12-22

Scope: `/test-setup` for the nested Godot project at `godot/`. Approval: user selected the proposed plan in `ask_user_question` id `approve-test-setup-godot-2026-12-22`.

## Unit example (gdUnit4 6.2.3)

- Configured command: `commands.test` in `project.yaml` (import, then gdUnit4 CLI with `--ignoreHeadlessMode`).
- Headless run from the repo root with isolated, temporary `HOME`/XDG directories; exit code **0**.
- `1 suite / 3 test cases / 0 failures / 0 errors / 0 skipped / 0 orphans`, PASSED. XML: `godot/reports/report_3/results.xml` (generated, ignored by Git).
- Suite: `godot/tests/unit/foundation/foundation_units_test.gd` — round1 ties, window clamp/rounding and integer band thresholds in explicit Arrange/Act/Assert form. It is a pure unit test of `Units`.
- Failure seen before green: first run exited 100 because the fixture `0.3499999` was within the production `ROUND_EPS` of the 0.35 tie. Changed the fixture to clearly below-cutoff `0.34`; did not change `Units`. That first run was a test-fixture error, not a product-bug regression.

## Existing slice regression

- `bash godot/tests/slice/run_all.sh`: exit **0**. Import PASS; core resolution 70/70; UI scene 130/130; ScreenTouch routing 15/15; main-scene smoke boots five headless frames. Total 215 headless assertions, plus import and smoke.
- These remain standalone SceneTree scripts under `godot/tests/slice/`; they are not claimed as gdUnit4 migration or production-grade architecture.

## CI and project wiring

- Added `.github/workflows/tests.yml` with gdUnit4 action, `project_dir: ./godot/`, paths `tests/unit` and `tests/integration`, and report artifact upload. Workflow YAML parses; the GitHub-hosted workflow has **not been run**.
- Added `godot/addons/gdUnit4/` (upstream tag v6.2.3, commit `f2e4f8679ebd28e27ef523a4fb7b09e8337bfce9`) and enabled the plugin in `godot/project.godot`. Headless import succeeds; no user editor process was touched.
- `project.yaml` and `.github/workflows/tests.yml` were parsed after fixing the accidentally un-commented `project.yaml` comment lines (61–62). `git diff --check` is clean.
- `artifact-check.mjs --phase technical-setup` now lists test-setup as PRESENT; control-manifest, accessibility doc and interaction patterns remain absent, so this does not imply the Pre-Production gate passes.

## Limits

- No integration tests yet; only the unit example is claimed green. CI has not run remotely, and no actual Android/Web/export or real window/input/performance evidence is claimed.
- Human playtest remains NOT ASSESSED. The manual smoke checklist is `tests/smoke/critical-paths.md`.
- `.dsh/scripts/test-run.sh` assumes repo root is the Godot project root; this nested layout requires the configured `commands.test` direct path (documented in `tests/README.md`).
