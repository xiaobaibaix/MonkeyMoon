# Accessibility Requirements: MonkeyMoon

> **Status**: Committed
> **Author**: user + ux-designer (AI-assisted)
> **Last Updated**: 2026-12-22
> **Accessibility Tier Target**: Basic
> **Platform(s)**: Android (priority), Web/H5 (compatibility target); touch input only
> **External Standards Targeted**:
> - WCAG 2.1 Level AA — measurable target for text contrast and visible focus; not a conformance claim
> - Game Accessibility Guidelines — Basic-tier design checks
> - Apple / Google Accessibility Guidelines — design reference only; native accessibility API integration is not committed for the MVP
> **Accessibility Consultant**: None engaged
> **Linked Documents**: design/gdd/systems-index.md, design/ux/interaction-patterns.md, docs/architecture/architecture.md
> **Scope**: 13 Approved MVP GDDs. Draft systems #14–#20 are tracked in the matrix as future scope, not as MVP commitments.

---

## Accessibility Tier Definition

### Tier Definitions

| Tier | Core Commitment | Typical Effort |
|------|----------------|----------------|
| **Basic** | Critical player-facing text is readable at standard resolution. No feature requires color discrimination alone. Volume controls exist for music, SFX, and voice independently. The game is completable without photosensitivity risk. | Low — primarily design constraints |
| **Standard** | All of Basic, plus: full input remapping on all platforms, subtitle support with speaker identification, adjustable text size, at least one colorblind mode, and no timed input that cannot be extended or toggled. | Medium — requires dedicated implementation work |
| **Comprehensive** | All of Standard, plus: screen reader support for menus, mono audio option, difficulty assist modes, HUD element repositioning, reduced motion mode, and visual indicators for all gameplay-critical audio. | High — requires platform API integration and significant UI architecture |
| **Exemplary** | All of Comprehensive, plus: full subtitle customization (font, size, color, background, position), high contrast mode, cognitive load assist tools, tactile/haptic alternatives for all audio-only cues, and external third-party accessibility audit. | Very High — requires dedicated accessibility budget and specialist consultation |

### This Project's Commitment

**Target Tier**: Basic

**Tier commitment**: Basic accepted by the user on 2026-12-22 (ask id accessibility-tier-2026-12-22). This records a requirements commitment, not an accessibility audit or certification.

**Rationale**: MonkeyMoon is a portrait touch physics puzzle with a single drag-to-place gesture, short 2–5 minute sessions, and no voice or dialogue. The likely barriers are small text and symbols, color-only feedback, precision of a drag gesture, and repeated motion or flashing feedback — not twitch reaction or reading speed. This MVP is built by a one-person team and has no production UI settings yet; committing Standard would promise text scaling, a colorblind mode, input remapping and adjustable timed input before the core loop is validated. Basic is the honest floor for the MVP: every critical cue must remain readable and distinguishable without relying on color, and play must remain completable without a photosensitivity risk. Higher-tier features are recorded as intentional limitations rather than silently promised.

**Features explicitly in scope (beyond tier baseline)**:
- WCAG 2.1 AA text contrast as a floor, and the stricter project target of at least 4.5:1 for all critical HUD and result text, with a backing panel or outline where contrast cannot be guaranteed.
- Touch targets of at least 48 dp (about 132 px at the 1080×1920 design size), plus respect for the device safe area.
- Every color-coded state has a non-color backup: text, symbol/shape, pattern, or position. The existing dual encodings are retained (for example, stars use filled/empty shape plus count; sick state is planned as shape plus color).
- No input timed by real-world reaction time; the restore animation may be tapped to shorten it but may also be watched in full, and no action requires a rapid tap sequence.
- No flashing or strobing effect that relies on rapid luminance changes; screen shake, if shipped, is short and limited and never conveys the only copy of gameplay-critical information.
- The approved `#8 R7` accessibility setting that turns screen shake off (`amp_px = 0`) remains in scope. This is a single-effect preference, not a general reduced-motion mode.

**Features explicitly out of scope**:
- Standard-tier full input remapping, adjustable text size / UI scaling, colorblind-mode presets, and adjustable timing multipliers.
- Comprehensive-tier screen reader support (including TalkBack / VoiceOver), mono audio, difficulty assist modes, HUD repositioning, and a general reduced-motion settings mode (beyond the approved #8 shake-off setting).
- Voice subtitles and captions. The current concept and MVP design contain no voiced content.
- Platform accessibility API integration; native Android/Web screen-reader support is not promised for the MVP.

These exclusions are carried into **Known Intentional Limitations** with risk and mitigation. No claim of audit or certification is made.

---

## Visual Accessibility

Scope is the portrait 1080×1920 design canvas (9:16 to 9:20; wider screens are blocked by #13 R12). “Not verified” means the requirement is set but no screenshot/contrast audit has been run. The approved #13 R7/R10 contrast and dual-encoding rules are the minimum; this section adds measurable targets for build checks.

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|----------------------|
| Minimum text size — menus, results, help | Basic + project floor | Every new menu/result/help label | Not verified | At least 24 px at 1080×1920 for body/button text; titles at least 48 px. Keep the existing canvas scale; 200% resizing is not committed. |
| Minimum text size — HUD | Basic + project floor | In-run HUD, system banners | Not verified | Critical text at least 24 px; star glyphs at least 32 px and have a non-color shape. #13 R6 keeps levels 1–3 free of level text; do not reintroduce extra labels to compensate for weak symbols. |
| Text contrast — UI on backgrounds | Basic + project floor | All critical text and symbols | Not verified | At least 4.5:1 for all critical HUD/result text per #13 R10 (not only large text). Use the dark backing panel or 2 px outline required by #13 R7 wherever the background is not a flat, tested color. Check final rendered colors, not only source hex values. |
| Non-text contrast and state distinction | Basic | Snap rings, stars, buttons, focus/hover outlines | Not verified | Interactive boundaries and state marks at least 3:1 against adjacent colors; pair glow with a shape or motion change. Hover/active cannot be the only indication that a control is operable. |
| Color-as-only-indicator audit | Basic | All gameplay and UI feedback | In progress — see table below | Every listed signal needs a non-color backup before shipping. A grey, faded, or red state alone does not pass. |
| Colorblind mode presets | Not committed — Standard out of scope | All screens | Out of scope — intentional limitation | No presets promised. Basic is met by designing non-color backups from the start; when presets are added, verify protanopia, deuteranopia and tritanopia. |
| UI scaling / text resizing | Not committed — Standard out of scope | All UI | Out of scope — intentional limitation | Use anchored controls and safe area so text does not clip at the supported aspect ratios, but do not expose a scaling setting. |
| High contrast mode | Not committed — Comprehensive out of scope | Menus and HUD | Out of scope — intentional limitation | Normal theme must meet the contrast floor without a separate mode. |
| Brightness/gamma controls | Not committed | Global | Deferred | MVP uses OS display brightness; no in-game calibration screen. Revisit if a graphics settings screen is added. |
| Screen flash / strobe risk | Basic | All planned VFX and transitions | Design target — not audited | Do not introduce more than three full-screen luminance flashes per second or a striping/strobe pattern. Current planned feedback is short shake/ripple, not a flash. If a later effect cannot stay below the limit, replace it rather than shipping a warning alone. |
| Screen-shake off setting (approved #8 R7) | Required by approved GDD — project floor | Break/fall FX shake | Required — not implemented in slice; verify | Default on. The accessibility setting sets shake amplitude to 0 while slip/splash and all timing remain unchanged; the camera position/zoom never moves anyway. |
| Full motion/animation reduction mode | Not committed — Standard out of scope | HUD transitions, all VFX, expressions | Out of scope — intentional limitation | No general reduced-motion mode. The single #8 screen-shake toggle above is still required. Critical state is also conveyed by a static symbol/pose; shake is brief and never the only feedback. |
| Subtitles — on/off, speaker identification, style | N/A | All content | N/A | No voiced content is planned in the concept or MVP. If voiced content is added, revisit the tier commitment before shipping it. |

### Color-as-Only-Indicator Audit

| Location | Color Signal | What It Communicates | Non-Color Backup | Status |
|----------|--------------|----------------------|------------------|--------|
| Snap target marked grey during drag | Desaturated port (GDD #4 R4) | This port cannot accept the current piece | A disabled ring shape (for example a crossed/broken ring) is required in addition to grey; #4 already says no text. Do not ship desaturation alone. | Gap — add shape cue, then verify |
| Load-window-ready / overload breakdown | Any warning tint used around a shrinking window | A joint is approaching or has reached its load limit | Window-ring length/shrink, state name or pose, and a break/fall animation; a static shape/icon must repeat the warning without color. | To verify against final VFX |
| Star rating in HUD and result panel | Filled vs empty star tint | Current rating / awarded stars | Filled vs hollow star outline and the result-panel numeric rows; #13 R10 explicitly requires shape plus fill. | Specified in #13/#11; not audited |
| Sick monkey marker (#14, Draft, not MVP) | Marker color | This monkey is sick | Distinct marker shape plus color, and the underlying monkey/port cue; #13 R10 names this dual encoding. Draft scope only. | N/A for MVP — revisit when #14 enters scope |
| Save read-only banner / write-failed toast | Banner or toast color | Saving is disabled or temporarily failed | Explicit text message plus the persistent banner position; #13 R16 requires the text. | Specified in #13/#12; not verified |
| Device orientation/aspect mask | Mask or status color | Device is rotated or too wide | Full-screen text instruction and blocked play; #13 R12. | Specified in #13; not verified |

---

## Motor Accessibility

The golden path is a single-finger drag. No action needs two simultaneous touches, a precision shot, or button mashing. That removes the largest motor barriers, but the pick target, hidden pause strip and long reach to high branches still need checks. Status is not a test verdict.

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|----------------------|
| Single-finger gameplay | Basic + project floor | Every gold-path action | Specified — not verified | One active pointer, ScreenTouch/ScreenDrag only (#4 R2). No pinch, rotate, multi-finger chord or drag while holding a modifier. |
| Effective touch target size | Basic + project floor | Visible buttons, top-of-pool pick target, star/result controls | Gap — verify and widen | #13 R7/F3 sets 48 dp ≈ 132×132 px at 1080×1920. Invisible hit slop may enlarge the art. #4's 45 px pick radius is below this floor: give the top monkey an effective hit area of at least 132×132 px without changing its body or legal ports. Keep adjacent buttons separated. |
| Drag precision and snap tolerance | Basic | Pick to anchor snap | Specified — not verified | Use the generous #4 snap entry (0.6 grid/60 px) and centroid snap pose; the player drags the monkey's body, not its hand tip. Only release inside the snap tolerance and with a successful commit check places it. Releasing outside cancels at the origin. |
| Jitter and accidental input | Basic | Press, drag, release | Specified — not verified | Respect the 8 px deadzone and short press-hold before picking (#4). A release without a valid target cancels rather than drops into an unintended slot. Do not require a precise flick or double tap. |
| Pause access | Basic | During gameplay and restore | Specified — not verified | System Back/Escape where the platform supplies it, or one-finger 0.5 s hold in the invisible left 40 px / top 150 px edge zone (#13 R9). The edge strip is a gesture region, not a visible button, and is smaller than a normal target; keep the whole edge strip live so players do not need pinpoint placement. Pause remains available when #10 R1c disables exit. |
| Hold inputs and alternatives | Standard out of scope; no gameplay hold | Pause edge shortcut, clear-progress confirmation | Partly required by #13/#8; alternatives not committed | Apart from the pause shortcut, only destructive clear-progress uses a 2 s hold; it is optional and release cancels. Normal placement, next level and retry are taps. Do not add a required sustained hold to gameplay. A general toggle alternative for every hold is not committed (Standard). |
| Rapid-input sequences | Basic | All interactions | Design rule — no rapid sequence exists | No mashing, double-tap-only action, or repeated press requirement. Retry can be tapped once after the result appears; restore animation runs without input. |
| Timed button inputs | Basic | All interactions | Design rule — not applicable | The load window counts down automatically, but no timed button prompt exists and failing it only triggers the normal restore/retry loop. Restore may be shortened by an optional tap but completes when watched; no timing multiplier is needed (Standard out of scope). |
| Restore / fall without input | Basic | Break, fall, restore, result | Specified — not verified | Fall and restore run automatically (about 1.8 s restore; tap optionally shortens). There is no "retry now" QTE or time limit to remain eligible. |
| Input remapping and aim assist | Standard out of scope | All inputs / targeting | N/A — no keyboard, controller or aiming in MVP | Touch placement has no key bindings to remap and no aiming mode. OS-level touch assistance remains under the platform, not an in-game promise. |
| One-hand mode / reach assistance | Not committed — beyond Basic | Upper anchors and far reaches | Out of scope — intentional limitation | All controls use one finger, but no one-hand layout or reachable-area mode is offered. Do not assume the top 40% of a large phone is reachable without grip adjustment. |
| Accessibility input settings UI | Basic + project required | Screen-shake off; audio sliders if audio ships | Not implemented in first slice | The approved #8 R7 screen-shake off option must be exposed in settings. #12 SettingsStore already defines audio/haptics keys, but #16 audio is Draft and no volume UI exists. Neither is part of the first-playable slice; they remain required before the relevant scope ships. |

---

## Cognitive Accessibility

The loop is intentionally small: pick the top monkey, drag it to a port, watch the load window or let it break, then retry. There are no inventories, dialogue trees, timed button prompts or failure counters. The main risks are discovering the drag without text in the first three levels, missing the invisible pause entry, and the lack of a persistent help reference.

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|----------------------|
| One clear objective | Basic | Every level and result screen | Specified — comprehension NOT ASSESSED | The goal is always the same: make a monkey's limb reach the moon. The top-right three-star preview shows the current rating in run; the result keeps the same three rows (够到了 / 用了几只 / 省了几只). Do not add timers, failure counts, load numbers or extra HUD labels. |
| Pause and a safe way out | Basic | Play, fall, break, restore | Specified — not implemented in slice | Pause via system Back/Escape or the one-finger edge hold (#13 R9). It is available during break/restore even though Exit is disabled; Continue, restart, settings and clear-progress remain. The player is not trapped in the restore animation. After timeout_closed there is no pause menu in the #19 contract (not MVP); the timeout panel is the only exit. |
| Failure is not a punishment screen | Basic | Break, fall, restore | Specified — not verified | No red “failure” text, X, life loss, countdown to game over or retry fee. A break automatically falls and restores to the pool ready for another try (#10). Nothing needs to be dismissed before playing again. |
| Teaching without text in levels 1–3 | Basic | First three levels | Required by #13 R6 — comprehension NOT ASSESSED | No HUD text labels except buttons; teaching must come from one readable drag gesture, visible ports, the ring and the star preview. Do not add a tutorial paragraph or modal that conflicts with #13 R6. With no human playtest yet, the discoverability of drag-to-snap is an open risk. |
| Hints from level 4 | Basic | Ordinary overload with new information | Specified — not implemented in slice | After the restore completes, show one short soft hint (≤12 Chinese characters, e.g. “换个挂法”), once per level, only when #13 R14 conditions hold (#10 has_new_info false, mainline, from level 4). No popup and no repeated nag. Daily and EMPTY_SUBTREE do not trigger it. |
| Low number of things to track | Basic | In-run HUD | Specified — not verified | At most the level number (level 4+), three star positions and the world objects in play. Load is shown through the branch/window, not digits. No bar charts, resource panels, cooldown icons or failure tally. This is also the attention-budget warning carried from the Systems Design gate: five signals (pool top, port ring, window, expression, audio) must not all arrive at once; see the Feature Matrix. |
| Reading time for text and feedback | Basic + project rule | Hints, toasts, buttons, result copy | To verify | Do not auto-dismiss actionable text. The save read-only banner persists and the write-failed toast remains until save succeeds (#13 R16). Any transient hint or toast must stay at least 5 seconds or until the next deliberate input; pace result reveals slowly enough to read (tap can skip to the final state). |
| Persistent system status | Basic | Save read-only / write failure | Specified in #13 R16 — not verified | The absolute fallback message is explicit text, not just color: “游戏已更新：只读模式，进度不会保存” and “进度暂未保存，稍后会重试”. They are system-layer, exempt from the first-three-level no-text rule, and do not block play. |
| Simple, linear navigation | Basic | Menus and result actions | Specified — not verified | The finished result has one primary action (next level, or retry on failure); retry resets the same level. No map, inventory, branching quest or multi-step settings flow is required in the MVP. Avoid stacking modals: result, pause and read-only banner must not compete. |
| Difficulty options / assists | Standard out of scope | Gameplay tuning | Out of scope — intentional limitation | No difficulty selector or adjustable time window. The designed mitigation is the forgiving retry loop and 1–3 star headroom; whether it serves low-confidence players is not yet tested. |
| Tutorial recall / Help page | Standard out of scope | Replaying instructions | Out of scope — intentional limitation | No persistent Help page or replayable tutorial text in the MVP. The first three levels teach by interaction; level 4+ gets a one-shot soft hint. Recorded as a risk for players who leave and return or who miss the gesture. |
| Undo / recovery from a wrong placement | Not committed — beyond Basic | A placement the player regrets | Available only through the approved replacement flow | Do not add a permanent undo button. The approved reattach flow is the recovery path; the first-playable slice omits reattachment and allows pause → restart. Include this omission in playtest observations. |

---

## Auditory Accessibility

The approved 13-system MVP contains no required audio: #16 Audio System is Draft and marked for Vertical Slice, and the #4/#11 links to it are omittable. That means there are no gameplay-critical sounds to caption in the MVP. The commitments below become binding the moment any sound ships; do not use “audio is optional” as a reason to add an information-carrying sound without a visible backup.

| Feature | Target Tier | Scope | Status | Implementation Notes |
|---------|-------------|-------|--------|----------------------|
| Subtitles for spoken content | Basic, conditional | All voiced content | N/A — no voice/dialogue in concept or MVP | If narration, dialogue or video voice is added, subtitle the complete spoken content and revisit the tier commitment before release. |
| Independent volume controls | Basic, conditional on audio shipping | Master, music, SFX, UI, ambience | Keys exist in #12 SettingsStore; UI/audio not implemented | #12 R10 already names audio.master/music/sfx/ui/ambience plus mute in settings.cfg. Ship independent sliders (0–100%, persisted) if #16 audio is pulled into scope. No voice channel is needed because no voiced content exists. |
| Gameplay-critical SFX visual backup | Basic | Any sound that changes what to do next | Design rule; candidate sounds only | Every information-carrying sound must have a simultaneous visible event that works with sound off. MVP relies on the visual loop alone. The SFX audit below lists the candidates from the Draft audio system, not approved deliverables. |
| Captions for non-speech SFX | Comprehensive out of scope | Gameplay-critical sounds | Not committed | Do not ship a sound as the only carrier of important state. If a sound has no visual equivalent, add the visual cue rather than relying on a caption. |
| Mono / directional audio options | Comprehensive out of scope | Global audio | Out of scope — intentional limitation | No spatial or directional audio is needed for this single-screen game. If that changes, revisit mono and visual direction indicators together. |
| Haptic-only information | Not part of auditory tier | Haptics | N/A in slice | Some #12 settings keys mention haptics, but the slice and MVP design do not promise haptic feedback or haptic-only cues. |
| Audio settings preview / screen-reader names | Basic if a settings UI exists | Settings values | Not implemented | Each slider/button needs an editable visible label and value, not a decorative icon alone. Do not claim TalkBack/VoiceOver support; platform API integration is out of MVP scope. |

### Gameplay-Critical SFX Audit

Candidate sounds are derived from the optional links in #4, #5, #8, #10, #11 and #16. None is a required MVP deliverable. “Visual backup” names the existing event that must be present without relying on the sound; final effects still need verification.

| Sound Effect | What It Communicates | Visual Backup | Caption Required | Status |
|-------------|---------------------|--------------|-----------------|--------|
| Pick click | The top monkey was lifted | Monkey follows the finger as a drag ghost; origin pile shows the gap | No — visible drag state | Conditional candidate; #16 Draft |
| Snap success click | The monkey was accepted at a port | Monkey stays mounted at the snapped pose; ring/state and star preview update | No — visible placement and result | Conditional candidate; #16 Draft |
| Snap rejection shake | This port cannot accept the placement | Grey port, the monkey returns to its origin, no mount occurs | No — visible rejection | Conditional candidate; add non-color port shape (see Visual gap) |
| Load-window warning sound | A joint is under strain / the window is closing | Shrinking load-window ring and visible strain/pose; a break follows when the window reaches zero | No — visible window is primary; ensure it does not depend on #14-only expression | Conditional candidate; linked to Visual gap |
| Slip / break / splash | The chain failed and the subtree is falling | Slip and fall of the subtree; splash at the water; restore begins | No — visible motion and water splash | Conditional candidate; #16 Draft |
| Win chime | The path reached the moon | Terminal reach pose/moon feedback; star preview freezes; result stars reveal | No — visible terminal state and stars | Conditional candidate; #16 Draft |
| Restore complete tone | The attempt reset and monkeys returned | Pool and shelf visibly restore; HUD returns; new attempt accepts input again | No — visible return to pool | Conditional candidate; #16 Draft |

---

## Platform Accessibility API Integration

Basic does not include a screen-reader UI. The tables are still recorded because the Android-first target and H5 compatibility target bring platform entry points (Back, safe areas, browser focus) that matter even without a native accessibility tree. No OS accessibility service has been tested with the game, and no platform certification is claimed.

| Platform | API / Standard | Features Planned | Status | Notes |
|----------|----------------|------------------|--------|-------|
| Android (priority) | Android system Back / predictive back | Single press opens pause during normal play | Required by #13 R9 — not verified on device | The edge-hold is only a second path; Back must work and must not be intercepted by the drag gesture. Respect #10 R1c: Exit is disabled during break/restore; pause still offers Continue/restart. |
| Android | Display safe area / cutout API via Godot DisplayServer.get_display_safe_area() | Keep HUD, buttons and pause entry out of unsafe areas | Required by #13 R7 — not verified on device | Safe-area rectangles vary by cutout/gesture bar. Test at 1080×1920 and tall 9:20 devices; wider than 9:16 is blocked by #13 R12. |
| Android | TalkBack / AccessibilityService | Expose menu, result and HUD semantics to screen readers | Not committed — outside Basic; no implementation | Native accessibility nodes for Godot Controls are engine/platform dependent and unverified. Do not claim TalkBack support. A blind player cannot complete the drag puzzle from audio alone; this is a Known Intentional Limitation, not a hidden promise. |
| Web / H5 (compatibility target) | Browser accessibility tree / ARIA | Semantic controls and screen-reader access for menus and results | Not committed — outside Basic; no implementation | A canvas-rendered game is not a semantic HTML page. H5 is a compatibility target, not a separate accessibility tier. Keyboard/focus behavior and touch-scroll suppression need real-device verification. |
| Web / H5 | Browser focus loss / visibility change | Cancel pointer gesture or pause the clock safely | Required by #4 input rules — not verified in browser | On blur/canceled input, cancel the pointer and never submit a stale gesture. Focus loss freezes counters; it must not silently fail the attempt. Test browser tab switch and incoming interruption. |
| Android + Web | OS font scale and display zoom | Match system large-text preference | Not committed — Standard adjustable text out of scope | Godot custom-drawn text does not automatically follow browser text zoom; the project uses its fixed 24 px floor and 4.5:1 target. Do not advertise system text-size support. |
| Android + Web | OS reduce-motion / color-correction settings | Automatically respect system-wide preferences | Not committed — Open Question | #8 R7 provides an in-game screen-shake off toggle, but wiring it to the OS reduce-motion preference is unresolved (#8 Q4). No automatic color filter integration is promised. |
| Android | Platform haptics | Additional feedback for break/win | Not in MVP scope | Haptics is not used for gameplay-critical information. If added later, it cannot be the only cue. |

---

## Per-Feature Accessibility Matrix

Rows cover all 20 entries in design/gdd/systems-index.md so a future system cannot enter scope without an accessibility owner. #1–#13 are Approved MVP design input; #14–#20 are Draft and are not MVP commitments. “Addressed” reflects design coverage only: Partial means requirements exist but implementation/verification is outstanding; Draft means outside MVP assessment.

| System | Visual Concerns | Motor Concerns | Cognitive Concerns | Auditory Concerns | Addressed | Notes |
|--------|----------------|---------------|-------------------|------------------|-----------|-------|
| 1 Scene & level structure | Small targets, safe area at cutouts, contrast against sky/water, wide-screen mask | No direct gameplay input beyond drag; pause edge depends on reachable screen area | Layout must make branch, moon and pile obvious; aspect mask explains the block in text | None | Partial | #13 R7 safe-area and #13 R12 aspect rules are inputs; rendered contrast and real-device safe area untested. |
| 2 Monkey data model | Six kinds need recognizable silhouettes; sick marker uses shape+color (Draft #14) | None directly | Weight/capacity differences may be hard to remember | None | Partial | Never rely on color alone for kind/sick; no approved expression in MVP. Human recognition not tested. |
| 3 Load solver | Load state must be visible through window/ring/pose, not tiny color changes; no numeric HUD by #13 R1 | None | Player must understand why a load fails without numbers | Warning sound optional (#16 Draft) | Partial | #14 visible expression/early diagnostics are Vertical Slice; load-communication gap already accepted in Systems Design. |
| 4 Drag & snap | Grey invalid port currently has no non-color backup; ghost/ring contrast to sky | 45 px pick radius is below 132 px target; small snap ring; single-finger path exists | Drag-to-snap is taught without words in levels 1–3 | Optional pick/snap sounds only | Gap / Partial | Add disabled-ring shape and effective 132 px hit slop; no text requirement is kept. No playtest yet. |
| 5 Mounting state machine | Window ring shrink and strain must be visible; color cannot be the only state cue | No extra input; no required simultaneous touches | Watching multiple windows at once can overload attention | Optional warning sound (#16 Draft) | Partial | #5/#9 win and break are visible through placement and fall; final window visuals need audit. |
| 6 Level data & validation | Author-facing validation text should be readable; not a player screen | N/A for players; offline tool | Author errors need specific messages | None | N/A (player accessibility) | Runtime only shows normal play; never use validation internals as player-facing error codes. |
| 7 Monkey pool & retrieval | Top-of-pile pickable state must not be communicated only by tint; pile is a world layer, never hidden | Only top monkey is pickable; enlarge effective hit area; 3×3 pile geometry may be tight | Player must remember that the top monkey is the only available one | None | Partial | #7 controls blocked_by/top-only. The visual top cue and touch spacing still need implementation and checks. |
| 8 Chain break & fall | Fall/splash movement; screen shake amplitude 8 px max for .4 s; no flash promised | No input during fall/restore | Failure should be readable without red error text | Optional slip/splash sounds | Partial | Approved #8 R7 requires an accessibility setting to set shake amplitude to 0; not implemented in the slice and needs a real-device motion check. |
| 9 Moon reach | Moon and reach feedback must be visible; glow/color not the only cue | None | Goal is constant: reach the moon | Optional win chime | Partial | Terminal state and star reveal give non-audio confirmation; no timing or aiming input. |
| 10 Fail & restore | Restore uses HUD fade and world restore, not a red failure screen; shelf alpha is not the sole signal | Zero input is required; optional tap can shorten | Automatic 1.8 s restore and retry prevent panic; no life counter | Optional restore sound | Partial | Timeout/daily branches are not MVP. An optional tap is never a reaction test. |
| 11 Stars & results | Stars are filled vs hollow with count; result rows need 4.5:1 contrast; reveal pacing | Buttons must meet 132 px target; single taps | Three clear rows and no failure/time tally; tap can skip reveal to final state | Optional star/win chime | Partial | #13 R10 dual coding is designed; contrast and reading pace at 1080×1920 not audited. |
| 12 Save & data safety | Persistent read-only banner and write-failed toast use explicit text and position | Clear-progress requires optional 2 s hold; settings controls need 132 px targets | Status messages are explicit, persistent while applicable, and do not block play | None (no audio content) | Partial | Minimal slice save lacks the production W1–W3 recovery and banner; those are still required before production. |
| 13 HUD & results | 24 px floor, ≥4.5:1 critical contrast, 2 px outline/dark backing, safe area, star dual code | All visible buttons ≥132 px; pause edge shortcut and Back path; no bottom HUD mis-taps | No in-run numbers, one soft hint from level 4, simple pause/result actions | UI sounds optional | Partial | Primary accessibility surface. Many requirements are specified in #13; no rendered contrast/device audit exists. |
| 14 Expression & posture (Draft) | Expression/pose/color for load state; must add non-color backup | None | Could add load clarity or clutter; attention budget unresolved | None | Draft — not MVP | If promoted, audit sick marker and load/panic expression; never rely on color alone. |
| 15 Pre-snap preview (Draft) | Preview ring/hover hints and ratio may add small color cues | Hover/dwell on touch could add motor burden | More preview information could compete with the snap ring | None | Draft — not MVP | Re-evaluate contrast, target size and attention before adding to MVP. |
| 16 Audio system (Draft) | No visual barrier directly; sounds need visible backups for critical events | Settings sliders/toggles need 132 px targets | Audio alerts can add attention load | Volumes, captions/mono not committed | Draft — not MVP | If audio ships, Basic requires independent volume controls and visible backup for every critical sound. |
| 17 Onboarding (Draft) | Tutorial text/symbol contrast and text size | Touch gesture guidance; no multi-finger assumptions | Must respect #13 R6 zero-text first 3 levels; avoid tutorial overload | Voice/captions not planned | Draft — not MVP | Review before promotion: no modal tutorial or forced reading without user consent. |
| 18 Acts & progress (Draft) | Map/node labels, locked-state color, safe area | Tap targets for level selection | Could add navigation complexity not needed in current 3-level slice | None | Draft — not MVP | Keep linear next-level flow as primary; do not add a map without an accessibility pass. |
| 19 Daily challenge (Draft) | Timer digits are an approved exception only for daily; contrast/size must still meet floor | Extra timer pressure could require timing assist | Timed mode can raise anxiety; no difficulty assist planned | Timer audio optional | Draft — not MVP | Not committed in MVP; revisit Basic/Standard timing promise before shipping. |
| 20 Monetization & ads (Draft) | Interstitial luminance/flash and popup contrast need review | Small close targets and forced waits are barriers | Unexpected interruptions break the low-load loop | Ad audio could be sudden/loud | Draft — not MVP | No ads in MVP/slice. Any future ads require their own accessibility review and must not block play. |

---

## Accessibility Test Plan

No accessibility-specific test has been run yet. The plan separates automated measurement, manual internal checks (including color-vision simulation) and user testing. “Not run” is not a pass. Owners use the studio roles named in the template; this is a one-person lean project, so a producer/QA appointment does not imply an external expert has signed off. Real-device tests must include at least one Android phone and one H5-capable mobile browser, with 9:16 and 9:20 portrait viewports.

| Feature | Test Method | Test Cases | Pass Criteria | Responsible | Status |
|---------|------------|------------|--------------|-------------|--------|
| Text and symbol contrast | Automated screenshot sampling, then manual verification | Every critical label, button, hint, star, banner, result row at 1080×1920 and 1080×2400; darkest/worst backgrounds | Text ≥4.5:1; icons/control boundaries ≥3:1; backing/outline present where contrast is not local. No fallback to “large text gets 3:1”. | ux-designer + qa-tester | Not run |
| Text size and clipping | Manual measurement at default and supported aspect ratios | Menus, results, hints, read-only banner, star glyphs; 9:16 and 9:20 | Critical text ≥24 px, titles ≥48 px, stars ≥32 px at 1080 design scale; no clipping/overlap with safe area. | ux-designer | Not run |
| Color-only indicator audit | Manual grayscale check plus color-blind simulation (Coblis or equivalent) | Snap invalid, load/window warning, stars, read-only banner, with all settings at default | Every signal still understandable without hue; no “Gap” row ships. | ux-designer + qa-tester | Not run — snap gap open |
| Snap invalid shape fix | Manual drag to NO_PORT and PORT_TAKEN targets | Valid, occupied, illegal and terminal ports while dragging | Disabled ring shape appears in addition to grey; no text added; valid targets unaffected. | gameplay-programmer + ux-designer | Not designed in slice |
| Touch-target geometry | Automated bounds check + manual thumb test | All buttons, result actions, pause hold zone, top monkey hit area at 1080×1920 | Visible buttons and pick target have ≥132×132 px effective hit area; adjacent targets do not steal input. Edge pause strip remains fully hittable by 0.5 s hold. | qa-tester | Not run — current #4 pick radius 45 px |
| Drag, deadzone and snap boundary | Manual touch trace at values around the thresholds | Press below/above 8 px deadzone; release inside/outside 0.6 grid snap; cancel; wrong-port; pointer loss | One finger only; above-deadzone drag registers; release outside cancels; invalid never mounts; no stuck drag after focus loss. | qa-tester | Not run |
| Pause and exit safety | Manual Android Back/gesture + edge-hold + state transitions | Normal play, fall, break_pending, PHASE1–4, after result, timeout closed (contract only) | Back opens pause; edge hold works at left/top; monkey hit has priority; Exit is disabled during break/restore; pause still offers Continue/restart. | qa-tester | Not run — no Android device |
| Restore timing and mandatory input | Automated tick assertions + manual play | Watch full restore with no input; tap once mid-restore; focus loss during fall | Restore completes without input in about 1.8 s; optional tap only shortens, never lengthens; no QTE window or fail for not tapping. | qa-tester + gameplay-programmer | Core timing tested headlessly; accessibility path not run |
| Screen-shake off setting | Manual on-device A/B and code-level offset assertion | Break with setting on and off; camera fields; fall/splash timing | Setting sets FX shift amp_px to 0; Camera2D position/zoom unchanged in both modes; slip/splash/timing remain; setting persists. | gameplay-programmer + qa-tester | Not implemented in slice |
| Photosensitivity / strobe | High-frame-rate capture review of break, fall, splash, win, result; ticker checks | Every VFX sequence and transition, at default settings | No more than 3 full-screen luminance flashes per second and no striping/repeating strobe; no flashing-only critical feedback. | ux-designer + qa-tester | Not run |
| Save status readability | Manual state injection for READ_ONLY and write failure | Startup read-only banner; failed save while playing; recovery; long strings at 9:16/9:20 | Text is explicit, readable, not clipped by safe area, persists while the state applies; toast stays until recovery or at least 5 s; never blocks play. | qa-tester | Not run — slice lacks production recovery/banner |
| Safe area, orientation and wide mask | Manual on-device display cutout/settings | Notch/cutout, gesture bar, rotated device, wider-than-9:16 viewport | Critical UI stays inside safe area; rotated or too-wide screen shows text instruction/mask; gameplay is not silently clipped. | ux-designer + qa-tester | Not run |
| Screen-reader/platform API claim check | Manual TalkBack enabling on Android | Pause, settings, result | TalkBack is not claimed; if exposed, elements are named/actionable in logical order. Otherwise record unsupported as a known limitation. | ux-designer | Not run |
| User testing — low vision/color vision | Moderated task with participants who use the features | Attempt levels 1–3 and a result; with simulator and real display brightness | Participant can find the top monkey, place it, explain why a port is invalid, and read the result without color help. | producer | Not started |
| User testing — motor / one-hand | Moderated task with one-hand or tremor-prone participant | Full first session, pause, retry, a level with an upper reach | Completes the loop without unintentional drops or needing two hands; reports where reach or precision hurts. | producer | Not started |

---

## Known Intentional Limitations

Every row is a risk the MVP accepts, not a claim that affected players do not matter. The tier column names what would normally cover the feature (or “Not tier-specific” where the approved GDD itself imposes the constraint). Items marked conditional are required if the relevant scope ships; they cannot be dropped by calling the feature “optional”.

| Feature | Tier Required | Why Not Included | Risk / Impact | Mitigation |
|---------|--------------|-----------------|--------------|------------|
| Screen-reader access to menus, HUD and puzzle | Comprehensive | No native accessibility tree work; TalkBack/VoiceOver behavior in Godot on Android/Web is unverified; a spatial drag puzzle is not made accessible by labelling controls alone. | Blind and low-vision players cannot independently complete the game from audio alone. | Large text, high contrast, linear flow, no audio-only information; do not claim screen-reader support. Revisit as a dedicated design, not a last-minute toggle. |
| Full input remapping and adaptive controller support | Standard | The MVP has one touch drag action only; no keyboard/controller mapping UI or platform remap integration. | Players who cannot perform a touch drag cannot complete it; OS switch/assistive touch may help but is not guaranteed. | Simple one-finger path and generous snap tolerance (0.6 grid); revisit an alternative input path before claiming Standard. |
| Adjustable text size and UI scaling | Standard | Fixed 1080-wide canvas layout and no settings flow; resizing all anchored controls is not validated. | Low-vision players who need larger text cannot enlarge it in-game. | 24 px critical text floor, titles ≥48 px, 4.5:1 contrast, safe-area anchoring; OS display zoom is not an advertised substitute. |
| Colorblind-mode presets | Standard | No separate palette modes; Basic relies on non-color backups. | Players with color-vision differences may miss a cue if a backup is missing. | Grayscale/Coblis check every cue; the grey snap audit gap must be fixed before shipping. Add presets only with protocol testing. |
| General reduced-motion mode | Standard | No app-wide setting for all transitions/parallax/expressions. Only the approved #8 screen-shake toggle is in scope. | Vestibular-sensitive players still see normal slip/fall/splash/result motion. | Keep shake short, limited and freely switchable off with amplitude 0; avoid camera movement and looping background motion; add a general mode if evidence requires it. |
| Mono audio, directional-audio indicators and full audio captions | Comprehensive | Audio system #16 is Draft/non-MVP; no directional or monaural sound design exists. | If audio is added carelessly, single-sided-deaf players may miss positional information. | MVP has no audio-only channel; any future sound must keep a visual backup. Do not ship information-carrying audio without one. |
| Audio volume controls and audio settings UI | Basic, conditional on any audio content shipping | #16 is Draft; #12 stores volume keys but the slice has no settings screen or implemented audio. | If sound ships before controls, players cannot adjust or mute it independently. | Treat independent volume sliders as a release blocker for first audio scope, not as deferred polish. The keys already exist in SettingsStore. |
| Difficulty options / assists | Standard | No difficulty selector or adjustable window; puzzle/level order is fixed. | Players needing an easier experience have only the forgiving retry loop and star headroom. | Keep failure non-punitive and levels short; test whether low-confidence players can still learn; do not promise an assist mode. |
| HUD repositioning | Comprehensive | HUD is deliberately minimal (top-left level id from level 4 and top-right stars); moving it conflicts with the approved fixed layout. | Players with narrow effective fields may struggle with the small HUD elements. | Large HUD glyphs, 4.5:1 contrast, safe-area placement; #13 also deliberately has no bottom HUD. Revisit when a HUD settings screen exists. |
| High-contrast mode and full subtitle customization | Exemplary | No separate high-contrast theme or subtitle style UI. | Players who need a higher contrast theme than the default have no in-game alternative. | Default must meet 4.5:1; use dark backing/outline; there is no voiced content to subtitle. Do not claim these modes. |
| One-hand layout / reach assistance | Not tier-specific (beyond Basic) | The game uses one finger but has no one-hand remapping or reachable-area layout; upper branches may be out of comfortable thumb reach. | A player with limited reach or grip may need to reposition the phone or cannot complete a high branch. | Accept and observe in one-hand user testing; consider lowering target height in future levels instead of assuming reach. |
| Visible pause button | Not tier-specific; approved #13 R9 explicitly hides it to avoid accidental taps | Pause is system Back/Escape or a hidden 0.5 s edge hold; no visible Pause control. | Players may not discover pause, and the edge hold is hard for some motor impairments. | Keep the entire left 40 px/top 150 px zones live, support platform Back, keep pause available during restore, and record discoverability in playtest. This can be reconsidered if evidence shows it is missed. |
| Replayable tutorial or Help page | Standard | No Help screen or tutorial text storage; early levels teach wordlessly per #13 R6, with a one-shot hint only from level 4. | Returning players or those who miss the gesture may remain stuck; hints cannot be recalled. | Keep the drag gesture consistent, show star preview and result rows, and record confusion in playtest. Consider a help sheet without adding text to levels 1–3. |
| System-wide reduce-motion / color-filter integration | Not committed | The single #8 screen-shake toggle is in-game; automatic consumption of OS motion/color-correction preferences is unresolved (#8 Q4). | A player expecting their system setting to apply must find the in-game toggle. | Document the manual toggle; add OS integration only after platform verification. |
| Device orientation / wide-aspect gameplay | Not tier-specific; approved #13 R12 blocks wider than 9:16 | The portrait puzzle is not laid out for landscape or wide tablet windows; a mask blocks play. | Landscape-only or wide-screen users cannot play until they rotate. | Show a clear text instruction in the mask and support 9:16–9:20 portrait. Do not silently crop the puzzle. |

---

## Audit History

No independent accessibility audit, contrast measurement, color-vision simulation session, on-device screen-reader test or user test has been completed. This table records authoring checks only; they do not certify the document or the game.

| Date | Auditor | Type | Scope | Findings Summary | Status |
|------|---------|------|-------|------------------|--------|
| 2026-12-22 | lead (AI author; not independent) | Authoring self-check — not an audit | New design/accessibility-requirements.md against the 13 Approved GDDs, architecture rules and template | Drafted Basic commitments and all required sections. Caught and retained the approved #8 R7 screen-shake off setting; preserved #13 R6 zero-text first three levels. Open gaps: snap-invalid has no non-color shape, #4 pick radius is 45 px versus 132 px target, no rendered contrast/device evidence; user and test-plan items not started. | Draft authoring — not audited |

---

## External Resources

These are design references, not evidence that a standard has been met. Engine-specific limits and the project's own approved GDD take precedence.

| Resource | URL | Relevance |
|----------|-----|-----------|
| WCAG 2.1 (Web Content Accessibility Guidelines) | https://www.w3.org/TR/WCAG21/ | Contrast, resizing, focus and non-text contrast targets (design floor, not a conformance claim) |
| Game Accessibility Guidelines | https://gameaccessibilityguidelines.com/ | Game-specific Basic-tier checks for controls, feedback, and temporary needs |
| WebAIM Contrast Checker | https://webaim.org/resources/contrastchecker/ | Manual sRGB contrast measurement for text and control boundaries |
| Coblis Color Blindness Simulator | https://www.color-blindness.com/coblis-color-blindness-simulator/ | Simulate protanopia, deuteranopia and tritanopia on gameplay screenshots |
| Android Accessibility overview | https://developer.android.com/guide/topics/ui/accessibility | Platform terms for TalkBack, touch targets, and system settings; no integration is claimed here |
| AbleGamers Player Panel | https://ablegamers.org/player-panel/ | Possible source for paid/arranged user testing with players with disabilities (not engaged) |

---

## Open Questions

| Question | Owner | Deadline | Resolution |
|----------|-------|----------|------------|
| What non-color shape should mark a disabled port without adding text or conflicting with #4 R4? | ux-designer + lead designer | Before port visual implementation | Open — proposed crossed/broken ring; needs approval and a #4-compatible spec |
| May the top monkey's effective hit slop grow from #4's 45 px radius to a 132×132 px target, and how does that interact with pause monkey-hit priority? | gameplay-programmer + ux-designer | Before touch UI implementation | Open — accessibility floor says yes; implementation must preserve pick geometry and pause priority |
| Is the hidden pause edge hold discoverable enough, and can a hint/visible affordance be added without violating #13 R9 and #13 R6? | ux-designer + producer | Before playtest sign-off | Open — test with real players; system Back is the only obvious route today |
| Should the in-game #8 shake-off toggle follow the OS reduce-motion preference automatically (#8 Q4)? | technical director + ux-designer | Before Android release | Open — in-game toggle is required regardless; OS wiring unverified |
| Are the chosen text scale floors (24 px critical text, 48 px titles, 32 px stars) achievable with the final font and button layout on 9:16–9:20 devices? | ux-designer | Before visual implementation is frozen | Open — currently targets, not measured on rendered UI |
| How will the worst-case contrast be measured over the gradient sky/water and moon glow? | ux-designer | Before visual acceptance | Open — sample final screenshots; add dark backing/outline where a flat sample fails |
| When #16 audio enters Vertical Slice scope, who wires the independent volume sliders and tests that no cue is audio-only? | gameplay-programmer + audio designer | Before any audio ships | Open — audio is Draft/not MVP; cannot be waived once sound ships |
| When will a low-vision/color-vision session and a one-hand/motor session be arranged for the first playable? | producer | Before claiming Basic is verified | Open — none scheduled; human playtest remains NOT ASSESSED |
| Is a separate help sheet or replayable tutorial needed for returning players? | ux-designer + producer | After first playtest | Open — no Help page in MVP; early levels are text-free by #13 R6 |
