# Interaction Pattern Library: MonkeyMoon

> **Status**: Draft
> **Author**: user + ux-designer (AI-assisted)
> **Last Updated**: 2026-12-22
> **Version**: 0.3
> **Engine**: Godot 4.7.1 (Compatibility, Godot Physics 2D)
> **UI Framework**: Godot Control for HUD and menus; world-layer presentation for gameplay feedback
> **Template**: Interaction Pattern Library
> **Related Documents**: [Systems index](../gdd/systems-index.md) · [Accessibility requirements](../accessibility-requirements.md) · [Architecture](../../docs/architecture/architecture.md) · [Game concept](../gdd/game-concept.md)

**Scope and authority.** This library catalogues interaction behaviour for the 13 Approved MVP GDDs and the first-playable thin slice. The Approved GDDs remain authoritative. If a rule here conflicts with a GDD, the GDD wins and this document goes Under Revision. No screen wireframes exist yet; this is not a substitute for a screen specification. The first 2026-12-22 /ux-review returned NEEDS REVISION; v0.2 addressed those findings. The second /ux-review of v0.2 returned NEEDS REVISION (2 BLOCKING / 2 ADVISORY); v0.3 responds and has not been re-reviewed. No accessibility claim is made.

**Revision 0.3 (2026-12-22).** Corrects the IP-06 pressed/tap transition rules and adds the TAP_VIEW state; gives IP-14 an explicit #13-owned session-scoped hint latch; makes IP-02 confirm when the 2.0 s hold threshold is reached; corrects FOLLOW_TAU_SNAP naming. These remain Draft policies, subject to owning-GDD adoption.

**Revision 0.2 (2026-12-22).** Adds the standard-control coverage register, Back/Escape contract, layout and gesture ownership rules, non-colour disabled/load cues, effective hit target rules, the screen-shake setting toggle (IP-17), hint timing, wide-mask copy, a tabular Sound Standards section and the snap-pose correction. Draft policy additions are proposed interaction contracts: they do not change an Approved GDD. The owning GDD must adopt any new key or rule before implementation.

**Status legend.** **Draft** means specified from the rules and whichever slice evidence exists; it has not been validated in a shipped screen. **Stable** would mean implemented and tested in a shipped screen — there are no Stable entries yet. “Slice partial” means the first-playable prototype shows part of the pattern only and does not make it production-ready. **Under Revision** means a known conflict is open.

**Input scope.** Portrait phone, touch only (Android first; Web/H5 compatibility). The Godot project sets emulate_touch_from_mouse for desktop development, but gameplay consumes one touch grammar: InputEventScreenTouch and InputEventScreenDrag. Keyboard remapping, gamepad focus, hover tooltips and screen reader support are not promised at Basic tier.

---

## Overview

MonkeyMoon uses a very small interaction vocabulary. The player picks up the top monkey from a pile and drags it toward a port until a world-anchored target appears, releases it to mount, watches a load window play out if the joint is overloaded, and otherwise sees the chain break and the monkeys return before trying again. A win freezes a result settlement; a result panel offers only the next step. Most feedback lives in the world layer, not in HUD text. Levels 1–3 deliberately have no gameplay text labels except buttons.

This library names those reusable patterns so screens do not invent one-off widgets. Every pattern below states what the player does, what the world/UI shows, which Approved rules own the decision, and which Basic-accessibility obligations remain.

### How to use this library

1. For a new screen, start from the Pattern Catalog and reuse an existing entry. Add a pattern only when the reused entry cannot support a required state.
2. Treat **Used In** as provenance, not as a claim that the whole source system is complete. Check the owning GDD for exact formulas and timers.
3. UI and presentation read only the owning state/DTO and send intents; they never write gameplay state or recompute commit, star or lock decisions. See docs/architecture/architecture.md and the accepted ADRs.
4. Mark anything not yet implemented or validated as Draft. Update Implementation Notes with the real screen and test evidence only after /ux-review and play testing.
5. Use the Accessibility section together with [design/accessibility-requirements.md](../accessibility-requirements.md). A colour tint alone is never acceptable feedback.

### Shared rules for every pattern

- **One gesture, one outcome.** One active pointer sequence owns a drag; a second pointer must not commit a second action. Pointer cancel, focus loss and a lock rising edge abandon the gesture and return the piece, without a second logical outcome (#4 R9, R11).
- **The world decides, the UI renders.** #5 owns mount legality and state; #7 owns pool/shelf positions; #10 owns restore state and input lock; #11 owns the frozen win settlement; #12 is the only save writer. No pattern below grants UI write authority.
- **No extra gameplay HUD text.** In-run numbers are forbidden (#13 R1); only the level id from level 4 and the three-star preview are top HUD (#13 R2). Levels 1–3 have no text labels except buttons (#13 R6). System save notices are exempt (#13 R16).
- **No failure screen.** A break is shown by the fall and restore; it never shows “失败” or a retry/failure panel (#10 R9, #13 R4). A result panel appears only for a valid win (or the #19 timeout branch, outside MVP).
- **Touch and readability floors.** Effective targets are at least 48 dp ≈ 132 px at 1080×1920; critical text and stars need a dark backing or 2 px outline (#13 R7, R10). The 45 px #4 pick shape is not a sufficient hit target by itself. Each pickable pool monkey, shelf monkey and shelf slot gets an invisible hit region of at least 132×132 px centred on its body or slot, without changing visible art or #5 legality. When slop regions overlap, choose the pile-top monkey first; otherwise choose the shelf candidate with nearest centre, then lowest slot index. A monkey hit takes priority over the hidden pause band (#13 R9). Hit slop never crosses a modal, button or DeviceMask barrier.
- **Optional inputs can always be skipped.** Restore and result reveals have a no-input path; optional tapping only shortens what is already running. No timed button challenge is required.
- **Layout budget and gesture ownership.** Top HUD is confined to the top 1.5-grid band. The bottom 3.0-grid band is only for pile/shelf and necessary buttons; no persistent UI sits in the playable middle (#1 §UI Requirements; does not redefine #1 E7 moon geometry). The #13 HUD root Control is permanently mouse_filter = MOUSE_FILTER_IGNORE; only genuinely interactive children set STOP, otherwise the GUI consumes ScreenTouch and a monkey can never be picked (#4 R10). During a drag, any restore-to-original-value applies only to those interactive children. No task-panel-style popup is allowed on the drag path; if an external modal appears, cancel the drag first through #4 (no commit), then take input ownership (#4 R10; IP-05).

### Back and Escape contract

**Draft policy v0.2 — closes G-08.** This fills a gap in the Approved GDDs; it does not silently amend #13. The owning GDD must adopt this table before implementation.

| Current context | Back or Escape result | Must never happen |
|---|---|---|
| RUN or restore with no menu/result; timeout_closed false | Open the pause menu, the same entry as #13 R9. A system press opens it once. | Do not skip restore, reset windows or change used. |
| Pause menu open; no hold-to-confirm in progress | Act as 继续: close the menu and return to the prior attempt state without a game-state write. | Do not reload, clear progress or unexpectedly change input_locked. |
| Pause menu open while the 2 s clear-progress hold is active | Cancel the hold and stay in pause; progress is unchanged. | Do not treat the press as confirmation. |
| Result panel open | Ignore Back and Escape; the panel remains until Next or Retry is activated. | Never dismiss the panel or discard the frozen settlement. |
| Device mask shown | Remain masked and blocked. The operating system may close the app normally; no gameplay resumes underneath. | Never start play, open pause or reveal the world beneath the mask. |
| Settings screen (future; no screen spec yet) | Return to pause without writing settings. | Do not clear a pending save notice or apply an uncommitted toggle. |
| timeout_closed is true | No pause menu exists; the #19 timeout route is the only exit (Draft, outside MVP). | Do not reopen input or call start_restore. |

Outside taps never dismiss a modal. This contract does not add a new close button to the result panel.

---

## Pattern Catalog

| ID | Pattern Name | Category | Description | Used In | Status | Slice evidence |
|----|--------------|----------|-------------|---------|--------|----------------|
| IP-01 | Action Buttons (Primary / Secondary) | Standard control | Labelled touch buttons for result and menu actions; press-up activation; disabled state has no response. | #13 R3/R4/R9/R11/R16; #12 R11 | Draft | Partial: result and reset buttons |
| IP-02 | Hold-to-Confirm Clear Progress | Standard control / destructive | Hold 2.0 s with visible progress before clearing progress; read-only blocks it. | #13 R11; #12 R11, R15 | Draft | None |
| IP-03 | Read-Only Banner | System feedback | Persistent system message when the save is newer than the code; gameplay continues. | #13 R16; #12 R15 | Draft | None |
| IP-04 | Save Write-Failure Toast | System feedback | Non-blocking notice while a write failure is pending recovery; text, not a dialog. | #13 R16; #12 R15 | Draft | None |
| IP-05 | Modal Overlay | Standard layout | Shared modal shell for pause and result; dimmed background and blocked world input. | #13 R4/R9; #5 R13 | Draft | Partial: result overlay only |
| IP-06 | Touch Drag-to-Snap | Game-specific input | Single-finger press, tap-to-view, drag/follow, snap-pose preview, release and return-to-origin. | #4 R1–R9; #5 R11b; #7 R3–R4 | Draft | Partial |
| IP-07 | Port Target Feedback | Game feedback | Ring/ghost states for legal, overload-allowed, disabled-blocked and no-target; no commit until release. | #4 R4/R7/F4; #5 R11b | Draft | Partial; non-colour cue specified |
| IP-08 | Pool Stack and Shelf Pick | Game-specific input | Only the pile top is pickable; shelf uses six fixed slots; no labels or pickable glow. | #7 R2, R5–R6; #1 shelf_rect | Draft | Partial: pile only |
| IP-09 | Load Window Indicator | Game feedback | World-level, non-numeric warning while a joint is straining; shrinking arc plus static badge, then breaks. | #5 window rules; #3 R5; #2 F6; #13 R1 | Draft | Partial prototype ring; cue specified |
| IP-10 | Break and Fall | Game feedback | Automatic slip, fall, splash and optional FX-layer shake; input freezes; no failure panel. | #8 R1–R12; #5 R8; #10 R1 | Draft | Partial |
| IP-11 | Restore Sequence | Game feedback | Input-locked, non-modal return through four phases; optional first tap shortens remainder to ≤0.5 s. | #10 R3–R8; #13 R5; #7 R3b | Draft | Partial |
| IP-12 | Result Panel | Results | Win-only panel with three rows, stars and remaining branches; next or retry only. | #13 R3–R4, R13; #11 WinSettlement | Draft | Partial; simplified slice panel |
| IP-13 | Star Preview and Reveal | HUD/result feedback | Live HUD preview from #11 F1, frozen at win; staged result rows then star reveal; tap skips to final. | #11 F1; #13 R8, F2 | Draft | Partial: preview/record, no staged reveal |
| IP-14 | Soft Coach Hint | Feedback | One quiet ≤12-character hint after an informative-free overload restore, from level 4; never a dialog. | #13 R14; #10 R12/F4; #19 R12 | Draft | None |
| IP-15 | Hidden Pause and Menu | Navigation / overlay | No visible button: system Back or 0.5 s hold in an edge band opens the pause menu; unsafe exit is disabled. | #13 R9; #10 R1b/R1c; #12 R11 | Draft | None (slice has a temporary restart button) |
| IP-16 | Device Form Mask | System / layout | Full-screen portrait/width explanation that blocks play on a landscape or wider-than-9:16 display. | #13 R12; #1 E6 | Draft | None |
| IP-17 | Screen-Shake Setting Toggle | Standard control / Settings | A settings toggle, default on; turning it off zeroes FX shake only and preserves timing and every other cue. | #8 R7; #12 R10; accessibility Basic | Draft | None |

---
## Patterns

### Standard Control Patterns

#### IP-01 — Action Buttons (Primary and Secondary)

**Category**: Standard control / Input
**Status**: Draft (slice evidence: partial)
**Used In**: #13 R3, R4, R9, R11, R16; #12 R11; #11 result actions.

**When to Use**: A visible, labelled action in the result panel or pause menu, such as 下一关, 重玩本关, 继续, 重开本关, 设置, 清除进度 or 退出本关. Use one Primary per surface; all alternatives are Secondary.
**When NOT to Use**: Do not replace the drag-and-snap release, the restore tap or the hidden pause gesture with a button. Do not add a “失败/重试” button on a break; restore is automatic. Do not show more than one Primary at once.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Default | Label visible; Primary uses the higher-weight filled style, Secondary the outline style. Position, fill and outline distinguish them without colour. | — | — | — | Optional #16 only |
| Pressed | A distinct press state inside the hit area; do not scale the text below readability. | Touch down then release inside the same target | Activate on release; releasing outside cancels. One activation per press. | Immediate feedback; no hold threshold | Optional #16 only |
| Disabled | Disabled drawing plus the reason text where required (read-only clear-progress reason, #13 R16). No press state. | Touch | No response; zero writes. Exit is gated by #10 R1c. | — | — |
| Busy / guarded | Optional brief blocked-press state after activation to prevent a double submit. | Repeated touch | Ignore while the transition is in flight. | Follows the owning transition | — |

**Accessibility**: Effective target at least 132×132 px (use invisible padding when the visible glyph is smaller). Label contrast and size follow the accessibility document. Disabled state must be visible beyond colour alone. Hover, Tab focus, gamepad focus and screen-reader roles are not goals at Basic touch tier; do not advertise them.

**Implementation Notes**: Use real Button nodes in .tscn with theme/style boxes; no runtime creation for fixed screens. This is the approved UI layer, not game state. The first-playable slice uses buttons for result actions and a temporary visible reset — do not treat the latter as the approved pause entry.

#### IP-02 — Hold-to-Confirm Clear Progress

**Category**: Standard control / Destructive input
**Status**: Draft (slice evidence: none)
**Used In**: #13 R11, R9; #12 R11, R15.

**When to Use**: Only for the irreversible “清除进度” action inside the pause menu. The long hold distinguishes a destructive reset from an ordinary tap.
**When NOT to Use**: Never for 重开本关, 下一关, 重玩本关, or any ordinary confirm. Do not use it as a general dialog button. Do not offer it when SaveStore.mode is READ_ONLY.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Idle | Labelled “清除进度”; normal Secondary/destructive presentation. | Touch down | Begin tracking; no write yet. | — | Optional #16 only |
| Holding | Show a non-colour progress fill/ring plus a short “继续按住” label. | Continue holding inside the target | Update progress; confirm in the same frame the continuous hold reaches 2.0 s. An earlier release, pointer cancellation or leaving the target aborts with no write. | 2.0 s total, held continuously | Optional #16 only |
| Completed | Progress reaches full; show completion text. | Threshold reached; releasing is not required | Call #12 R11 once at the threshold: default save, keep settings. Any later release or continued hold does not call it again. No further confirmation dialog. | 2.0 s | Optional #16 only |
| Disabled / read-only | Disabled presentation with the read-only reason from #13 R16. | Touch | No hold starts and no write occurs. | — | — |
| Cancelled | Progress clears; button returns to idle. | Release, pointer cancel or leave target before completion | Nothing written; pause remains open. | Immediate | Optional #16 only |

**Accessibility**: Long hold is a motor barrier for some players; this is an optional destructive system action, not the only route to any content. Basic does not require an alternative hold setting; record it in Known Intentional Limitations. The progress bar must use shape/length and text, never colour alone. The effective target is at least 132×132 px and the hold must not be interrupted by tiny finger tremor inside that target.

**Implementation Notes**: Completion goes through SaveStore (#12 R11), which preserves settings and rebuilds the default save. Where the UI goes after success is a screen-flow question (see Open Questions); no new state is invented here. Not implemented in the first-playable slice.

#### IP-03 — Read-Only Banner

**Category**: System feedback
**Status**: Draft (slice evidence: none)
**Used In**: #13 R16; #12 R15.

**When to Use**: SaveStore.mode is READ_ONLY because the on-disk version is newer than this build. Show the persistent system banner once the load is known; gameplay can continue but progress will not be saved.
**When NOT to Use**: Never for a transient write failure (use IP-04). Never as a replacement for a modal, and never on a healthy save. Do not block gameplay or call it a failure screen.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| READ_ONLY | Persistent high-contrast banner with the required text: “游戏已更新：只读模式，进度不会保存”. Place inside the safe area and keep critical controls clear. | — | Banner appears after the save mode is known; gameplay continues. Clear-progress button is disabled with a reason. | Until the mode changes or app restart; no auto-dismiss | No audio cue required |
| Normal | No banner. | — | — | — | — |

**Accessibility**: Text contrast and backing follow the accessibility document. The banner is system-level and does not count as the level HUD’s limited text allowance (#13 R6, R16). It must not be dismissible-only or colour-only; it must stay readable without relying on a warning icon. Because it is persistent, no timing burden is introduced.

**Implementation Notes**: Read SaveStore.mode, write_failed and write_recovered; do not infer read-only from a failed write. Placement and line wrapping are not fixed in the approved GDD (see Gaps). Not implemented in the first-playable slice.

#### IP-04 — Save Write-Failure Toast

**Category**: System feedback
**Status**: Draft (slice evidence: none)
**Used In**: #13 R16; #12 R15.

**When to Use**: A normal read-write save attempt fails (I/O error, no permission, no space). Show one non-blocking toast with the required text: “进度暂未保存，稍后会重试”.
**When NOT to Use**: Not for READ_ONLY (use the persistent banner IP-03), not for a user cancellation, and not as a blocking error dialog. The toast must not interrupt play or become the only place the player can learn about unrecoverable loss.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Hidden / healthy | No toast. | — | — | — | — |
| write_failed | One non-modal toast, explicit text; place away from core controls and the target path. | No required input | Show once for this failure period; saving may retry in the background. | Stays until write_recovered; not a 5 s generic auto-dismiss | No mandatory audio |
| write_recovered | Remove toast. | — | Hide after a successful save; do not re-show on every retry. | Immediate | — |

**Accessibility**: Use explicit text, not colour/icon only. Keep it readable for the whole failure period and do not make it flicker on every retry. The text must not overlap the drag path or the two HUD corners. Background retry continues; the toast has no action button in the approved rule.

**Implementation Notes**: Observe write_failed and write_recovered from SaveStore (#12 R15). The string above is the approved #13 R16 wording; do not substitute “保存失败” alone. The GDD calls this a toast but requires it to disappear only after recovery — treat it as a persistent pending-state notice, not a five-second auto-dismiss. Not implemented in the first-playable slice.

#### IP-05 — Modal Overlay

**Category**: Standard control / Layout
**Status**: Draft (slice evidence: partial)
**Used In**: #13 R4, R9; result panel and pause overlay.

**When to Use**: A pause menu or a valid result panel must take input ownership while background play is blocked. The modal Panel is inside a full-screen dim layer; both the pause menu and result panel reuse this shell.
**When NOT to Use**: Do not use for the non-blocking save banner/toast. Never show a modal for a chain break, restore, or failure (#10 R9, #13 R4). A broken state is not a result.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Opening | Overlay dims the world; panel is above HUD/world and inside the safe area. Exact tween is a screen-spec decision. | Set by the owning state transition | World touch input is blocked from the first frame; modal controls are the only active targets. | Screen-spec value; do not infer from generic template timings | Optional #16 only |
| Active | Panel contains its title/content and actions. Background is visibly inactive; dim does not imply “tap outside to close”. | Touch inside the modal | Only declared buttons/targets respond. The world behind does not pick or drag. | While the state lasts | Optional #16 only |
| Closing / replaced | Remove the overlay on the owning transition. | Primary/Secondary action | Continue/reload/return or next/retry as appropriate; never reopen a closed win panel by a repeat event. | Follow the owning transition | Optional #16 only |
| Not dismissible | Result panel and mandatory timeout dialog (timeout is non-MVP). | Outside tap, Back or Escape | Outside tap never dismisses. Back/Escape follows the Back and Escape contract: result ignores it; pause may close as 继续 or cancel an active hold. | — | — |

**Accessibility**: Every modal has a visible title; never rely on the dim alone to explain the state. Touch targets follow IP-01. Basic tier promises touch only: implement input ownership and a clear title, not a keyboard Tab trap, screen-reader dialog role or focus-return announcement. Palette and contrast must survive the dim layer. Animations must not flash or be the only state cue.

**Implementation Notes**: Use the actual scene nodes UILayer/UI/PauseMenu and the result panel under the UI layer (#1 SL9, #13 R12). In the first-playable slice the ResultModal is a dim overlay with a Panel inside; treat that as partial evidence. No pause scene is implemented there.

### Standard Control Coverage Register

Closes the 3C missing-controls finding. Each standard control family is either implemented by a named pattern or explicitly not applicable to the approved MVP touch surfaces. An N/A is a scope decision, not an omitted pattern: revisit it in the same change that adds a screen needing that control. Audio volume is conditional because the 13 MVP GDDs require no audio.

| Control family | MVP decision | Pattern / source |
|---|---|---|
| Button variants | Primary and Secondary, pressed and disabled; no third style on a surface | IP-01 |
| Toggle | Required for screen-shake; on/off shown by text plus shape | IP-17; #8 R7 |
| Slider | N/A in MVP: no settings screen is specified and audio/volume belongs to Draft #16. If audio ships, Basic tier requires independent volume sliders; author them then. | #12 R10; accessibility Basic |
| Dropdown | N/A: no selection list or changer | Scope |
| List | N/A: result rows are read-only text, not a selectable list | IP-12 |
| Grid | N/A as a HUD widget: pool and shelf are world objects with direct touch | IP-08 |
| Modal | Pause menu and result panel use the shared shell and own input | IP-05 |
| Dialog | N/A: destructive clear uses hold-to-confirm, not a system dialog | IP-02 |
| Toast | Save write-failure notice only; stays until recovery | IP-04 |
| Tooltip | N/A on touch: no hover-only meaning. Optional coaching uses the transient soft hint | IP-14 |
| Progress bar | Hold-to-confirm fill only; a numeric load bar is forbidden in RUN | IP-02, IP-09 |
| Input field | N/A: no text entry | Scope |
| Tab bar | N/A: pause is a list, not tabs | IP-15 |
| Scroll | N/A: no scroll container; the 1080×1920 safe layout must fit | #13 R7, R12 |
| Keyboard focus / screen reader roles | N/A at Basic touch tier; system Back/Escape is still handled by the Back contract | Input scope |

### Game-Specific UI Patterns

#### IP-06 — Touch Drag-to-Snap

**Category**: Game-specific / Direct manipulation
**Status**: Draft (slice evidence: partial)
**Used In**: #4 R1–R11; #5 R11b; #7 R3–R4; #8 R9; #10 R8–R8b.

**When to Use**: The only pickup and mounting gesture. Touch the top pool monkey once, hold briefly, drag its body, and release over a target ring; the ghost shows the snapped child centre. A chain-tip on the shelf or a mounted tip may also be dragged only when #5.can_pick is true and the owning rules permit detach. Do not add a second gesture, a rotation control, a mouse-only path or a click-place mode in MVP.
**When NOT to Use**: Do not use for pause edge hold, restore tap, result tap or button actions. Do not start when input_locked, terminal_won, break_pending, timeout_closed, or when the node is not the pile top / is locked / protected.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Idle | Pool/shelf shows the body only; no pickable highlight or numerical labels (#7 R6). | Touch down inside the effective target of the top node | Enter PRESSED; do not call can_pick for a locked gesture. | — | Optional #16 only |
| Pressed | Body may show a small lift/follow cue without revealing hidden statistics. | Hold while displacement stays ≤ 8 px, or keep pressing after moving farther. | After PICK_HOLD 0.15 s validate can_pick; a non-eligible press cancels. Staying pressed with displacement > 8 px after the hold threshold enters Dragging; moving outside the deadzone before that threshold does not by itself cancel. Release ≤ 8 px enters Tap View regardless of hold time; release > 8 px before PICK_HOLD cancels as a fast swipe. | PICK_HOLD 0.15 s; DEADZONE 8 px | Optional #16 only |
| Tap View (TAP_VIEW) | Brief 1.08× tap-view enlargement then return toward the prior view; no text and no controls. Never used for the locked-period restore tap, which only forwards #4 → #10.on_restore_tap(). | Release with displacement ≤ 8 px at any hold duration while not locked | One visual acknowledgement only; return to Idle after 0.4 s. No commit, no mount candidate and no gameplay write. | Zoom 1.08×; return/回望 0.4 s | Optional #16 only |
| Dragging | Body follows pointer with critical-damped FOLLOW_TAU 0.06 s; a ghost at snap_pose(port, child_kind) appears when a valid target is active. Max visual lag limits how far the body can trail. | InputEventScreenDrag, one active pointer | Each frame scan #4 all_ports; early is_legal then one commit_check per candidate; do not solve or write in candidates. #7 records Dragging once. | Real-delta visual follow; visual gap can be up to MAX_LAG | Optional #16 only |
| Snap entered | Ring and ghost invite release; visual body eases toward the child-centre snap pose with FOLLOW_TAU_SNAP 0.04 s. | Continue moving | Hysteresis keeps the old active port to SNAP_EXIT 0.8 grid, then may choose by d + ANGLE_BIAS × (absolute angle delta in degrees / 90°) among candidates within SNAP_ENTER 0.6 grid. | Immediate state; no dwell required | Optional #16 only |
| Disabled blocked (grey tone optional) | Only for d ≤ SNAP_ENTER and commit_check false with NO_PORT or PORT_TAKEN. Draw a high-contrast broken ring with one gap and a diagonal slash through a crossed-out ghost outline; the shape, not grey alone, carries the meaning. | Continue moving or release | Does not commit; release cancels by R7. CYCLE, NOT_MOUNTED, PROTECTED, TERMINAL and is_legal false are not grey. | While condition holds | Optional #16 only |
| Release accepted | Successful snap lands at the child centre; no spring back. Overload-allowed (OVERLOAD_WARN) still lands and enters a load window. | InputEventScreenTouch release | Re-run R4 once at the same-frame visual body; if d ≤ SNAP_ENTER and commit_check.ok, call #5.commit with that same checked result. Replacing uses joint_of(dragged), new mount null. | Same frame | Optional #16 only |
| Release rejected / cancelled | Return smoothly to drag origin with no success landing; reject shake is reserved, not for every failure. | Release outside snap, pointer cancel, focus loss, lock rising edge, BROKEN, independent WinEvent | No second outcome; #7.record_drag_canceled once except success. Losing lock suppresses entered gesture until all fingers are up. | Reject shake 0.3 s where allowed; return duration per #4 tuning | Optional #16 only |
| Interrupted | No ghost or active ring remains; see IP-11 during restore. | Locked-period release ≤ DEADZONE | Only #4 forwards #10.on_restore_tap once; over deadzone or held across unlock is discarded. | — | — |

**Accessibility**: This is the highest-risk pattern for motor accessibility. Every pickable pool monkey and shelf target has an invisible hit region of at least 132×132 px (see Shared rules); the visible 45 px pick shape is not the hit target. The 8 px deadzone is smaller than a fingertip; do not add a second precision requirement. The blocked state now has the non-colour broken/crossed-ring structure specified in IP-07, so it no longer relies on grey alone. The slice implements press/drag/release and a hover ring but not the full pick-hold, hysteresis, angle bias, clamping, or accessibility treatment; it is not production evidence.

**Implementation Notes**: #4 is the sole input router. Consume only InputEventScreenTouch and InputEventScreenDrag (emulate_touch_from_mouse is for development); ignore mouse-button double paths and index > 0 as a new pick. #4 never writes #5 state. First-playable SliceBoardView.pointer_press/drag/release calls AttemptRuntime; this simplified path does not encode all Draft rows above. See Gaps G-01, G-06 and G-15.

#### IP-07 — Port Target Feedback

**Category**: Game feedback / Affordance
**Status**: Draft (slice evidence: partial; non-colour cue specified)
**Used In**: #4 R4/F2, F4; #5 commit_check; #1 port anatomy; #9 reach.

**When to Use**: While a dragged monkey is within SNAP_ENTER of any port, show per-port readiness as a world-anchored ring plus a ghost of the child centre. The actual ring sits at the port contact point anchor_grid; the ghost sits exactly at snap_pose(port, child_kind), the child centre (GDD #4 §F2, ghost_pos). They must not be conflated.
**When NOT to Use**: Do not show port labels or numeric loads to the player in MVP. Do not add a targeting reticle for a chain-jump or free placement. Do not treat a ring as a commit; only release commits.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| No target | No ring or ghost for that port. | Drag scans | None. | — | — |
| Legal candidate | Continuous legal ring and uncrossed circular ghost at the child centre. | Pointer near active port | Candidate only; no state write until release commit_check and #5 commit. | Immediate each frame | Optional #16 only |
| Overload allowed | Same continuous legal ring with a heavier inner stroke and a plain triangular caution badge beside the ring (shape, not colour alone). #5 gives OVERLOAD_WARN but ok true. Do not block or shake. | Release | Mounts; #5 opens the load window and the IP-09 cue. Optional #14 expression is Vertical Slice, not MVP. | — | Optional #16 only |
| Disabled blocked (grey tone optional) | ONLY NO_PORT or PORT_TAKEN, and only within SNAP_ENTER. Broken ring with a single gap and diagonal slash; crossed-out ghost outline. A continuous ring is legal; a broken/slashed one is not. | Drag/release | No commit; release cancels. CYCLE, NOT_MOUNTED, PROTECTED, TERMINAL do not become grey. | While within entry radius | Optional #16 only |
| Occupied / hidden illegal | all_ports includes occupied and illegal ports, but #4 suppresses their candidate decorations except the grey subset above. | — | No new target, no score. | — | — |

**Accessibility**: v0.2 closes the colour-only G-01 gap with shape cues derived from #4 R7. NO_PORT/PORT_TAKEN uses a broken ring with a gap and diagonal slash plus a crossed-out ghost outline; colour is only supplementary. Legal is continuous, overload adds a heavy inner stroke plus a triangular badge. Ghost and ring contrast against sky/water must reach 3:1 non-text and any text must reach 4.5:1 (#13 R10). Do not rely on #14 sick facial expression for MVP meaning. These are Draft policy, not measured art.

**Implementation Notes**: Candidate feedback is derived from the single #5.commit_check result, never recomputed in the view. The slice's hover dictionary and custom-drawn rings are evidence of implementation feasibility only, not approved art. The v0.2 shape/gap rules are Draft policy; exact art and measured contrast remain screen-spec work (G-03).

#### IP-08 — Pool Stack and Shelf Pick

**Category**: Game-specific input / World layout
**Status**: Draft (slice evidence: partial; pile only)
**Used In**: #7 R2, R3, R5–R7, F2; #1 SL7–8, F6; #4 R2, R14.

**When to Use**: Players pick only the top of a single pile by array order, not by geometry. After mounting, a valid chain-tip may be put on an empty shelf slot (six slots: three columns by two rows). No labels, star ratings, category colour chips or pickable glow are allowed: silhouette, sick presentation and the actual body are the identification cues.
**When NOT to Use**: Do not model an empty hole as pickable; remaining monkeys reflow down the pile. Do not add a swap/merge interaction or shelf auto-eviction. The slice only implements the pile and a simplified top marker, so shelf and tuck behaviour remain Draft.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Pile stack | One readable silhouette column behind the pile_rect; top node is the only pickable one. No tag, number, highlight or class swatch. | Touch top node | #4 can_pick checks blocked_by, state, lock, protect and freeze. Only pile_stack.back passes. | Immediate | Optional #16 only |
| Removed top | Remaining pile preserves relative order; monkeys settle downward to their arrangements. | Drag starts | #7 records Dragging; no gap slot to pick. | Visual settle per screen-spec (not fixed here) | Optional #16 only |
| Shelf staging | Six world slots with three columns and two rows, bottom row 0; empty slot is additive in the legal area. | Drag a permitted tip; release on an empty slot | #4 calls #7.shelf_drop(node, slot); validation order is INVALID_NODE → INVALID_SLOT → same slot no-op accepted → SHELF_FULL → SLOT_TAKEN. Slot index is 0..5 from geometry. | Same frame | Optional #16 only |
| Shelf full | No eviction or replacement; shake/quiet rejection per #7 response. | Release | No write; return origin. | Per drag return/small shake | Optional #16 only |
| Slot taken | The requested slot is not replaced. | Release | No write; return. | — | Optional #16 only |
| Restoring to shelf | During PHASE1–PHASE3 only the shelf monkeys remain positioned and show SHELF_ALPHA 0.45; PHASE4 restores full opacity. Empty shelf changes nothing. | None | #7 restores shelf snapshot after RestoreFinished, HUD only fades labels/stars. | 1.8 s normal; 1.4 s if empty subtree | — |

**Accessibility**: Six-slot shelf hit regions are smaller than 48 dp unless enlarged; provide invisible hit slop to 132 px where a shelf pick is allowed. Do not use colour to distinguish kinds; silhouettes and body shape carry identity. A sick marker (Draft #14) is not an MVP commitment. During restore, do not hide the whole monkey layer — players need to see where monkeys return. The slice's gold top marker is prototype-only and conflicts with #7 R6 if copied to production: remove it or replace it with a non-highlight cue reviewed under /ux-review.

**Implementation Notes**: #7 is the sole writer of position states and pile/shelf membership. Shelf drop has several zero-write rejections; do not consume a drag with a write on rejection. In the first-playable slice only the pile exists, no shelf; the pool click target radius is larger than the 45 px pick radius but has not been measured against the 132 px accessibility target.

#### IP-09 — Load Window Indicator

**Category**: Game feedback
**Status**: Draft (slice evidence: partial prototype ring only)
**Used In**: #5 window rules, R7; #3 R5; #2 F6; #13 R1; #14 (Draft, non-MVP).

**When to Use**: After a successful mount with #5 state STRAINING, show a world-anchored, non-numeric cue that this joint has a finite overload window. The cue is feedback for an already-decided state; it must never be a second rule. **Draft v0.2 minimum cue (owner adoption required):** a dark, high-contrast ring at the joint with a static triangular strain badge; the ring's unbroken arc shrinks with window_left and the badge stays until the joint clears it. This uses shape and arc length, not colour or motion alone, and does not promote #14 expression into MVP. Lightly warn that the joint is under strain; when the window hits zero #5 breaks it at once.
**When NOT to Use**: Do not show a number or timer text; #13 R1 forbids in-run numbers (unless daily #19, outside MVP). Do not use a red countdown dialog or block the next pickup; #5 allows continuing commits. Do not use a face/expression state from #14 in MVP; it is Vertical Slice. Do not show stable joints as strained.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| STABLE | No overload ring; normal joint line. | — | — | — | Optional #16 only |
| STRAINING entering | Attach the draft cue from the first STRAINING frame: a 2 px-minimum high-contrast ring plus a static triangular badge. The unbroken arc starts at the full window arc. | Continue drag/commit | #5 owns timer; #3 shows band and can pre-warn, but does not open/close window. A still-overloaded joint keeps existing window_left; no reset. | window_of = round1(clamp(3.5 − 2.0 × (L_eff/C_eff − 1), 1.2, 3.5)) s | Optional #16 only |
| STRAINING ongoing | The ring arc shrinks as window_left decreases. The static triangular badge plus the gap in the ring remain a motion-independent shape cue. | New commits | First time overload gets full T; already STRAINING keeps old window_left; returning STABLE clears to 0. | Fixed logical tick 1/60; frozen while input_locked/terminal_won/break_pending/timeout_closed | Optional #16 only |
| Zero left | Ring empties then #5 breaks only the first joint in sorted order (window_left asc, depth asc, id asc). | — | No extra confirmation; BreakEvent goes to #8. | Same tick | Optional #16 only |
| Restore/reset | No old ring survives. New attempt clears state/window. | — | #5 clears windows at R14/reset. | — | — |

**Accessibility**: A shrinking coloured arc alone would be colour-only and motion-only. v0.2 therefore requires the ring, the static triangular badge and an unbroken-to-broken arc shape; no pulse or flash is required. The badge exists only while STRAINING and must meet 3:1 non-text contrast against sky/water and the ring. Do not make the warning a rapid tap demand; the player can continue or stop. This is Draft policy, not approved art or evidence: #13 leaves visual load expression to #14 (Draft, not MVP), the slice shows a prototype ring, and real-level attention/readability remains unverified (G-02). Do not claim the MVP has completed the feedback-delivery Pillar.

**Implementation Notes**: The ring reads #5 window_left and the latest #3 JointEval; the presentation never recalculates T. The slice owns window timing inside AttemptRuntime, which is prototype evidence only and not the accepted controller split. Record #6's offline solver excludes supporter model, so a solved optimal may be conservative.

#### IP-10 — Break and Fall

**Category**: Game feedback / Failure presentation
**Status**: Draft (slice evidence: partial)
**Used In**: #8 R1–R12; #5 R8; #10 R1; #13 R5.

**When to Use**: The instant a chosen overload joint reaches zero window and #5 emits BreakEvent. The player sees a natural slip and fall, a water splash, and (unless disabled) a small FX-layer shake. This is automatic, not a player action. Do not use for a cancellation, invalid port, loss of focus or leaving a level.
**When NOT to Use**: Never show a fail/retry dialog, life count, score penalty or run-end card. Do not mark the win path as a failure. Do not make camera motion: #1 camera is fixed and never shakes or zooms.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Broken frame | Broken joint and subtree marks; whole loaded subtree is already BROKEN; no window ring survives. | Input frozen by #5 break_pending; current drag cancels first. | #5 makes state and BreakEvent; only first joint this tick chooses break. #8 receives logical break, no extra state authority. | Same tick | Optional #16 only |
| Slip | Anchors open; monkeys slip and do not begin moving for SLIP_DURATION. | None | Presentation delay only; no extra logical tick outcomes. | 0.3 s | Optional #16 only |
| Fall | Subtree falls toward water_y; h = max(0, minimum subtree y − water_y). | None | Pure FX; no second break/win/used changes. t_fall = 0 if h≤0 else clamp(sqrt(2h/g), 0.15, 1.2) with g=9.8 grid/s². | Variable; max 1.2 s plus slip/splash | Optional #16 only |
| Splash and handoff | 0.15 s splash at water contact; child droplet/splash radius uses radius .4–2.4 grid. | None | On water frame FIRST #10.start_restore(evt), then same-frame FallFinishedEvent. If rejected (timeout), no retry. | 0.15 s splash runs in parallel with restore phase 1. | Optional #16 only |
| Shake | FX layer offset only, never Camera2D. amp_px = min(8, 1.5 × sqrt(subtree_node_count)). Default on; the IP-17 screen-shake setting turns it off via amp_px = 0. | None | Slip/splash/timing remain when off. | fixed 0.4 s, ease-out; not a mandatory cue | Optional (shake has no audio) |
| Empty subtree | No monkeys fall and no FallFinishedEvent. | None | After 0.2 s emits RestoreTrigger(EMPTY_SUBTREE) and starts from PHASE2; normal data should not hit this. | 0.2 s plus restore 1.4 s | Optional #16 only |

**Accessibility**: Screen-shake off is an approved #8 R7 Basic commitment and its IP-17 Draft setting contract; neither a settings screen nor the slice implements it. Shake is small and <1 s but avoid making it the only cue that a break is happening: the visible fall and state text/symbol must carry it. Use motion reduction only for this approved setting; a general low-motion mode is Standard and outside current commitment. Do not animate rapid luminance flashes. Splash purely FX must not become the only evidence for players with low vision; broken joint gap and falling route visible in world.

**Implementation Notes**: #8 is a pure FX/time consumer of one BreakEvent; it never writes chain/used/win. The slice compresses timing to a .45 s delay and simplified restore start; treat those as partial prototype shortcuts. No production hook for audio (#16 Draft) exists here.

#### IP-11 — Restore Sequence

**Category**: Game feedback / State transition
**Status**: Draft (slice evidence: partial)
**Used In**: #10 R1–R8b; #13 R5; #7 R3b; #8 R5.

**When to Use**: After #8's water-contact FallFinishedEvent, or after the 0.2 s empty-subtree trigger. The input-locked automatic sequence returns monkeys to their pre-break pile/shelf snapshot and appends other improperly positioned monkeys in deterministic order. No failure words, no dialog. It also covers the timeout tie: #19 timeout first discards in-flight restore and takes ownership.
**When NOT to Use**: Do not use for a normal win (#5 R13 forwards WinEvent and does not call #10.start_restore or set input lock). Do not show the result panel for restore. The obsolete placeholder “1.8 s full reset” must not become a generic success transition.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Accept at water | HUD fades level id/stars; pool/shelf/monkeys never hidden; shelf monkeys alpha 0.45 through phases 1–3. | Player need not act | #10 sets RestoreState PHASE1, freezes level_id and source, set_input_locked(true) once. #4 observes lock rise immediately and cancels live drag. Accepted only from IDLE and timeout_closed false. | P1 0.4 s starts same frame | Optional #16 only |
| PHASE1 splash / land | Monkeys start climbing up; phase begins immediately if elapsed reaches 0.4. | Touch during lock: a press held and released within 8 px before unlock forwards #10.on_restore_tap once via #4. | #10 accepts first valid tap; scales remaining to at most 0.5 s; never extends, never skips a phase. | P1=0.4 s | Optional #16 only |
| PHASE2 ascend | Each monkey heads upward; empty-subtree starts here, skipping PHASE1. | Optional first tap | No phase skipped by tap; remaining phases scaled uniformly. | P2=0.5 s | Optional #16 only |
| PHASE3 return to pile | Monkeys move toward pile and shelf snapshot; alpha remains .45 on shelf until PHASE4. | Optional tap only once | On RestoreFinished #7 restores snapshot; ids not in either snapshot appended back to pile sorted String(id) ascending. | P3=0.6 s; empty subtree total 1.4 s | Optional #16 only |
| PHASE4 shelf settle | Shelf pop back to alpha 1; #10 emits PHASE4; no extra phase after empty subtree if skipped. | None required | In completion frame order: (1) mainline OVERLOAD may write FailRecord; daily no record; (2) state IDLE; (3) unlock; (4) fixed synchronous RestoreFinished #7 → #5 → #13 → FX. | P4=0.3 s always, n=0 too | Optional #16 only |
| Complete | HUD normal; pool reflow shows missing ids in sorted append order. | Next touch | Gameplay enabled from 05 unlock. No result panel ever opens here. | Total 1.8 s normal, 1.4 s empty; optional tap can reduce remaining to 0.5 s | Optional #16 only |
| Timeout takeover | #19 enters timeout closeout; restore phases/events stop and no FailRecord is written. | Timeout snapshot input in daily only | #10 goes IDLE, locks input, #19 later leaves and resets attempt. Outside MVP; no UI here. | At timeout tick, #19 precedes #10 tick_restore | Optional #16 only |

**Accessibility**: Fully hands-off path completes in 1.8 s normal (1.4 s empty). The optional tap cannot lengthen or add stress; there is no required timing target. Do not use rapid flashing; the lock period still accepts only the optional first tap. Avoid reading any “failure” wording. The HUD fade applies only level id/stars, not the entire world. Text-free levels should carry restore meaning via staging. First-playable slice simplifies timing, no shelf alpha; cannot claim these states validated.

**Implementation Notes**: The only lock channel is #10 set_input_locked true at accept, false in ⑤/leave/R1b; #5.set_input_locked is the sole writer. The input lock rise must be observed by #4 immediately in the same tick, not waiting for next _process. RestoreFinished must call #7 before #5-#13; do not rely on unordered signals. UI only reads RestoreState and phase events. No production code for modal failure is permitted.

#### IP-12 — Result Panel

**Category**: Results / Modal
**Status**: Draft (slice evidence: partial simplified)
**Used In**: #13 R3, R4, R13; #11 WinSettlement; #12 accept/finalize.

**When to Use**: A valid #5 win (R13 A or B) leads after WIN_FX_DONE + RESULT_GAP to the result panel. Use only the frozen active WinSettlement; read record.stars, record.used, remaining. Panel displays exactly three rows: “够到了吗” (够到了), “用了几只” (used), “省了几只” (remaining = pool − used). Stars are filled/hollow shapes plus counts encoded by the three rows. Buttons: mainline next/retry, no daily buttons in MVP.
**When NOT to Use**: Never show for chain break, restore finished, invalid drop, timeout or empty state. Do not use #12 pending as data source. Do not show decoy marks, duration, failure count or extra star math explanation. Daily timeout variant (0 stars, only back to main) is Draft #19, outside MVP.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Pre-panel | Win FX is active, settlement frozen. | Optional tap skips FX to WIN_FX_DONE, never changes record. | #11 sends WIN_FX_DONE; after .3 s RESULT_GAP panel opens. | RESULT_GAP 0.3 s; panel after WIN_FX_DONE+0.3 | Optional #16 only |
| Panel enter | Title “够到了！”, positive result tone; no failure styling. Rows appear 0, 0.1, 0.2 s. Stars start .5 s at .15 s intervals. | Tap skips staged reveal | Full final values immediately; no further compute. | rows fill by .3 s; 3★ done .95 s; 2★ third hollow and shake at 0.8–1.0 s | Optional #16 only |
| Panel stable | Three rows values readonly. Stars = settlement.record.stars; no changing preview. Primary next-level; secondary retry. | Press button | Next loads next level in mainline; retry resets same attempt. | Deferred to button flow; debounce prior to next-level | Optional #16 only |
| Skipped/final | Same final values, no pending animation. | Any further tap | No effect; only buttons act. | Immediate | Optional #16 only |
| Closed | On primary next-level, old panel is hidden; repeated win event cannot reopen. | — | Only update via frozen settlement once. | — | — |

**Accessibility**: Three rows use text labels and values; star rating is also three filled/hollow shapes, never colour alone. Text/constitute contrast ≥4.5:1, stars have 2 px dark outline, target buttons ≥132×132 px. Staged reveal never gates the result; single tap may skip. No time limit on panel. Basic touch only, no mandatory reads of animated text: use stable, high-contrast text with final labels. Slice shows plain immediate result modal and is incomplete against exact copy/layout, safe area, two actions and right debounce.

**Implementation Notes**: WinResults has active_settlement and forwards #12.accept_win/ finalize_win; UI does not write save. The result panel sits under UILayer/UI and may not be created at runtime if scene nodes are possible. Read #13 for typography and exact screen copy; source strings shown here are approved terms, not final visual art. Slice includes a simplified “够到了吗 / 用了几只 / 省了几只” layout without actual staged reveal and uses a temporary reset button.

#### IP-13 — Star Preview and Reveal

**Category**: HUD/Result feedback
**Status**: Draft (slice evidence: partial)
**Used In**: #13 R8, F2; #11 F1; #12 R6.

**When to Use**: Top-right HUD shows three star sockets from level start to victory. In RUN, preview = #11 F1(current used, current decoy_used, level optimal), updates same frame after used changes and may rise or fall. After win it freezes to settlement.record.stars. Result reveal uses same frozen value, not a new calculation.
**When NOT to Use**: Do not show four stars or numeric thresholds; do not compute stars inside the view; no star preview on success results vs old best save confusion. No star text labels on the first three levels except the symbols (approved #13 R6).

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Preview 3 / 2 / 1 | Three sockets; filled stars follow F1: used ≤ optimal → 3; ≤ optimal+1 → 2; else 1; any decoy used caps at 2. Empty sockets keep shape. | No input | Recalculate same frame on used or decoy_used change; no caching of pre-restore values. | Same frame | Optional #16 only |
| Win frozen | Same stars as settlement.record.stars; preview no longer reads live #5. | — | Freeze at win, store in active_settlement; later star reveal uses this. | Immediately at win | Optional #16 only |
| Staged reveal | Three result rows appear first; at t=.5 s first star turns filled, .65 next, .8 last; 3★ complete .95 s. For 2★ the third stays hollow and shakes briefly .8–1.0, no text. | Optional tap | Tap fills all final N stars at once and reveals rows. Never increase from prior preview or undo. | Row steps .1 s; star start .2 s after rows; step .15 s | Optional #16 only |
| Final | N filled stars remain. | — | No more star motion. | — | — |

**Accessibility**: Use filled vs outline shape and three-slot count; not colour alone. Star size ≥32 px, critical contrast ≥4.5:1 with 2 px outline or dark backing. Motion not required to understand the result; tap skip always works and no countdown. Do not announce via screen reader (not Basic). Reduced motion general mode is not committed; result reveal quick fade/bounce still must not flash. The slice's live star preview and plain result value exist; the staged reveal timing above is not implemented.

**Implementation Notes**: #11 F1 is the only star formula source; view simply calls a pure StarRules projection. Save best = higher stars, then fewer used, then earlier won_at; old best is not a live preview replacement. Decoy_used cap cannot be bypassed by the star animation. No final screen-ready star art exists yet.

#### IP-14 — Soft Coach Hint

**Category**: Feedback / Coaching
**Status**: Draft (slice evidence: none)
**Used In**: #13 R14; #10 R12/F4; #19 R12 (MVP false Daily).

**When to Use**: One quiet, at most 12-character line after a mainline restore whose completion has source == OVERLOAD and has_new_info == false and level index ≥4. It suggests a different way only after the player has already failed once on an overload with nothing new to reveal. Example “换个挂法”. It is plain world-adjacent text, not a popup or modal.
**When NOT to Use**: Never in daily runs (is_daily_run true), never after EMPTY_SUBTREE (it can have has_new_info=false), never on first overload where has_new_info=true, never levels <4, never more than once per level in one app session; never reset the once-per-level latch on reload or retry. The slice has no hint.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Eligible restore | A short sentence ≤12 Chinese characters, low-key, non-blocking; top-centre within the safe width below the top HUD band. It never covers or captures a port, hit target or button. | None required. Before showing, check all Approved gates plus `!hint_shown[level_id]` in the UI session memory. | Render once after restore ⑤ and immediately record `hint_shown[level_id] = true`; no failure label bundle and no button. | Draft v0.2: HINT_DWELL 5.0 s, then a 0.2 s fade out; no interaction gate. | No audio |
| Consumed | Hidden for this level for the remainder of the app session. | — | `hint_shown[level_id]` is already true: retry, reload and returning to this level must not show it again. It is not cleared by #10 R1b or by clearing FailRecord. | — | — |
| Ineligible | Nothing. | — | — | — | — |

**Accessibility**: Text contrast and font size must match the accessibility document; the Draft dwell is 5.0 s, so the message does not vanish in under 5 s. Do not rely on a small grey italic font alone. It shows beside a stable state with no animation requirement and never becomes a timed button. This feature is optional coaching; its absence from the slice means Pillar 1 learnability is unverified.

**Implementation Notes**: The UI may only read RestoreFinished.source/has_new_info and ModePort.is_daily_run plus level index; it never calculates has_new_info itself. Preserve source frozen from start_restore; do not derive it from has_new_info. In addition to those Approved gates, #13 must own a session-scoped, non-persistent `hint_shown: Dictionary` keyed by loaded `level_id`. Check it before rendering, set it true at the moment the hint is actually shown, and do not reset it on retry or reload; a new app session starts empty. This UI latch is not the #10 FailRecord and is never stored in #12 progress: #10 R1b clears FailRecord on mainline reload, so has_new_info can become true/false again for the same level and cannot alone enforce #13 R14’s once-per-level promise. This latch is v0.3 Draft policy requiring #13 owner adoption; it adds no save-schema field. The ≤12-character limit is Approved; the 5.0 s dwell and top-centre placement are v0.2 Draft policy (G-09) requiring owner adoption. The wording table belongs to this document per #13 R14.

### Navigation and System Patterns

#### IP-15 — Hidden Pause and Menu

**Category**: Navigation / Modal / System control
**Status**: Draft (slice evidence: none; slice has only a temporary reset button)
**Used In**: #13 R9; #10 R1b, R1c; #12 R11, R15; #8 R7 settings (IP-17).

**When to Use**: A pause menu is opened by a system Back or Escape, or by holding for 0.5 s in the left 40 px edge band or the top 1.5-grid band. There is no visible pause button in the approved design. The pause menu is the only main route to settings, hold-to-clear progress and exit-level. The menu has five items: 继续, 重开本关, 设置, 清除进度, 退出本关. If the pointer goes down on a monkey within #4's pick radius, pickup has priority over the edge-band pause hold.
**When NOT to Use**: Do not show this menu when timeout_closed is true; only the #19 timeout screen exists there (Draft non-MVP). Do not combine the pause hold with any drag or result tap. Do not treat an early release (<0.5 s) as a click on a hidden menu. Do not offer a persistent gear icon in the HUD in MVP.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Idle / hidden entry | No visible pause button. The HUD shows only its allowed level id and stars. | System Back/Escape when no result/settings is open and timeout_closed is false (Back and Escape contract); touch down and hold in left edge 40 px or top 1.5-grid band, not on a monkey | Start arming on touch down in the band. A monkey hit within #4 pick radius starts drag, not pause. | Back is single press; hold threshold 0.5 s continuous | Optional #16 only |
| Arming | No visible countdown unless later specified; do not draw permanent hint text in levels 1–3. | Continue holding inside band | Persist for 0.5 s; releasing early or leaving band cancels. On qualifying release the menu opens. | 0.5 s | Optional #16 only |
| Open / Safe | Dimmed overlay panel with title and five actions; targets at least 132 px effective. | Touch a menu button | 继续 closes menu. 重开本关 calls #10 R1b reload. 设置 opens settings. 清除进度 starts IP-02. 退出本关 follows the row below. | While open; menu owns modal input | Optional #16 only |
| Open / Exit disabled | “退出本关” visibly disabled with reason via text/shape, not colour alone. | Touch disabled exit | No response and zero write when break_pending true OR RestoreState != IDLE OR timeout_closed true. No input lock may be cleared here. | While condition holds | Optional #16 only |
| Open / Normal exit | Exit item enabled only when break_pending false, RestoreState IDLE and timeout_closed false. | Touch exit | Normal exit does not call #10.start_restore or clear_fail_record; mainline FailRecord is preserved; is_daily_run may become false only after the safe exit. | Immediate on activation | Optional #16 only |
| Reload | “重开本关” always visible. | Touch | Calls #10 R1b; clears state/timers/lock then #5.reset_attempt and #7.reset_attempt in order; does not offer failure penalty or confirmation. Existing high score retained. | Load next frame | Optional #16 only |
| Timeout closed | No pause menu exists. | Back/hold | No pause entry; only #19 timeout closeout and its result route. | — | — |

**Accessibility**: Hidden gestures are inherently hard to discover. This entry is specified by #13 but not proven learnable; the approved tutorial #17 is Draft, so do not invent a compliance claim. The edge band is a gesture region smaller than 132 px but handled by the hidden system gesture, not a standard button; document the limitation. Back is a single system key (Android); iOS lacks a hardware Back and is not a target. The menu must present visible text, and exit disabled state must have a non-colour reason. Clearing progress remains long-hold IP-02. Settings must expose IP-17, the screen-shake toggle required by #8 R7 and the Basic commitment; it is not implemented in the slice. Do not promise keyboard arrow navigation, Tab focus traps, screen-reader dialog semantics or gamepad menu navigation at Basic.

**Implementation Notes**: Pause is a control/lifecycle concern, not a cheat or game-state writer. #13 reads break_pending/RestoreState/timeout_closed; #10 R1c owns exit gating. Use a .tscn PauseMenu under UILayer/UI, not runtime-created. The first-playable slice has a temporary always-visible “重开本关” button and no pause gesture/menu; it is not approved as final UI. Back inside pause, result and mask is resolved by the Draft Back and Escape contract; it still requires owner adoption and an Android Back check. The screen-shake toggle is IP-17 and still needs a real Settings screen plus SettingsStore key adoption.

#### IP-16 — Device Form Mask

**Category**: System layout / Platform restriction
**Status**: Draft (slice evidence: none)
**Used In**: #13 R12; #1 E6.

**When to Use**: The app is in landscape, or the display is wider than 9:16 (width/height > 0.5625, including 4:3 tablets). Draw a full-screen mask at the top of UILayer above all HUD/menus and do not enter gameplay on an unsupported shape. This is a global layout guard, not a per-level rule.
**When NOT to Use**: Never use as a warning diegetic screen or a result state. Do not mask a valid portrait ratio at exactly 9:16 (0.5625 is allowed; strictly greater is blocked). Do not change camera or level geometry to hide the issue.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| Supported | No mask. Portrait 9:16 through 9:20 is the supported range; an exact 9:16 ratio is allowed. | — | Normal start and gameplay. | — | — |
| Landscape | Full-screen “请竖屏” text on a plain readable background. | Rotation; Back stays in the mask per the Back and Escape contract | Blocks play; no pickup, port or pause-menu target is reachable beneath. | Until orientation returns to a supported portrait | Optional #16 only |
| Wider than 9:16 | Full-screen mask reading “请用更高屏幕” on a plain readable background (#13 Edge Case for a 4:3 portrait tablet). | Rotation; Back stays in the mask | Blocks play; does not auto-shrink geometry or crop critical content. | Until supported shape | Optional #16 only |
| Recovered | Mask removed. | — | Return to intended transient state; do not create progress or win state while masked. | Immediate | — |

**Accessibility**: The mask message must meet text readability and contrast and must not rely on an icon only. “请竖屏” covers landscape; “请用更高屏幕” is the #13 Edge Case wording for a 4:3 portrait display. The copy is a Draft pattern chosen from the Approved GDD; it still needs layout and localisation checks. Respect the safe-area inset. Because gameplay is blocked there is no time-limited requirement. Do not auto-rotate or require an accelerometer shake. This pattern is absent from the slice and has not been tested at 4:3 or landscape.

**Implementation Notes**: UILayer/UI/DeviceMask is the named path (#13 R12). It sits above all other UI, not in the world camera. Apply width/height ratio from the viewport layout; no camera zoom and no runtime-authored geometry. May be a .tscn Control with visible text and its own visibility rule. Android Back stays inside the blocking mask per the Draft Back and Escape contract; a device check is still required.

#### IP-17 — Screen-Shake Setting Toggle

**Category**: Standard control / Settings
**Status**: Draft (not implemented; no settings screen in the slice)
**Used In**: #8 R7; #12 R10; accessibility Basic commitment.

**When to Use**: In the pause-menu Settings screen once that screen exists. It exposes the approved screen-shake off/on switch and defaults to on. This is the only motion-related setting committed at Basic tier; the Settings screen itself still needs a screen spec.
**When NOT to Use**: Not a general reduced-motion mode, not a replacement for the visible break cue and not an audio volume control. Do not put it in the in-run HUD. Do not change slip, splash, fall or restore timing, and never move Camera2D.

| State | Visual | Input | Response | Duration | Audio |
|-------|--------|-------|----------|----------|-------|
| On (default) | Row labelled “屏幕震动” with state text “开” plus a filled/check-shaped toggle mark; the state is not colour only. | Activate the row or toggle hit region | Setting remains true; #8 may apply its bounded FX-layer shake. | Immediate | None |
| Off | Same row with state text “关” plus an empty/crossed toggle mark; label, text and shape all remain. | Activate the row or toggle hit region | Write false through SettingsStore; #8 uses amp_px = 0. Slip, splash, fall, restore and logical timing stay identical; no gameplay state is written. | Same frame | None |
| Persist / next open | The toggle reads and shows the stored value; absent key defaults to On. | — | #13 sends a settings intent; #12 SettingsStore alone validates and writes settings.cfg. | Saved on the settings transition | None |

**Accessibility**: The row has a visible text label, a state word and a toggle shape, so state is not colour-only. The whole effective target is at least 132×132 px. One activation toggles; default is On, and Off removes only FX shake immediately. This is not a keyboard-focus, screen-reader or general reduced-motion promise (Standard or above). The state is persistent; do not blink it.
**Implementation Notes**: This is v0.2 Draft policy, not an Approved GDD change. Proposed settings key: accessibility.screen_shake, boolean, default true, read/written only through SettingsStore.get/set (#12 R10). The route is pause (IP-15) → 设置 → this row. #13 owns the UI intent, #12 is the only settings writer, #8 consumes the flag and sets amp_px = 0. The key, the Settings screen and this toggle are not implemented in the slice and need #12/#13 adoption before code.

### Animation Standards

| Motion | Owning rule | Timing / curve | Must be skippable? | Notes and accessibility |
|--------|-------------|----------------|--------------------|--------------------------|
| Drag visual follow | #4 F1 | Critical-damped spring, FOLLOW_TAU 0.06 s; FOLLOW_TAU_SNAP 0.04 s after snap entry | No — continuous feedback | Visual only; commit uses visual body at release. Do not add a long settle that delays decision. |
| Pick hold | #4 R2 | 0.15 s press hold | No — input threshold | Not a visual button; deadzone 8 px. Works with enlarged invisible hit target. |
| Reject shake | #4 | 0.3 s; only reasons authorised by R7 | No | Do not use on every failed hover; reject shake feedback stays below strobe limit. |
| Port hover preview | #4 (VS #15) | HOVER_DELAY 0.12 s; PREVIEW_HOLD 0.5 s; COOLDOWN 0.3 s | Not an MVP dependency | Draft #15 preview is Vertical Slice only. Do not ship numbers or explain a candidate before commit. |
| Load window | #5 window | T = round1(clamp(3.5 − 2.0 × (L_eff/C_eff − 1), 1.2, 3.5)) s after first overload | No | Ring is a world gauge. Pause/freezes stop decrement. Reduced-motion not general commitment. |
| Slip before fall | #8 R3 | 0.3 s | No | Anchors open first; sub-tree geometry visible. |
| Fall | #8 F2 | t_fall 0.15–1.2 s, 0 if h≤0; h determined at break | No | Pure FX; no logical outcome based on fall animation. |
| Splash | #8 R5 | 0.15 s | No | Splash runs alongside #10 PHASE1 0.4 s, not added after. |
| Screen shake | #8 R7 | Amplitude min(8 px, 1.5 × sqrt(subtree count)); fixed 0.4 s, ease-out; FX layer only | No (default on), IP-17 setting disables | Setting sets amp_px=0 and keeps slip/splash/timing. Never move Camera2D. |
| Restore phases | #10 R3/F1 | 0.4 + 0.5 + 0.6 + 0.3 = 1.8 s normal; empty subtree 1.4 s skips P1 | Optional first tap shortens all remaining to at most 0.5 s; no skip of phase completion | HUD_FADE 0.2 s on labels/stars. Shelf alpha .45 during P1–P3; full at P4. Stagger inside phase 3, STAGGER_MAX 0.06 s. |
| HUD fade during restore | #13 R5 | HUD_FADE 0.2 s out/in; pool/shelf/monkey layer never hidden | No | Fade only level id/stars; avoid full-screen fade. |
| Result transition gap | #13 R4 | RESULT_GAP .3 s default, range .2–.5; after WIN_FX_DONE | Tap can end WIN_FX early | A tap before result ends FX, never opens panel earlier than WIN_FX_DONE + gap. |
| Result rows | #13 F2 | first at 0, then .1 s apart; 3 rows fill by .3 s | Tap fills all final values | Each row is a separate text/shape, not dependent on colour. |
| Star reveal | #13 F2 | Start .2 s after rows (default .5 s), .15 s per star; 3 stars finish .95 s | Tap shows final stars immediately | 2★ leaves third hollow (.8–1.0 s shake); 1★ lights only first; never changes the settlement. |
| Soft coach hint | Draft v0.2 policy (G-09); #13 R14 length is Approved | HINT_DWELL 5.0 s, then 0.2 s fade out | No input gate; never timed | Top-centre, below the top HUD, no hit capture. Owner adoption required; not an Approved timing. |
| Daily timeout closeout | #19 R11 | 1.0 s then timeout result | Outside MVP | Do not implement as MVP win/result copy. |
| Pause/back/settings transitions | #13 R9 | Menu opens on single system Back or qualifying 0.5 s hold | n/a | Exact modal tween is a screen spec gap. Do not add a timed confirmation. |
| Clear progress hold | #13 R11; #12 R11 | 2.0 s continuous hold, fill feedback | No; destructive action intentionally needs hold | Show non-colour progress and text; abort release has no write. |

Rows marked Draft v0.2 are proposed policy in this library, not Approved GDD numbers. All other durations come from the owning Approved GDD or accepted ADR. Where a timing is absent (panel open/close tween, settle animation), this document marks a gap and avoids inventing a binding number. Every animation that conveys a state must have a final stable state reachable by tap/no-input; there is no animation-gated result or required button timing.

### Sound Standards

| Topic | Rule |
|-------|------|
| MVP baseline | The 13 Approved MVP GDDs require no sound and no voice. Sound must never be the only way to learn a state. The Approved accessibility document’s Basic commitment is conditional: when audio systems ship, independent volume controls for music, SFX, voice and/or categories per #12 settings keys must be available. The first-playable slice has no audio UI or sound assets. |
| Draft-only audio | Audio contents, stingers, dynamic ducking and music belong to Draft #16 and are not invented here. #4 and #11 list optional sound hooks, not a sound specification. Do not produce a “no audio” claim about future builds. |
| No voice | No dialogue/VO is planned for MVP, so subtitle tracks are not applicable. If voice is later added, Standard subtitles become a new requirement, not an automatic Basic promise. |
| Silent-play check | Every pattern’s Enabled/Disabled/Hold/Overload/Break/Restore/Win/Result state must remain distinguishable with sound muted. Give optional sound a visible counterpart: e.g. splash accompanies visible fall, not replaces it. |
| Settings | #12 R10 settings.cfg has audio.master/music/sfx/ui/ambience and mute settings; no screen is implemented. Any future volume screen must use SettingsStore and preserve the three-language visual-first rule. Screen-shake off is the separate IP-17 motion/accessibility setting, not a volume or a reduced-motion blanket. |
| No audio required to pass | Do not add a timed audio prompt, a required sound recognition task or random mandatory VO. Do not claim audio accessibility tests were run; none exist. |

## Gaps & Patterns Needed

The patterns above describe the intended rules from the 13 Approved MVP GDDs, the accessibility document and the available thin-slice evidence. A complete pattern is not a completed implementation. The following gaps must be closed or explicitly accepted before this library can be treated as Stable or before production UI can claim accessibility conformance.

G-01, G-02, G-04, G-06, G-08, G-09, G-10 and G-12 are resolved within this Draft library in v0.2 and remain in the table as an audit trail; resolution here does not make them Approved GDD changes. Other gaps remain open.

| ID | Area | Related patterns | Gap and evidence | Suggested next action |
|----|------|------------------|------------------|------------------------|
| G-01 | Accessibility / visual feedback | IP-06, IP-07 | **Resolved as Draft v0.2 policy.** #4 R7's NO_PORT/PORT_TAKEN state now has a non-colour shape: broken ring with one gap and a diagonal slash plus a crossed-out ghost outline; a legal ring is continuous. | Closed in this library. The screen spec must supply measured ≥3:1 contrast and a device check; do not change commit rules. |
| G-02 | Gameplay feedback / MVP pillar | IP-07, IP-09 | **Resolved as Draft v0.2 policy.** IP-09 now specifies a minimal legal non-numeric cue: world-anchored ring, static triangular badge and shrinking unbroken arc. #14/#15 remain non-MVP; real-level attention and readability are still unverified. | The creative-director + systems-designer must adopt the Draft cue before coding and test with real screens and players; do not promote #14. |
| G-03 | Screen specifications / art | All entries | No approved screen wireframes, layout art, typography scale or state diagrams exist. This library is derived from rules only; positions such as modal box dimensions are not defined here. | Author screen specifications for HUD, result panel, pause, settings and mask after this library; attach measured contrast and screenshot evidence. |
| G-04 | Settings surface | IP-01, IP-15, IP-17 | **Resolved as Draft v0.2 policy.** IP-17 defines pause → 设置 → 屏幕震动 toggle: default on, state words plus shape, Off sets amp_px=0 and leaves timing and other cues alone; proposed SettingsStore key accessibility.screen_shake. The screen and storage implementation do not exist. | #12/#13 owners must adopt the key and route before code. Build the Settings screen (volume controls only if audio #16 ships) and test persistence; keep the slice omission recorded as unimplemented, not N/A. |
| G-05 | Slice coverage | IP-01–IP-17 | The first-playable slice demonstrates only simplified drag, one pile, 3 levels, snapshot restore, win/stars/minimal save. It has no shelf, true hidden pause, deterministic UI result reveal, soft hint, save banner/toast, read-only recovery, device mask, audio, screen-shake setting, or full persisted schema. It also uses a temporary visible reset button and a simplified result panel. | Keep slice entries Draft; do not cite it as production evidence. Use it only to answer a limited play flow question, then specify the rest before adding production UI. |
| G-06 | Touch target | IP-06, IP-08 | **Resolved as Draft v0.2 policy.** Shared rules set a ≥132×132 px invisible region for pickable pool monkeys, shelf monkeys and shelf slots. Overlap precedence is pile-top first, then nearest shelf centre, then lowest slot; a monkey hit beats the hidden pause band. | Adopt and measure on device; hit slop must never change #5 legality, visible art or cross a modal barrier. |
| G-07 | Discoverability / hidden gesture | IP-15 | Hidden pause has no visible button and requires a 0.5 s edge/top-band hold or system Back. Onboarding (#17) is Draft; first-playable slice has no pause. A new player may not discover pause, settings, clear progress or exit. | Run a cheap unmoderated usability check on the pause entry; consider a one-time non-modal hint in the designated tutorial scope. Do not add permanent HUD chrome or overwrite Approved behavior without approval. |
| G-08 | System Back inside modal | IP-05, IP-15, IP-16 | **Resolved as Draft v0.2 policy.** The Back and Escape contract in Overview covers pause/restore, pause close as 继续, cancelling an active hold, result ignoring Back, mask remaining blocked, future Settings returning to pause and no pause in timeout. | Owner adoption and an Android Back device test are still required; do not add a result close button. |
| G-09 | Soft hint timing | IP-14 | **Resolved as Draft v0.2 policy.** IP-14 uses top-centre safe placement below the top HUD band, HINT_DWELL 5.0 s then a 0.2 s fade, no hit capture and no extra UI latch; eligibility stays with #10/#13. | Owner adoption and a readable-dwell check are still required. |
| G-10 | Template generic controls | Overview, Standard Control Coverage Register | **Resolved as Draft v0.2 scope register.** The register covers all standard families: buttons IP-01, toggle IP-17, modal IP-05, toast IP-04, progress IP-02/IP-09 and named patterns; slider, dropdown, list, grid, dialog, tooltip, input field, tab bar, scroll and keyboard focus are explicitly N/A or deferred with reasons. | No generic widget is forced into MVP; revisit an N/A row when a screen needs that control. |
| G-11 | Modal/result motion | IP-05, IP-12 | The approved GDD fixes result row and star reveal timings, but not the modal panel’s opening/closing tween or pause menu tween. Inventing a fixed duration would imply approval that does not exist. | Let the screen spec choose a short, non-blocking tween; keep reduced motion consistent with the approved shake-off limit and do not gate result display on animation. |
| G-12 | Device mask copy | IP-16 | **Resolved as Draft v0.2 copy.** Landscape uses “请竖屏”; wider-than-9:16 uses the Approved #13 Edge Case wording “请用更高屏幕”; both use a plain readable background, never an icon alone. | Still needs screen layout, contrast and localisation checks at 4:3 and the 9:16 boundary. |
| G-13 | Daily timeout screen | IP-05, IP-12 | #19 daily timeout variant is Draft and outside the 13 MVP GDD approval. It has 0 lit stars, only 回主菜单, no restore/pending; it must not leak into mainline. | Keep it out of MVP implementation. If daily is approved, author its own pattern extending result panel and test the lock/tie-break rules with #10/#13. |
| G-14 | Validation evidence | All entries | No accessibility audit, contrast measurement, real-phone target test or user study has been run. The accessibility document is Committed policy, not Audited or Certified. The 2026-12-22 /ux-review returned NEEDS REVISION; this v0.2 response has not been re-reviewed. Architecture review remains CONCERNS with 27 gaps and 99 partial TRs. | Re-run /ux-review on v0.2, then instrument contrast/touch targets and record evidence. Do not claim Basic conformance from this document alone. |
| G-15 | Slice marker conflict | IP-08 | The slice draws a gold top-node marker/pulse to indicate the pickable monkey. #7 R6 forbids pickable glow, numeric/star/category labels; the prototype marker must not be copied into production as the approved pick cue. | Remove or redesign the top cue in production; if a minimal highlight is needed for accessibility, propose it through #7 revision and test it against silhouette identity. Prototype-only use is not approval. |

**Gaps needing a new pattern.** If approved later, the following need their own entries rather than hiding inside an existing pattern: full settings screen layout and volume controls (conditional audio #16; IP-17 covers the shake toggle only), daily timeout result (G-13), tutorial prompt choreography (#17), optional audio feedback (#16), and any new achievement or shop surface. Do not pre-build them from this Draft.

## Open Questions

“Draft resolved” means the question is answered only by this library’s v0.2 Draft policy and still needs the named owner’s adoption; it is not an Approved GDD change. Resolved rows remain for traceability.

| ID | Question | Context / affected patterns | Suggested owner or next step | Status |
|----|----------|-----------------------------|------------------------------| ---- |
| Q-01 | What exact non-colour shape marks a port as disabled while keeping legal/overload readable at a glance? | G-01; IP-07; Basic no-colour-only requirement | ux-designer + technical-artist; include high-contrast screenshot and user check. | Draft resolved (IP-07). |
| Q-02 | Should the MVP expose load strain only through a ring, a new small silhouette cue, or explicitly accept the current gap until #14/#15? | G-02; W4/W7 architecture warnings; IP-09 | creative-director + systems-designer; decide before claiming Pillar 1 feedback is met. | Draft resolved (IP-09). |
| Q-03 | What should system Back do inside pause, result panel and device mask? | G-08; IP-05/IP-15/IP-16 | ux-designer + engineer; test Android Back and confirm no accidental close/exit. | Draft resolved (Back and Escape contract). |
| Q-04 | Where is the settings screen and how does the approved screen-shake off toggle persist alongside audio settings? | G-04; #8 R7; #12 R10; Basic requirement | ui-programmer + game-designer; add key to SettingsStore via proper change. | Draft resolved (IP-17). |
| Q-05 | How long and where does the one-per-level soft hint stay, and does it survive reload? | G-09; IP-14; #13 R14 | ux-designer/creative-director; specify duration ≥5 s and placement safe from controls. | Draft resolved (IP-14). |
| Q-06 | How should read-only banner and write-failure toast be placed without blocking level 1–3 text-free HUD? | IP-03/IP-04; #13 R16 | ux-designer; layout and safe-area spec. | Open. |
| Q-07 | After clear-progress success, what screen appears and what happens to the active attempt? | IP-02; #13 R11; #12 R11 | game-designer + ui-programmer; define transition only with explicit rule change. | Open. |
| Q-08 | Should the temporary slice reset button be removed in production in favour of only the hidden pause menu? | G-07; IP-15 | production design decision; slice button is not approved. | Open. |
| Q-09 | On supported wider phones, how do safe-area insets interact with top HUD and edge-band pause hit zones? | IP-15, IP-16; #13 R7/R9 | ux-designer + programmer; test with notches/gesture bars. | Open. |
| Q-10 | Should one-time tutorial prompts (Draft #17) introduce pause and drag, or would that contradict the level 1–3 text-free rule? | G-07; IP-15; #13 R6 | creative-director; needs approval and revision if text is added. | Open. |

**Review and updates.** v0.2 is a Draft response to the 2026-12-22 /ux-review; it has not been re-reviewed. Update it whenever an Approved GDD changes a pattern; record the change in the owning GDD and the affected section here rather than silently editing a conflicting rule. Screen specs and technical-art definitions remain the source for exact pixels/typography; when they exist, add a link from the affected pattern. No entry may be marked Stable until the screen is implemented, tested, and playable on a supported touch device.
