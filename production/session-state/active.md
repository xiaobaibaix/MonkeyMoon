# Active Session State — MonkeyMoon / main

<!-- STATUS -->
Epic: Technical Setup
Feature: Foundation epics 26/26 Complete; Core epics 3/3 Ready (mounting-state-machine, drag-and-snap, load-solver — stories not yet created)
<!-- /STATUS -->

<!-- CHECKPOINT -->
**Updated:** 2026-12-23
**Branch:** `main`
**Current task:** /create-epics layer: core completed — wrote production/epics/{mounting-state-machine,drag-and-snap,load-solver}/EPIC.md (TR 29/24/16; covered 19/12/6, partial 7/10/10, gap 3/2/0) and appended 3 rows to production/epics/index.md (Status Ready, Stories Not yet created). User approved writing all three in one ask (m04594); review_mode lean → PR-EPIC skipped; standard-tier gaps informational.
**Next step:** /create-stories mounting-state-machine (then drag-and-snap, load-solver); after Core stories, /create-epics layer: feature. Do NOT offer /gate-check production until Foundation + Core epics are complete (all Core stories done).
**Blocked on:** No blocking question and no open review findings. Approval is blocked only by missing screen-level UX specs needed to assess whether every game-specific pattern is present; accessibility audit, contrast measurements and real-device target tests have not run; Basic is a commitment, not Audited or Certified. Human playtest remains NOT ASSESSED. New Draft policies (IP-17, Back contract, soft-hint latch/dwell, load cue) still need owning-GDD adoption.
**Files in progress:** production/epics/{mounting-state-machine,drag-and-snap,load-solver}/EPIC.md (new), production/epics/index.md (modified); prior work remains uncommitted.
**Run result:** N/A — /create-epics only; no code run.
**Open questions:** screen wireframes/art (G-03), slice coverage (G-05), hidden-pause discoverability (G-07), modal tween (G-11), daily-only patterns (G-13), validation evidence (G-14), slice gold top marker conflict (G-15). Open Q-06..Q-10 remain in the library. Screen-shake setting, Back, hint dwell and MVP load cue now have Draft v0.2 policies.
<!-- /CHECKPOINT -->

---

## Notes

### Scene and level structure stories (2026-12-22)

- /create-stories scene-and-level-structure: 15 stories written to production/epics/scene-and-level-structure/ (7 Logic, 6 Integration, 1 UI, 1 Visual/Feel), all 20 TR-scene-level-* covered, 12 GDD ACs mapped; EPIC.md Stories table + index.md "15 stories".
- Independent stories (no unmet deps): 001, 002, 006, 015. Dependency chain: 001/002 → 003 → 004 → 005; 001 → 008 → 009/010/011/013/014/012; 006 → 007 → 012; 003 → 014.
- story-001/002/006 all edit godot/scripts/core/level_geometry.gd — must run serially; 015 touches level_validator/moon_reach (independent).

### Control manifest (2026-12-22)
- User invoked /create-control-manifest. Config: review_mode lean (TD-MANIFEST skipped), automation guided (new-file write asked and approved). No existing manifest, no epics; this is a fresh generation, not update mode.
- Source: all 9 Accepted ADRs (0001–0008, 0015; none excluded) plus project.yaml naming, technical-preferences, docs/engine-reference/godot (4.7.1). Output docs/architecture/control-manifest.md, 270 lines, Manifest Version 2026-12-22, ADRs Covered lists the nine.
- Rule counts: Foundation 32 Required / 12 Forbidden / 6 Performance / 5 Engine API; Core 29/11/5/8; Feature none (no Accepted ADR covers a Feature-layer system — section holds a placeholder note only); Presentation 13/6/5/3; Global naming 6 rows, Forbidden APIs 21 entries (filtered to 2D/project-relevant), Cross-Cutting 9, Approved Libraries 3 (gdUnit4 6.2.3 only; others unapproved).
- Global Performance Budgets table is all NOT CONFIGURED (project.yaml has no performance.* keys); ADR-derived guardrails are listed per layer and are NOT measured. No PASS/measured claim for performance, accessibility, real-window input or cross-platform storage.
- Uncommitted. No /gate-check. Suggested next per skill Phase 6: /create-epics layer: foundation, then /create-stories.

### Foundation epics (2026-12-22)
- User invoked /create-epics layer: foundation. Config: review_mode lean (PR-EPIC skipped), automation guided, docs.density balanced, story_granularity balanced, workflow standard. No existing epics — fresh generation.
- Scope: Foundation layer = #2 猴子数据模型与图鉴 (design/gdd/monkey-data-model.md) and #1 场景与关卡结构 (design/gdd/scene-and-level-structure.md), both Approved/MVP/no upstream. Order follows systems-index Recommended Design Order: monkey-data-model first, then scene-and-level-structure. Two epics, no stories created.
- Governing ADRs: #2 — 0002, 0003, 0004, 0006; #1 — 0002, 0003, 0004, 0007, 0008. Engine risk HIGH for both (Canvas/strict JSON/real-window assumptions; ADR-0008 only headless probes).
- Traceability (informational at standard tier): #2 6 covered / 10 partial / 4 gap (TR-monkey-data-002, 013, 014, 015); #1 10 covered / 9 partial / 1 gap (TR-scene-level-004). /create-stories will write ADR: N/A for gap items.
- Output: production/epics/monkey-data-model/EPIC.md (11,598 bytes), production/epics/scene-and-level-structure/EPIC.md (13,061 bytes), production/epics/index.md (2 rows). All Status Ready; Stories Not yet created. Uncommitted. Verdict COMPLETE.

### Monkey data model stories (2026-12-22)
- User invoked /create-stories monkey-data-model. Config: review_mode lean (QL-STORY-READY skipped, QA Test Cases N/A), automation guided (one batch approval ask), workflow standard, docs.density balanced, story_granularity balanced (target 5–10 stories; 11 delivered), qa.level standard.
- Decomposition: 001 MonkeyKind 资源与六种只读图鉴 (Logic, AC N1+R1, TR-001/002, ADR-0002); 002 病态有效值与取整纪律 (Logic, N2–N4, TR-004/006, ADR-0003); 003 静态锚点几何 F9 与下家上限 F7 (Logic, R2+R3+TR-007 派生, TR-007/009/015); 004 F1 有效负载、β_eff 与超载判定 (Logic, F1a/F1b/F11, TR-010/011/012); 005 F5 临界窗口 (Logic, TR-013); 006 F6 托举分担 (Logic, TR-008/014); 007 负载档位阈值与位置态值域 (Logic, TR-016/017, ADR-0006); 008 关卡 kind 与 sick 白名单校验 D10/D11 (Integration, R4/R5, TR-004/019, ADR-0004); 009 诱饵与病猴的关卡规则 (Integration, R6–R9, TR-005, ADR-0004); 010 缺键边界 D2 与 .tres CI lint (Integration, R10/R11, TR-018, ADR-0004); 011 数据驱动重测与数值白名单 lint (Integration, D1/D2, TR-003/020, ADR-0002). All 22 GDD AC bullets used once + 3 derived AC; all 20 TR covered.
- Traceability gaps TR-002/013/014/015 recorded as Traceability note in stories 001/005/006/003 and still implemented against ADR-0002/0003 rounding rules. Test paths godot/tests/unit/monkey-data-model/<slug>_test.gd (7) and godot/tests/integration/monkey-data-model/<slug>_test.gd (4).
- Output: 11 story files (47,233 bytes total), EPIC.md 77 lines with `## Stories` table, index.md Stories = 11 stories. Files uncommitted. Verdict COMPLETE; implementation NOT started.

### Story readiness — story-001 (2026-12-22)
- User invoked /story-readiness production/epics/monkey-data-model/story-001-monkey-kind-resource-catalog.md. Config: review_mode lean (QL-STORY-READY skipped — Lean mode), automation guided, workflow standard, qa.level standard.
- First pass: NEEDS WORK 20/21. Only gap: Definition of Done — Logic story had 2 ACs, minimum 3. Other checks passed (GDD refs, ADR-0002/0003 Accepted, TR-001/002 active, Manifest Version 2026-12-22 matches, Estimate M, no unresolved markers, no missing prerequisite asset; the 6 .tres paths are this story's own deliverables).
- User approved (m00645) adding one derived AC from TR-monkey-data-002 to story-001 only. Added as third checkbox in Acceptance Criteria: field whitelist id/display_name/weight/capacity/length/hand_anchors/tail_anchors/shear_factor + optional color/scene, no max_children or name field, id only the six kinds, display_name not Node.name. File now 86 lines, 3 ACs.
- Re-check: READY (21/21). No story files other than story-001 touched. Still uncommitted.
- Known for later: stories 005/006 have 1 AC, 007/008/010/011 have 2 ACs (all below the ≥3 Logic/Integration threshold) — will need same fix when /story-readiness is run on them. 002/003/004/009 have 3–4. production/sprints/ does not exist → no next-story handoff yet.

### Story 001 implementation — /dev-story (2026-12-22)
- User invoked /dev-story on story-001. Config: automation guided, workflow standard, review_mode lean, qa.level standard (Logic → BLOCKING test), testing.strict unset. Story Status set In Progress (Last Updated 2026-12-22); production/sprint-status.yaml absent → sprint status not updated.
- Primary programmer engine-programmer (subagent) implemented: godot/scripts/core/monkey_kind.gd (new `class_name MonkeyKind extends Resource`, 8 required @export fields + optional color/scene, no max_children/name); godot/data/monkeys/{normal,longtail,fat,baby,twintail,spring}.tres (GDD table values, spring shear 0.6, baby display_name 幼崽); monkey_catalog.gd rewritten (ResourceLoader.load of six .tres + static cache; get_kind returns MonkeyKind or null + structured push_error; all_ids fresh array; max_children derived); load_solver.gd + level_geometry.gd call sites follow (no formula change); tests godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd (10 test functions, 181 lines) + .uid sidecars. No Out of Scope work; no git commit.
- Lead verification: Godot 4.7.1 headless import exit 0; godot-parse-check over 5 scripts all ok exit 0; gdUnit4 res://tests/unit → 2 suites / 13 cases / 0 failures (10 new + 3 foundation); godot/tests/slice/run_all.sh → import PASS, core_resolution 70/70, ui_scene 130/130, touch_routing 15/15, main_scene 5-frame boot PASS.
- Secondary godot-gdscript-specialist read-only review: PASS. Advisories: (A1) _loaded was set before the load loop so a failed/missing .tres was cached forever → lead moved `_loaded = true` after the loop (only when all 6 loaded) and re-ran parse+unit (13/13 pass); (A2) lazy load is triggered on first use but main scene _ready→_load_level(0)→LevelJson.parse→has_kind fires at startup (acceptable); (A3) export-package inclusion of unreferenced res://data/monkeys/*.tres not verified (no export_presets.cfg; pick "Export all resources" when creating preset); (A4) MonkeyKind is a frozen-input exception to "public reads return copies" (no Resource freeze API in 4.7.1; read-only by convention + grep, no assignments found). NITs not applied.
- Run result: N/A — Logic story, no player-visible surface. Next: /story-done story-001 (lean; /code-review optional first).

### Story 001 closed — /story-done (2026-12-22)
- User invoked /story-done on story-001. Config: review_mode lean (QL-TEST-COVERAGE + LP-CODE-REVIEW skipped), automation guided, workflow standard, qa.level standard, testing.strict unset (Logic default BLOCKING).
- Verification: 3/3 ACs COVERED — AC-1 via test_six_kinds_expose_authoritative_table_values + test_spring_shear_factor_is_0_6_and_others_are_1_0 + test_max_children_is_derived_from_anchor_counts; AC-2 via test_anchor_counts_match_gdd_table; AC-3 via test_kind_fields_match_the_whitelist_only + test_catalog_lists_exactly_the_six_kind_ids. Test evidence present at godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd (10 test_* functions). Phase 3 verifies existence/coverage only; pass record comes from /dev-story (13/13 unit cases, slice regression pass).
- Phase 4: no deviations. Manifest Version 2026-12-22 matches current. TR-monkey-data-001/002 current text matches implementation. ADR-0002/0003 constraints: grep shows no assignments to MonkeyKind fields, no duplicate(true) in new code. Hardcoded values: only @export defaults in monkey_kind.gd; values live in .tres. Scope: only the story's files changed (plus *.uid sidecars and gitignored godot/reports/).
- Lean code-review question answered "No — 本 story 跳过代码审查" → Completion Notes Code Review: Skipped. User chose "Close the story" in Phase 7.
- Story file updated: Status Complete, AC checkboxes [x], Test Evidence status present, ## Completion Notes added. production/sprint-status.yaml and production/sprints/ do not exist → no sprint status update.
- Next (story-status.mjs): COMPLETE 1 of 11; first TODO is story-002-sick-effective-values-rounding.md (Ready).

### UX design (2026-12-22)
- User invoked /ux-design; chose accessibility-first lane and touch phone/H5 (m10977), Basic tier and allowed the accessibility skeleton (m10995), then approved creating the pattern library (m11130). Not an expert review or audit.
- design/accessibility-requirements.md — Committed; Basic tier; 12 required H2 sections; conditional independent audio volumes, color-as-only audit, 15-row per-feature matrix, 15-row test plan with no tests run yet. Canonical hash 77315eb68ac3be5a3423df391438ef485edfad4b.
- design/ux/interaction-patterns.md — Draft v0.3 (551 lines, 84,390 bytes; canonical hash 524ef6247e12e36fddfec5fea54e6c875e28582b). H2 sections: Overview, Pattern Catalog, Patterns, Gaps & Patterns Needed, Open Questions. 17 patterns IP-01..IP-17; H3 Animation Standards and Sound Standards are tables; 15 gaps G-01..G-15 (resolved-in-Draft markers retained) and 10 questions. v0.2 hash 10a7e39e7067fb12d4b37bc7315bb659329fb0e8 and v0.1 hash 64a2cfa821c226dac3e9d2efe4cc98665c2b9aa2 are historical.
- 2026-12-22 /ux-review verdict NEEDS REVISION, checklist 3C: 7 BLOCKING / 4 ADVISORY. v0.2 responds to the 7 blockers plus sound-table advisory: standard-control coverage register, Back/Escape contract, #4 R10 gesture ownership + layout budget, non-colour cues for disabled port and overload, ≥132px effective hit regions, IP-17 screen-shake setting toggle, Draft v0.2 load cue and hint dwell, snap-pose correction. These are Draft policies needing GDD adoption, not Approved GDD edits. Accessibility doc hash 77315eb68ac3be5a3423df391438ef485edfad4b remains Committed.
- Second 2026-12-22 /ux-review of v0.2: NEEDS REVISION — 2 BLOCKING (IP-06 missing TAP_VIEW and wrong early-move cancellation; IP-14 no latch though reload clears FailRecord) / 2 ADVISORY (IP-02 extra release requirement; SNAP_TAU wrong name). User said 有修复就修，不要再询问我.
- v0.3 fixes: IP-06 Pressed matches #4 F1 and adds explicit TAP_VIEW (1.08× zoom, 0.4 s return); IP-14 declares #13-owned session-scoped `hint_shown[level_id]` latch (not persisted, survives retry/reload); IP-02 confirms at the 2.0 s threshold without extra release; FOLLOW_TAU_SNAP name corrected and catalog IP-06 text updated. Re-review of final hash: NOT ASSESSED — 0 BLOCKING / 0 ADVISORY; previous four findings closed; one 3C item still not assessable (no screen-level UX specs).
- Validation after v0.3: H2 count/order correct, all 17 pattern H4s match catalog, all required pattern fields present, 0 malformed tables, diff --check clean. No accessibility conformance, contrast measurement, real-device test or human playtest claim; v0.3 not independently reviewed; do not rerun same inputs expecting a different verdict.
- Slice remains thin and partial: no shelf, true pause, full result reveal, hint, read-only banner/toast, device mask, audio, or screen-shake setting. Prototype gold top marker conflicts with #7 R6. Suggested next: re-run /ux-review.

### Technical Setup context (prior outputs still in working tree)
- 13 MVP GDDs Approved; stage Technical Setup after user accepted Systems Design gate CONCERNS. All nine ADRs Accepted: 0001–0008 plus 0015; architecture.md and architecture-review-2026-12-22.md present. Review verdict CONCERNS, not PASS: 307 TRs = 181 covered / 99 partial / 27 gaps. Traceability: docs/architecture/requirements-traceability.md and docs/architecture/tr-registry.yaml (version 2, 307 active rows).
- Test setup present: godot/addons/gdUnit4 6.2.3; unit tests 3/3 green via configured commands.test; slice regression 215 assertions green; tests/README.md, .github/workflows/tests.yml (not run remotely), evidence production/qa/evidence/test-setup-2026-12-22.md.
- docs/architecture/control-manifest.md present since 2026-12-22 (see Notes). No /gate-check yet. Artifact check now sees accessibility-doc and interaction-patterns PRESENT.
- First-playable slice remains a prototype: main scene godot/scenes/first_playable.tscn, 3 slice levels under godot/data/levels/slice; report production/reports/first-playable-slice-2026-12-21.md. No commits. Do not touch the user's Godot editor process.
- History pointers: earlier checkpoint archived at production/session-logs/active-state-2026-12-21-pre-systems-design.md. Review receipts/hashes must use node .dsh/scripts/review-receipts.mjs hash, never raw SHA.

### Story 002 implementation — /dev-story (2026-12-22)
- User invoked /dev-story on story-002. Config: automation guided, workflow standard, review_mode lean, qa.level standard (Logic → BLOCKING test), testing.strict unset. Manifest Version 2026-12-22 matches; ADR-0003/0002 Accepted, Last Verified 2026-12-21 = story ADR Version → trusted story summary (ADR not re-read); TR-004/006 active text matches; Story 001 Complete; production/sprint-status.yaml + production/sprints absent → sprint status not updated. Story set In Progress (Last Updated 2026-12-22).
- Brief omissions: none. Brief carried story path + TR text inline + ADR summary inline + Foundation manifest rules + naming + test path + test requirement (qa.level standard).
- Primary engine-programmer-002 (subagent) implemented: NEW godot/scripts/core/monkey_constants.gd (class_name MonkeyConstants extends RefCounted; const SICK_C=0.67, SICK_W=0.6, BETA=0.25, WIND_MULT=1.5; static effective_capacity(kind: MonkeyKind, sick: bool)->float = Units.round1(kind.capacity * (SICK_C if sick else 1.0)); static effective_weight(kind, sick)->float = kind.weight * SICK_W if sick else kind.weight; no round1 copy; Chinese ## docs incl. non-null precondition). NEW godot/tests/unit/monkey-data-model/sick-effective-values-rounding_test.gd (11 test functions) + two .uid sidecars. No change to units.gd / load_solver.gd / monkey_kind.gd / monkey_catalog.gd / .tres / scenes.
- Secondary godot-gdscript-specialist-002 read-only review: PASS; advisories applied: null precondition + usage example in docs; removed tautological test_sick_boolean_modifier_does_not_stack; renamed test_sick_helper_does_not_gate_non_normal (dropped duplicate normal assertion); comment that production F1 guard comes in Story 004. Residual notes: load_solver.gd still hardcodes 1.5/0.25/0.67 (slice, Story 004 migration); Story 011 lint must whitelist tests or exclude tests dir; ADR-0003 API doc says to_tenths vs units.gd tenths (doc drift, not this story); TR-load-solver-016 lists constant-table owner as load-solver vs #2 MonkeyConstants (traceability tension, 004 to confirm); export inclusion of .tres not verified.
- Lead verification (after polish): Godot 4.7.1 headless import exit 0; godot-parse-check over monkey_constants.gd + test → 2 ok, exit 0; gdUnit4 new test file → 11/11 pass; full res://tests → 3 suites / 24 cases / 0 failures / exit 0 (sick 11 + monkey-kind 10 + foundation 3). Subagent also ran godot/tests/slice/run_all.sh exit 0 (before polish; no slice code touched).
- Run result: N/A — Logic story, no player-visible surface. Deviations: none. Next: /story-done story-002 (lean; /code-review optional).

### Story 002 closed — /story-done (2026-12-22)
- User invoked /story-done on story-002. review_mode lean → QL-TEST-COVERAGE + LP-CODE-REVIEW skipped; /code-review not run.
- Verification: 3/3 ACs COVERED — AC-1 via test_normal_sick_effective_values_match_f2_f3 + test_healthy_kinds_keep_base_values + test_sick_capacity_rounds_once_per_kind + test_sick_weight_is_not_rounded_per_kind; AC-2 via test_round1_tie_2_25_rounds_up_to_2_3 + test_round1_tie_1_15_rounds_up_to_1_2 + test_round1_other_half_ties_round_up; AC-3 via test_three_sick_babies_sum_to_0_72_then_round_once_to_0_7. Test evidence present: 11 test_* functions; /dev-story recorded gdUnit4 24/24 passing.
- Manifest Version 2026-12-22 matches; TR-monkey-data-004/006 active text matches implementation; ADR-0002/0003 constraints: no duplicate round1 (constants only call Units.round1), helpers pure/static, test asserts resources not mutated. No deviations.
- Story file updated: Status Complete, AC [x], Test Evidence present, Completion Notes. EPIC Stories table 001/002 → Complete. No sprint status (production/sprints absent).
- Next (story-status.mjs): COMPLETE 2 of 11; first TODO story-003-anchors-and-max-children.md. User (m01049) authorized running the rest of the epic autonomously without per-step confirmation, parallel where possible.

### Story 011 closed — /dev-story + story-done (2026-12-22)
- story-011 data-driven retest + whitelist lint: added godot/scripts/core/monkey_numbers_lint.gd, godot/tools/lint_monkey_numbers.gd, fixture godot/tests/fixtures/monkey-data-model/fat-capacity-retest.json, test godot/tests/integration/monkey-data-model/data-driven-retest-whitelist-lint_test.gd (4 test_*), CI step in .github/workflows/tests.yml. AC1: fat capacity 4.0→5.0 in-memory → fixture breakpoint J_a→J_b (level_id fixture-fat-capacity-retest). AC2: whitelist lint (res://data/monkeys/*.tres + res://scripts/core/monkey_constants.gd only; semantic-context criteria, 54 files 0 failures).
- Lead verification: gdUnit4 4/4 new; full res://tests 126/126 (12 suites); lint CLI exit 0; slice run_all.sh all PASS (core 70, ui 130, touch 15, main_scene boot). story-011 → Complete with Completion Notes; EPIC Status Complete, 011 row Complete; index.md monkey row Status Complete. story-status.mjs: COMPLETE 11 of 11.
- Prior stories 003–010 all closed with the same verification pattern; each story file carries Completion Notes; EPIC Stories table all Complete. No commits made.

### Scene story-001 and 015 closed (2026-12-22)
- Parallel subagents: engine-programmer-012 (story-001) + engine-programmer-013 (story-015). Both verified by lead: scene unit suite 25/25; full res://tests 151/151 (14 suites), exit 0; parse-check ok.
- story-001: level_geometry.gd gained to_world_px/to_grid (legacy aliases kept), camera_center_y, camera_pose, usable_band; constants WATER_FROM_BOTTOM 3.6, HUD_TOP_CELLS 1.5, PLAY_BAND_BOTTOM_OFFSET 0.6, BAND_BOTTOM_UI 3.0. Test coordinate-camera-and-play-band_test.gd (14 test_*). Fixed wrong worked examples in story text: water_y=−16 → cam_y=−10.0, water_y=−1 → cam_y=5.0 (h_v=19.2).
- story-015: moon_reach.gd gained can_reach_any(level, nodes, free_ports) + docs; level_validator._can_reach_any now calls MoonReach.can_reach_any; stale comment removed; test moon-reach-ownership_test.gd (11 test_*).
- Both story files: Status Complete, AC [x], Test Evidence Present, Completion Notes; EPIC Stories rows 001/015 → Complete. No commit.
- Open objective: scene-and-level-structure 15 stories — 001, 015 done; 002, 006, 008, 003, 004, 005, 007, 009, 010, 011, 012, 013, 014 remaining.

### Scene epic batch — autonomous /dev-story run (2026-12-22)
- Per user directive (m01049) ran the remaining scene stories without per-step confirmation, in parallel batches (disjoint files) with lead verification + closure after each subagent report.
- Closed Complete: 001, 002, 003, 004, 005, 006, 007, 008, 009, 010, 011, 012, 013, 015. 014 in flight (engine-programmer-027). Full suite last green 298/298 (26 suites).
- story-011 (Visual/Feel): 3-layer static background + water/moon reflection shader + reskin; evidence production/qa/evidence/background-water-reskin{,-alt}.png + -evidence.md; lead sign-off Approved 2026-12-22. Wiring gap (bind_water/bind_moon not called by bind_level) moved into story-014 AC4 + Implementation Notes.
- story-014 was given an added derived AC4 (presentation binding on LOADED: WaterSurfaceView.bind_water; MoonView.bind_moon when moon_type/moon_pos/moon_radius present; missing moon fields tolerated).
- Deviations recorded per story: story-012 has no production ChainNode (MonkeyView Node2D owner + lazy BranchRoot_<id> placeholder Node2D; injected can_support predicate); story-004 kept legacy LevelJson.parse gates; story-005 geometry negative fixtures validated via validate_geometry directly (11 rejected early by legacy parse gates; UNDER_WATER also emits BRANCH_Y).
- Still uncommitted (no commit requested).

### Story 014 closed — scene epic complete (2026-12-22)
- story-014: LevelView gained enum LoadState { PENDING, LOADED, REJECTED }, read-only load_state, begin_load(), load_level(level, layout) (validate_geometry errors → REJECTED without binding; warning-only not rejected), reload() (REJECTED only), load_error_codes(); bind_level unchanged as low-level entry (does not drive state) and now applies presentation wiring: WaterSurfaceView.bind_water(water_y) always, MoonView.bind_moon only when moon_type/moon_pos/moon_radius present.
- Test godot/tests/integration/scene-and-level-structure/level-load-states_test.gd 9/9; full suite 307/307 (26 suites); story-014 + EPIC 014 row Complete; scene EPIC Status Complete; index.md scene row Complete. story-status: COMPLETE 26 of 26.
- story-011 sign-off: lead Approved 2026-12-22 after reviewing background-water-reskin.png and -alt.png; evidence sign-off row updated.

### Core epics (2026-12-23)
- User invoked /create-epics layer: core. Config: review_mode lean (PR-EPIC skipped), automation guided, docs.density balanced, story_granularity balanced, workflow standard. Existing Foundation epics (both Complete) left untouched.
- Scope (systems-index Recommended Design Order): #5 挂载状态机 (mounting-state-machine, order 3), #4 拖拽与吸附 (drag-and-snap, order 4), #3 承重求解器 (load-solver, order 5). All Approved/MVP.
- Governing ADRs: mounting-fsm — 0001, 0002, 0003, 0004, 0006, 0007, 0015; drag-snap — 0001, 0002, 0003, 0004, 0006, 0007, 0008, 0015; load-solver — 0002, 0003, 0004, 0008, 0015. Highest engine risk HIGH for all three.
- Traceability (informational at standard tier): mounting-fsm 19 covered / 7 partial / 3 gap (TR-mounting-fsm-003, -006, -022); drag-snap 12 / 10 / 2 gap (TR-drag-snap-008, -024); load-solver 6 / 10 / 0 gap.
- Output: 3 EPIC.md (15,777 / 14,329 / 10,992 bytes), index.md now 5 rows (3 Core appended, Status Ready, Stories Not yet created). Uncommitted. Verdict COMPLETE.
