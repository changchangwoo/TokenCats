# Desktop Cat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let one owned cat leave the notch, quietly report Claude/Codex session states, open the original terminal session when supported, and earn passive bond only while visible on the desktop.

**Architecture:** `AgentHub` remains the sole source of session events and results. A small `DesktopCatModel` owns the selected cat, event reaction, and visibility; a separate transparent panel renders it. Terminal identity and jumping use a versioned `SessionJumpTarget` plus isolated navigators, so a terminal integration can be added or removed without touching cat UI or session ranking.

**Tech Stack:** Swift 6, SwiftUI, AppKit `NSPanel`, the existing JSON hook/socket, local JSON files, `swift test` for core rules, Xcode Debug build and snapshots for UI.

**Spec:** `docs/superpowers/specs/2026-10-25-desktop-cat-design.md`

## Global Constraints

- macOS 14+, no account or network requirement for the desktop cat.
- Only one owned room cat can be outside; it is independent of the agent session it reports.
- `Stop` means an assistant turn completed; `SessionEnd` does not play the completion sound.
- Keep generated `Resources/CatArt` untouched and reuse `idle`/`groom` clips.
- Do not read or display prompts or response bodies in the session list.
- cmux default socket mode cannot be silently changed; exact jumping requires verified capability and explicit user setup where needed.
- A failed or unsupported jump never marks a result as seen.

## Review Focus

- Duplicate `Stop` events for one turn: one visual/sound reaction, one result.
- Same project in two terminal tabs: target the recorded tab ID, never infer from cwd/title.
- Session closes before click: show target-gone, retain unread result.
- Pet hidden or Mac asleep between minute ticks: no passive bond credit for hidden time.
- cmux socket rejects external access: show setup-needed, leave cmux security settings alone.

---

### Task 1: Generalize session location

**Files:**
- Create `app/TokenCats/Core/Agents/SessionJumpTarget.swift` (Codable target and detection rules).
- Modify `app/TokenCats/Core/Agents/AgentSession.swift`, `SessionSnapshot.swift`, `RecentResults.swift`, `AgentHub.swift`, `ProcessInspector.swift`.
- Modify `app/TokenCats/Resources/tokencats-hook.py` to send safe terminal IDs from environment.
- Test `Tests/TokenCatsCoreTests/Agents/SessionJumpTargetTests.swift` and existing agent tests.

**Interfaces:** `SessionJumpTarget.detect(environment: [String:String], tty: String?) -> SessionJumpTarget?`; `AgentSession.jumpTarget: SessionJumpTarget?`; the hook payload has optional `terminal_target` while old `orca_terminal` remains readable.

- [ ] Write failing tests for Orca, cmux (even though `TERM_PROGRAM=ghostty`), iTerm2, WezTerm, Terminal TTY, nested tmux, unknown target, and old session/result JSON.
- [ ] Run focused agent tests to see expected failures.
- [ ] Add the target value and propagate it through live events, persisted snapshots, and recent results. Preserve old data decoding.
- [ ] Run focused tests, then `swift test`.
- [ ] Commit the isolated session-identity change.

### Task 2: Terminal navigator registry and adapters

**Files:**
- Create `app/TokenCats/Core/Agents/SessionNavigationPlan.swift` (pure capability/outcome and target validation).
- Create `app/TokenCats/Features/Shared/SessionJumper.swift` and terminal-specific adapter files in `Features/Shared/Navigation/`.
- Replace direct Orca use in `Features/Shared/SessionNavigation.swift`.
- Test `Tests/TokenCatsCoreTests/Agents/SessionNavigationPlanTests.swift` and adapter command builders.

**Interfaces:** `SessionJumpCapability = exact | needsSetup(reason) | unavailable(reason)`; `SessionJumpResult = succeeded | targetGone | permissionDenied | failed(reason)`; `SessionJumper.capability(for:)` and `jump(to:) async` select an adapter by target kind. `AgentHub.finishJump(id:succeeded:)` remains the acknowledgement gate.

- [ ] Write failing tests that a provider is selected by target type, missing/stale targets never count as success, cmux denied socket access reports setup-needed, and a duplicate cwd cannot redirect a jump.
- [ ] Run focused tests to verify failure.
- [ ] Implement Orca, iTerm2 URL, Terminal.app TTY/AppleScript, and WezTerm CLI adapters. Add nested tmux selection only when both inner pane and outer host target are unambiguous.
- [ ] Implement the cmux adapter with explicit workspace/surface IDs. Detect socket access; on default denial report needs-setup. Only perform `select-workspace` and `focus-panel` after access is verified; never flip cmux's mode from TokenCats.
- [ ] Run focused tests, `swift test`, and a Debug build. Manually verify each installed terminal available on the test Mac; document unverified adapters as such.
- [ ] Commit navigation adapters and compatibility notes.

### Task 3: One outdoor cat and passive bond

**Files:**
- Create `app/TokenCats/Core/Cats/DesktopCatSelection.swift` (persisted selection/sound/position rules).
- Modify `app/TokenCats/Core/Support/DataFiles.swift`, `Core/Settings/Backup.swift`, `Core/Cats/CatBond.swift`, `Features/Cats/CatBondModel.swift`.
- Modify `Features/Cats/CatRoomStage.swift`, `Features/ClosedNotch/ClosedNotchView.swift`, `Features/Cats/MyCatsView.swift`.
- Test `Tests/TokenCatsCoreTests/Cats/DesktopCatSelectionTests.swift`, `CatBondTests.swift`, `CatRoomTests.swift`, backup tests.

**Interfaces:** `DataFiles.desktopCat: JSONFile<DesktopCatSelection>`; `DesktopCatSelection.catID: String?`, `soundEnabled: Bool`, `position: DesktopCatPosition?`; `CatBondBook.pausePresence(for id: String)`; passive accrual receives only the one selected and effectively visible ID.

- [ ] Write failing tests for one cat outside, switching/returning, one-cat household, missing or released cat, backup round trip, manual room bond still working, and no hidden-time bond.
- [ ] Run focused tests to see expected failures.
- [ ] Implement persisted selection, room/closed-notch filtering, collection label/menu, and changed bond tick target. Clear the presence clock whenever the pet becomes hidden.
- [ ] Run focused tests and `swift test`.
- [ ] Commit selection and bond behavior.

### Task 4: Floating cat, status tray, and completion sound

**Files:**
- Create `app/TokenCats/Features/DesktopCat/DesktopCatModel.swift`, `DesktopCatPanel.swift`, `DesktopCatView.swift`, `DesktopSessionTray.swift`, `DesktopCatSound.swift`.
- Modify `app/TokenCats/App/TokenCatsApp.swift` and `Core/Agents/AgentHub.swift` to publish live completion events without replay on recovery.
- Add one licensed short `meow` audio resource under `app/TokenCats/Resources/` with attribution.
- Test `Tests/TokenCatsCoreTests/Agents/DesktopCatEventTests.swift`; verify UI with Debug build and snapshots.

**Interfaces:** event reducer consumes `HookEnvelope` transitions and yields `groom`, `attention`, or `none`; `DesktopCatModel` owns only presentation and sound cooldown. The tray receives `AgentHub.sessions/results` and delegates row clicks to `SessionJumper`.

- [ ] Write failing event tests for `Stop` versus `SessionEnd`, duplicate/rapid completions, approval priority, error, mute, and restart recovery.
- [ ] Run focused tests to see expected failures.
- [ ] Implement the fixed, draggable, non-activating panel with static idle frame; run a frame timer only for the 10-frame groom clip. Save and clamp its position across displays and hide on fullscreen/lock.
- [ ] Implement the tray, sound toggle, return-to-notch action, capability messages, and successful-jump acknowledgement. Add localizations and sound attribution.
- [ ] Run `swift test`, Debug build, snapshots and visual inspection on notched/non-notched display and fullscreen.
- [ ] Commit desktop presentation and sound.

### Task 5: Integration and release checks

**Files:** README/README.ko.md, existing agent/room tests, and any narrow fixes found by real use.

- [ ] Run Claude and Codex sessions concurrently; verify working, approval, completion, error, unread ordering, and exact jump when supported.
- [ ] Test cmux in default socket mode and explicit external-access mode. Never claim exact support unless the actual target surface focused; capture the result in docs.
- [ ] Test pet/room selection, app restart, backup restore, display disconnect, fullscreen, sound off, and bond accrual after sleep.
- [ ] Run `swift test`, Xcode Debug build, `scripts/snapshot.sh`, and `scripts/compare-snapshots.py`; resolve only concrete regressions.
- [ ] Update documentation with the verified terminal support matrix and installation/permission behavior. Commit final narrow fixes and docs.
