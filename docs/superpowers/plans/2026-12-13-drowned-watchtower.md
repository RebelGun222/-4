# Drowned Watchtower Implementation Plan

> **For agentic workers:** Execute in order with a red test before production code.

**Goal:** Give the first fight a landmark recognizable from a playable frame, not just new floor decoration.
**Architecture:** First room solely, existing texture selection and background pass. A cold watchtower rises behind the north rail; water and boat in the foreground remain. No collisions, danger tint, prompts, doors, route odds, balance or save changes.
**Tech stack:** Godot 4.4.1 CanvasItem; existing Rust rules unchanged.
**Spec:** Section A/B and visual contract in 2026-12-11-drowned-street-overhaul.md; approved “Улица под водой”.

- [x] Extend opening regression: unique texture at first hearth and in combat, no change in title, junction, route variants or lower floors. Observe the old build fail for missing texture selection.
- [x] Compose an original 960×160 production strip behind the solid perimeter, keep its edge above the deck cutoff and archive source hash. No red or bright hazards, no path-shaped scenery. Update backdrop selection and draw only above the north rail.
- [x] Run opening test, smoke, existing suites and paired normal/compact Linux frames. Compare unchanged play area and actor visibility; reject a prominent seam, graphic that looks like an exit or misleading safe lane.
- [ ] Verify exact candidate, advance dev/who-must-burn only. Confirm Windows CI and exported native window; deliver one playable archive with evidence.

## Asset provenance

- Original generated source (OpenAI ImageGen), matching the existing flood palette; no third-party assets.
- Source PNG SHA256: `f6a7b739529ddde06b9d020c35a6ac4567b9883fdf7da7af7b64f7c2d2c37d39`.
- Crop y291–716; remap x knots (0,342,1024,1536) to (0,410,689,960), scale into y36–160; feather edges, WebP Q86. Final framing places the landmark to the right of the real north exit, away from its label.

Prompt: "Create an ORIGINAL in-game background strip for the first combat arena of a moody Slavic dark-fantasy 2D game. The reference image supplies palette, hand-painted fine-pixel texture and the upside-down village logic; do not duplicate its house. Output landscape 3:2 as production texture atlas with horizontal band layout: all important imagery strictly in the central horizontal strip from 36% to 64% of total image height. At x 25–58% in that strip is the profile of an immense tilted and partly submerged timber watchtower on log piles, recognizable by one buckled sharp shingle roof, two ribs and one TINY warm amber window among blue-black wood. In the same strip, on the far right, a small silhouette of distant hanging upside-down gables; to the left quiet cold water and mist. Upper half of the strip has silhouetted broken beams, lower 28% of the strip is plain deep bluish teal water, no brighter than #0a3442, water color runs to the right and left edges. Architecture seen across water in a slightly top-down 3/4 ortho side view, no playable platform, no running bridge, no ladders at the waterline and no real walkable door. Subtle muted palette, uncluttered strong profile, deliberate pixel-contour at fine resolution, no cinematic blur, almost no white, no glows except the small recessed window. No lettering, characters, icons, gameplay, borders, guides or band lines. Outside the central strip, can just be extra navy atmosphere or blank water; the game crops it. Ensure tower is visually distinct from a normal house and fully legible WITHIN the central strip at 960 x 160. Its roof should remain legible when downsampled."
