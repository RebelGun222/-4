# Context HUD Implementation Plan

> **For agentic workers:** Run the red test, build the state mapping and compact rendering, then verify ordinary inputs and screenshot layout.

**Goal:** The player sees what they can use now, rather than an inventory of empty slots. Health, weapons, loot and minimap stay easy to locate. Preserve Rust rules and all inputs.

- [ ] Extend the arena HUD test with snapshots for empty/carried/active brew, ready/recharging dash, and axe versus crossbow. Assert the panel bounds against attack and map zones. Fail on the old scene.
- [ ] Render the brew hotkey and count only while carrying one; show the damage-boost timer even after spending the last charge. Put a stable Space dash indicator and recharge bar beside it. Keep the familiar HP and map positions. On the crossbow, put R and bolt counts together without replacing current damage; neither appears on melee or staff.
- [ ] Test the display after a real first-room dash, Darya's real reward, a real Q, and real weapon pickup/reload. Verify all older routes, outcomes, combat cases and profile changes. Capture normal and compact Linux windows; do not call a scripted route human testing.
- [ ] Exercise the same fixtures on Windows and confirm the native window and private download before delivery.
