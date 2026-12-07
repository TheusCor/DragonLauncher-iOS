# Dragon Launcher — development guidelines

iOS Minecraft Java launcher derived from Amethyst-iOS. Preserve upstream license and attribution. Main test device: iPhone 15. User-facing project language: Brazilian Portuguese.

## Known-good baseline
- Commit e46c14dcba411b6779be222086cbf1c820e93132: v0.1 Alpha, independently signed as org.theuscor.dragonlauncher.
- Device test 2026-12-07: iOS 27.2, Java 8u472, Forge 1.7.10-10.13.4.1614, 19 Forge mod entries, DBC 1.4.85, JRMCore 1.3.51, JBRA 1.6.52, two local worlds loaded.
- GetMoreRam increased-memory-limit entitlement observed YES; 2692 MB configured heap limit, TieredStopAtLevel=1, JIT mapping 128 MB. This is a test observation, not a recommended universal RAM setting.
- Known issues: JIT CodeCache stops compiling, GL 1280 errors, obsolete selected control file causes startup warning; alternate controls work. Long-session stability, multiplayer and FPS not yet measured.

## Guardrails
- Keep bundle ID and storage paths stable; never break existing worlds, accounts, profiles or controls.
- Prefer incremental commits on feature branches; review changes and build before merging. Do not change Java ABI, renderer, JIT, signing or memory defaults in visual-only changes.
- Target stable 60 FPS on iPhone 15, not unlocked FPS at the cost of thermal stability.
- Use the Dragon identity workflow for independently identified IPAs; verify artifact identity and version. Distinguish source changes, successful CI, and on-device testing.
- Visual palette: #141414, #222222, #D91620, #E4C29F, #F5F5F5; brighter red allowed for readable small controls. Native UIKit first, no costly game-time animations.
- The approved red and soft gold dragon icon must be imported from the original approved image; do not silently substitute a different emblem.

## Visual finish and next input milestone
- v0.2.2 Build 5: successful CI and iPhone 15 screenshots confirm home dashboard, profile screen and navigation; full game launch after visual update remains untested. Build 6 addresses clipped Settings tab, duplicate top item, profile selection styling, compact cards and a touch/gamepad center using existing editors. Keep input implementation unchanged until v0.3.
- Owner has an Xbox Series X controller. v0.3 must prioritize floating touchscreen analog, configurable HUD, physical gamepad support with complete gameplay/menu navigation, and an optional Dragon Block C preset. Investigate real DBC key bindings, modifiers/combinations, hold/release handling, conflicts, cursor/menu navigation, reconnects and touch HUD hiding. Validate on iPhone 15 using the actual Xbox controller; do not claim full mod compatibility from compilation alone.

- Build 6 screenshots: top duplicate resolved, bottom tabs fit, profile highlight visible; control segment collapsed to a line. Build 7 uses explicit 44pt touch/gamepad selection buttons and compact settings headings, preserving existing options. RAM shown as 4834 MB in screenshot (not a change to defaults; verify on-device before gameplay). No input-engine changes in this build.

- Build 7 iPhone screenshots verify both control tabs, expanded settings and tab navigation. Build 8 fixes clipped value rows via subtitle layout, moves long JVM/environment fields into explicit editors, shortens slider labels and translates remaining visible settings. Existing input, JIT and RAM defaults unchanged; test actual game launch before declaring visual baseline complete.

- Build 8 screenshots confirm translated settings, readable JVM and environment value rows, RAM slider and icon selector, plus branded sidebar. Remaining visual defect: inactive JIT spinner leaves an empty toolbar circle. Build 9 removes the spinner item once a status check finishes; retains existing activation logic. Minecraft launch, actual editing/persistence and gamepad gameplay remain to be validated on device.

- Build 10 Liquid Glass visual edition: Apple public UIGlassEffect navigation and glass button configurations on iOS 26+, fallback blur/tinted buttons on older systems. Original static voxel artwork, wine gradient, translucent cards and large titles. Build 9 commit 779b8a7 retained as rollback. No runtime/input changes; verify layout, accessibility, app icon, settings, game launch and memory on iPhone before approving. 60 FPS is a target, not a measured result.

- Build 11: user requested a restrained fluid tab highlight, inspired by the Apple Games screen recordings. One shared glass selection follows taps via spring animation and horizontal drag with bounded stretch, preserving existing page routing, safe areas and Reduce Motion behavior. Home polish: uniform warm glass shortcut tint, capsule buttons, compact banner and branding. Actual refraction, gesture interactions and launch must be verified on iPhone; no gameplay/input changes.

- Build 12 approved home concept: remove duplicate Instâncias, Controles and Desempenho shortcuts (still accessible via tabs); retain Modpacks in the translucent selected-profile card, larger swipeable local-art landscape banner with page dots (no advertisements), and compact runtime summary. Bell opens existing news page without fabricated unread indicators. Improve tab glass transparency and elastic response while retaining Reduce Motion behavior. Build 11 remains rollback reference. No changes to game input, runtime or storage. Verify physical device layout, horizontal and vertical scrolling, tab drag and rapid taps, bell, profile selection, modpack installer and Minecraft launch before freezing visual baseline.

- Build 13 is explicitly landscape-only: three new original perspective voxel illustrations (sunset river, green forest, moonlit terrain), 1000x540, built offline; home carousel preferred 164pt with intrinsic image compression fix and accessibility growth. Keep all other screens, navigation, news, profiles, settings and game runtime unchanged. Build 12 remains rollback point; verify banner sizing, swipes and Minecraft launch on iPhone before freezing visual baseline and starting v0.3 input work.

- Build 14: owner requested final home disclosure control next to selected profile. One native glass chevron shows/hides both Modpacks and game configuration together; defaults collapsed, retains state while switching tabs, respects Reduce Motion. Landscape, Play, Change profile and navigation stay visible; no artwork, input, runtime, memory or JIT changes. Build 13 remains rollback. Verify the two disclosure states, repeated taps, modpack installer and Minecraft launch before moving to v0.3.

## v0.3 input development
- Build 14 visual baseline approved by owner on iPhone (disclosure toggle verified); game launch still requires regression testing. Preserve alpha-v0.2-ui unchanged at f8e0278. New branch alpha-v0.3-controls starts here.
- v0.3.0 Alpha Build 15: opt-in floating touchscreen joystick, eight-direction digital WASD, configurable diameter, opacity, travel sensitivity and deadzone, lower-left free touch region, moving origin, no new render loop. Existing HUD takes precedence; only standalone movement controls/fixed joystick hidden in gameplay when floating mode is available. Cancel on release, touch cancel, grab changes, app interruption, menu actions, rotation and hardware connection. Physical keyboard/gamepad disables floating to reduce input conflicts. No JSON layout edits, no JIT/render/Java/RAM changes. CI C tests for directional math; verify simultaneous camera, hotbar, menus, mod commands, device interruption, hardware connection, and actual DBC play before considering feature complete. Combined HUD bindings and custom non-WASD movement are not yet fully arbitrated; Xbox presets and full HUD editor remain later milestones.

- Build 15 first CI run 47860315746: movement math tests passed; native compilation failed at SurfaceViewController.m lines 134–135 because CGPoint property getter results cannot be assigned by component. Fixed by assigning the entire CGPoint via CGPointMake. Re-run CI before installing; no IPA was produced by the failed run.

- Build 15 corrected CI 47862049325 succeeded, including movement math and IPA verification; on-device joystick test outstanding. Owner requested batching HUD work to minimize sideloads.
- Build 16 HUD batch: visible scrollable toolbar, add/edit/remove/duplicate buttons, drawers and joystick, undo/redo, 16pt grid/smart/free snap, editor/game/menu previews, safe-area controls, per-button SF Symbols and font size, save/copy/JSON share, read-only sorted layout picker, dirty-state comparison, atomic save/collision guard, use profile override, deep snapshot and shared dictionary fixes, touch cancellation. Existing files untouched on install. Direct JSON import, complete drawer orientation undo and all-source input arbitration are not implemented in this batch. UIKit interaction tests and device validation still required; Xbox mapping and DBC presets remain later milestones.

- Build 16 pre-install review: preserve legacy/unknown key mappings in picker, add iOS 14 toolbar fallback, avoid reapplying unchanged button title in layout, persist profile-specific HUD selection on disk, add drawer orientation/child-state undo and redo. Still requires CI and device regression tests; direct external file import and multi-source input arbitration remain future tasks.

- Build 16 CI 47866864579 succeeded. Owner device report: DBC and floating joystick work; double-forward sprint fails due to recentering. Approved reference for professional Dragon HUD Studio, but requested joystick first.
- Build 17: dynamic minimal thumb and six-dot trail, optional circle, slightly wider left free-touch region, sprint gesture with 320ms release window and short initial forward action, nearby forward retap retains origin. Added C sprint tests; sprint emits Left Ctrl while moving forward, cancels on neutral/other direction/interruption. Switches in Settings > Controls. Existing layout, HUD editor, JIT/Java/RAM preserved. Full multi-source key arbitration pending; Left Ctrl must be sprint key in Minecraft. Device testing pending; HUD Studio redesign is next coding milestone, not included here.
