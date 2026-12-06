# Cursed Watch 0.6 — development record

## Preserved baseline
0.5 passed GitHub Actions run 47676478218 on Windows and Linux (Rust tests, native build, Godot import, smoke test, exports). Its release publication was skipped for the PR. The original hero/axe clip (8 frames) stays unchanged.

## Changes
- axe_combo.webp: 1440 × 272, 8 × 2 independently generated and alpha-cleaned frames, 180 × 136 each. Reverse strike and overhead crushing strike, synchronized to Rust phase and release. Visual consistency still requires in-game review.
- floor_materials.webp: 1280 × 384, 30 RGB square textures, 128 × 128. Each floor has ten interchangeable edge-matched variants; all opposing boundary samples match exactly. A room is still 12 × 6 logical cells, composed into a cached 1536 × 768 image plus continuous room-scale shading. Layout and collision coordinates unchanged.
- Enemies: 0.34 s melee sector, 0.48 s ranged windup and retreat, 0.57 s charge, boss fan (0.65 s) and slam (0.72 s). Stagger interrupts preparation. Warning rays and regions use the same attack direction, reach, and geometry as simulation.
- Four seeded arrangements of crates and traps, and deterministic small visual props.
- Synthesized weapon, damage, enemy, dash, pickup and ambient sounds.
- Auto-updater: download progress, skip, SHA-256 and exact file length, child startup handshake, failure marker by digest. Old process remains alive until the new one acknowledges initialization, so launch failure returns to the old menu. A successful child is separate from the previous directory. This protection applies when upgrading *from 0.6 or later*; 0.5 cannot retroactively acquire this handshake.
- CI local HTTP fixture: download and launch real exported game with synthetic version 6 from marker 5, cached launch, current version, corrupted digest, failed executable, path traversal, cancellation, preserve old marker and fixture save. This is not a test of two independently published GitHub releases.

## Next 0.7
1. Verify the 0.6 final Actions run and both platform exports. Test an actual published 0.5 → 0.6 transition and then 0.6 → 0.7 startup rollback; confirm same save data and online/offline behavior.
2. In-game visual review of new attack frames against the original, tune contact and cancel windows. Improve directional sprite variants if necessary; preserve the first strike.
3. Add distinct art and mechanics for the first two floor bosses, readable multi-phase behavior, and room hazards.
4. Implement a data-driven artifact/synergy system with tests; add optional room events, more destructible props and meaningful reward decisions.
5. Improve real sound assets, ambient layers, lighting, and profile texture caching, frame time, and update download behavior. Avoid replacing proven art with concept mockups.
