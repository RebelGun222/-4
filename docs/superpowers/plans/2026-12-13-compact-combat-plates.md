# Compact Combat Plates Implementation Plan

> **For agentic workers:** Execute test-first and verify the actual game window before delivery.

**Goal:** More of the game visible without making live combat information harder to read.
**Architecture:** Keep canvas size, minimap hitbox, controls, state and all item semantics. Use bounded plates instead of dimming the entire frame width. Combine health label and exact HP into one line with the same bar; retain names of floors in the expanded map title. The four critical groups stay in stable positions: HP, weapon, resources and dash.
**Tech:** Existing Godot 4.4.1 CanvasItem, no new runtime assets or dependencies. Rust unchanged.
**Spec:** “Улица под водой” visual contract in 2026-12-11-drowned-street-overhaul.md and user feedback about overloaded interface.

- [x] Extend the HUD regression to require distinct bounded plates, space left bare for scenery, exact HP and map floor names. Fail on old tree.
- [x] Draw dark backing only behind each group. Fit all shipping Cyrillic weapon names and contexts (normal, frost, quick crossbow with ammo, heavy crossbow with ammo and pierce, reload and debug), label/exact HP, coins, key, ready/cooling, no brew/one line/two lines. Only draw the second row when it carries information. Keep minimap click/Tab and full-map legend.
- [x] Capture 1A baseline and candidate at the same tick, compare pixels outside HUD and opacity samples, inspect both window sizes. Run the full Linux suite and use existing native Windows click/regression checks (positions of the HP bar and dash timer deliberately retained).
- [ ] Verify exact commit, guarded dev/who-must-burn update, matching exports and native Windows evidence. No main or release.

Local evidence: the 1A fixed-seed frame changed 48,200 pixels only in y0–88; the HP and dash bars sampled at the same coordinates were identical. Both display sizes captured the first fight, and a 960×704 run reached the return ending with Q/boost and all bosses. Full scoped headless regression: 73 Rust tests, 19 auto victories and identical route/ending metrics relative to the parent. The compact Xvfb screenshot harness occasionally reported a Godot resource at shutdown, also seen on the parent; the frame capture and scenario succeeded. Native Windows has a separate acceptance gate.
