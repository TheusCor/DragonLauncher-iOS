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
