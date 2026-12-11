# Drowned-street enemies

**Goal:** Make both ordinary first-floor enemy roles recognizable at play scale, with motion read from the same Rust attack state as the warning marks.

1. Keep enemy count, tracking, hit boxes and all damage/timings unchanged. Replace the common melee scarecrow with a willow likeness, a low hook and one amber eye; replace the first-floor caster with a salt-stained pot carrier in a pale veil. Do not change enemies on other floors in this slice.
2. Use a single transparent atlas with eight cells per role. Normalize the playing field anchor and horizontal facing. Inspect silhouettes and enforce padding before admitting each cell.
3. Use the melee state and the fixed caster ray to choose the two wind-up poses; darken or tint via the existing hit and slow feedback, and use the new collapse frame until the corpse fades. Do not change the geometry of the sector or ray.
4. Check atlas bounds, ID by floor, idle/walk/telegraph/hurt and effective facing. Capture the actors at normal game size from real timed actions. Repeat all four victory scenarios and the existing regressions. Offer the Windows CI artifact after its native smoke passes.
