# Underfloor entry: two distinct approaches

**Goal:** Make the first Underfloor fight recognizably different from the salt-cellar crossfire. Two shooters guard the left branch behind shared cover; three advancing melee enemies occupy the right side. The player may hold the protected arrival, move left to pressure the shooters or sweep the right side before closing. There is room to retreat without immediately taking a random contact hit.
**Scope:** Floor 3 room 0 only. Keep five foes, two ordinary destructible crates, health and cooldowns, door logic, item RNG, rewards and all other layouts. Issue one concise encounter cue. Readable gameplay geometry takes priority over adding effects.

1. Introduce a 128-seed test in `src/game.rs` for formation, shared projectile cover, side clearances, no traps and identical RNG position. Confirm it fails on the old formation.
2. Add a fixed base formation in `Game::enter` using the current jitter. Define the crate anchors only for the Underfloor entry. Add a cue in the existing room note.
3. Extend `godot/tests/full_run_test.gd` to detect that first entry, record HP/time, and capture a window frame. Check three normal Windows window routes via `tools/windows_windowed_routes.ps1` and include one capture in existing native CI evidence.
4. Run Rust suite and existing Godot input/route regression. Compare eight matching seeds across three story choices using the old and candidate rules; do not treat bot metrics as human balance. Review captures at 960×704 and 799×586.
5. Verify frozen candidate and CI. Only develop on `dev/who-must-burn`. No release, Steam or main changes.

### Local evidence
- RED: seed 0 lacked the role split. GREEN: 128 formation/seed checks, arrival margins and identical RNG draws. Seed 1A: two actual hostile shots hit one crate with no player attack; the other crate stayed intact.
- 75 Rust tests passed; 19 full scripted wins with expected endings, prior scenario checks and smoke passed. Real X11 render at 960×704 and 799×586, plus normal return route completed in both. This is not a human playtest.
- Paired baseline 7d392690 and candidate, different rebuilt Rust DLL equivalents, seeds 1, 2, 3, 4, 11, 1A, A5, AB, three name choices: 24/24 wins and expected endings in both. Mean: room HP loss -0.50 → 0.00; room seconds 6.64 → 4.56; final HP 90.38 → 89.88; final bank 148.12 → 148.62; run seconds 160.27 → 157.57. Timings are simulated seconds; rewards and stats were not edited. Faster route locally is input-driver evidence, not a human difficulty verdict.
