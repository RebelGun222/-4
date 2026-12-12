# Повторить карту без нового случайного забега

**Goal:** После гибели не надо идти в меню и заново искать карту, чтобы попробовать другой выбор или повторить баг.

**Design:** Defeat shows the original seed visibly as «Код карты», a primary retry button with T, and an unchanged Enter return. The fresh attempt uses the same deterministic maps and initial foes, keeps normal between-run progression, and resets choices, inventory and room state as with any new run. It is not a mid-run save or identical replay. Victory is not reset by T.
**Architecture:** Rust command validates state and reuses the recorded seed directly (not the rendered text); canvas defeat UI routes key/click to the same command. Use established title palette and ferryman fall animation. Overhaul D.1/E.
**Stack:** Godot 4.4.1 / Rust.

- [x] RED test same seed, reset state, paid loot once, absence of action in hub/live/win. Integration test takes real damage to death and checks both input paths plus Enter.
- [x] GREEN implement explicit dead-only command and distinguish defeat actions from victory/hub. Render the code and both buttons with no overlap.
- [x] Regression: 960×704 and 800×586 Linux actual game window, dedicated test, prior 38 Rust + new test, 23 focused Godot tests and full eight runs. 
- [ ] Verify exact remote source and Windows headless CI before delivery.

## Evidence

The new Rust test fails before retry is added, then proves map identity, initial enemy types and placement, preservation of bank/rank and one settlement, and run-state reset. Godot takes real damage through three deaths and exercises keyboard, click, same-seed restart, no in-combat restart or strike, and Enter. The two window captures show both actions fit at 960×704 and 800×586. The eight regression runs reached the same endings.
