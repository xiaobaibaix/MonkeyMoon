# Smoke Test: Critical Paths

**Purpose**: Run these 12 checks in under 15 minutes before any QA hand-off.
**Run via**: `/smoke-check` (which reads this file)
**Updated**: 2026-12-22 — first-playable thin slice (3 levels; mainline only).
**Status**: This is a manual checklist, not recorded test evidence. Human playtest is still NOT ASSESSED.

## Core Stability (always run)

1. From the repo root, run `commands.test` (isolated HOME/XDG also acceptable): headless import and gdUnit4 exit 0 with at least one example test executed; no parse errors.
2. Run the main scene `godot/scenes/first_playable.tscn` windowed: it opens on level 1 (`slice-01-first-grip`) without an engine error dialog or freeze.
3. Press, drag and release outside any target or on an empty area: the attempt is unchanged and a readable rejection hint appears.

## Core Mechanic (thin slice)

4. Only the top monkey of the 3×3 pile can be picked; dragging a lower monkey does nothing.
5. Drag the level-1 normal monkey to the branch ring: it snaps under the branch and immediately wins. The result panel shows 3 stars, used 1, remaining 0.
6. Level 2: mount the top fat monkey first, then the normal monkey beneath it. Both fit; the win panel shows used 2 and remaining 0.
7. Level 3 wrong order: pile order is fat, normal×3. Mount the fat monkey then attach normals under it. At four monkeys the branch shows the overload window (3.0 s) counting down.
8. After that window expires the joint breaks, the fall/splash plays, input locks, then the 1.8 s restore returns the monkeys to the pile. After restore the pile is fat at the bottom and three normals on top (sorted ids), so the next pick is a normal.
9. Level 3 correct order after restore: attach the three normal monkeys under the branch. The attempt wins with exactly used 3 and 3 stars; no break occurs.
10. Press “重来本关” only in a safe state: attempt state, pile, joints and windows reset; the saved best is not erased.

## Data Integrity

11. After a win, close and reopen the game (fresh process): the level-1 best remains 3 stars, and saved best reflects the higher-star/lower-used ranking. Saved data lives in the normal Godot `user://` directory.
12. With a known script or test failure, `commands.test` exits non-zero; “No test cases found” is treated as not run, never as pass.

## Performance

- On the current Apple M4 Mac only: dragging and the level-3 restore look continuous at the normal window size. Record any stutter with frame count and machine. Android/Web performance and long soak remain NOT ASSESSED.
