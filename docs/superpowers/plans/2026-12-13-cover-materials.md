# Destructible cover from the flooded village

Observed in 1A: the same bright stock crate dominates all three zones, even
where the rooms, enemies and reward objects have been replaced. Redraw the
cover family rather than tint that atlas again. Do not change a single
collision, HP, windup, reward, loot, timing, enemy or navigation rule.

1. Extend the cover-wear test (RED): three distinct transparent textures with
   the same logical dimensions and feet, not global tint; floor-specific
   broken timber, smaller vertically than whole cover. Old split/retry test
   must remain active. Make rejected asset geometry a test failure.
2. Generate an original consistent three-cell sheet. Wet oak for flooded
   street, lime-salted pine for cellar, soot-scorched fir for underfloor.
   Discrete simple shapes and no emissive or hazard colors, a strong readable
   top + two sides. Crop by alpha and normalize above twice the screen size.
3. Switch only the material and fragments in the existing Y-sorted renderer.
   Keep actual strike damage and authoritative wear thresholds. Cracks must
   appear on the boards, spread at low HP and never float outside the silhouette.
4. Check 960×704 and compact actual windows, real axe split/break and revisit/
   retry, all three materials in the route. Windows exported capture, existing
   attack, protection, movement, dungeon paths, all analytics and 20 baseline
   finishes must still match.

Provenance: an original 2172×724 RGBA sheet (SHA-256
2f68b2dfdf5afdae5ad3ba241561f6483594806e9a46a6442700a24b748551d4), split by thirds,
trimmed to alpha at 24, checked for edge clipping, Lanczos resampled, padded
and stored as three 168×182 WebPs (35,202 bytes together). Debris is deterministic
low-profile timber in the same palette. The substrate stays unlit; threat
and player readability still belong to their existing foreground layers.

RED rejected the old cover, GREEN verified all materials using live routes
1A return and AB burn in two Linux window sizes. Ordinary axe hits cracked
then destroyed a single crate; the other and the retry started intact.
The visual-only test now disables room ambiance, eliminating its previous
shutdown warning. All 81 Rust tests, 49 Godot logs and 20 outcomes passed;
the 60 state, epilogue and floor-stat lines matched 8231578 exactly.
