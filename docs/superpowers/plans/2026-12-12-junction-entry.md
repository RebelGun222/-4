# Честный вход к мельнице

**Goal:** Враг больше не возникает в теле героя при входе к мельнице; решение одно для короткого и длинного пути.

**Design:** Establish a 105-world-unit clearance around the four player arrival anchors for the first spawn in room 3 on floor 1, including the unlowered shortcut's approach. Leave any valid existing placement intact. For only the too-near foes, select the closest available one of four fixed points in the existing spawn band, at least 47 units from all other foes. The points are mutually at least 100 units apart; at most three other foes block at most one point each. Preserve encounter count, enemy cooldown/damage, seeded random draws, door logic and saved room return behavior. No time-limited invulnerability.
**Ref:** Overhaul plan B.1, B.4, C.2; observed overlap from north in actual seed 1A.
**Stack:** Rust Game::enter, Godot integration test.

- [x] RED read all four arrival positions from actual room logic and verify enemy spacing on exact 1A and a batch of seeds. Route test reproduces actual overlap with normal north entry.
- [x] GREEN share entry anchors between movement and spawn filtering. Change only first spawns at the junction with deterministic nearest clear placement, no resampling and no change on re-entry.
- [x] Validate both actual entries with keyboard/game input in X11, the four anchors in unit tests, map, route, forge and all previous playthroughs. Compare HP/time.
- [ ] Verify exact remote source, CI on both platforms, and the playtest package.

## Local evidence

Seed 1A at north arrival (480, 185) previously placed an enemy at (458.8, 182.8), roughly 21 units away. Test covers 512 unique seeds and both entry paths, asserts unrelated enemies and crate RNG are unchanged, and checks all door arrivals regardless of path. Actual movement verified both routes at 960×704 and 800×586. Eight full automated wins and bank amounts matched; AB was unchanged, the 1A runs took up to 4.6s longer. The fixed short scripted path finished with less HP in two long-route cases; not evidence of human difficulty.
