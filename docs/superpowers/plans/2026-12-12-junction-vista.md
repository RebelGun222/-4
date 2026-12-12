# Переправа: узнаваемый берег за перилами

**Goal:** После соляного обхода или короткого настила игрок попадает к одному и тому же узнаваемому месту, а не к копии стены из стартовой комнаты.

**Design:** The first-floor junction (room 3) looks over an old sunken sluice: axle, wet beams, a sparse icy glint, low intensity behind the HUD. Source art follows «Улица под водой». It occupies only the north view beyond the wall; the walkable deck, doors and enemies stay what the engine says they are.
**Architecture:** Use a dedicated Godot backdrop slot scoped to the real junction, selected after entry through either route; retain the ordinary background elsewhere. No Rust changes, new physics or save data. Package original generated art as small opaque WebP (max 280 KiB).
**Reference:** docs/superpowers/plans/2026-12-11-drowned-street-overhaul.md, B.1–3, art composition.
**Stack:** Godot 4.4.1, canvas, WebP, existing deterministic route tests.

- [x] RED extend the route test: ordinary rooms must retain the old backdrop and each route to room 3 must select the new image, then return to the ordinary backdrop when leaving.
- [x] Generate and inspect a specifically composed environment plate. Crop/project a wide north-only strip, keep contrast low and a safe gap around the thresholds. Record source brief.
- [x] GREEN render both routes at 960×704 and 800×586, show the same north view, with unaffected playable area, HP and doors; export smoke.
- [x] Regression: all existing 37 Rust, scene and eight playthroughs.
- [ ] Verify exact source and CI on the dev branch before delivery.

## Art and evidence

Original environment artwork generated for the game using the approved reference «Улица под водой»: dark wet beams, old wheel, a single cold spill, clean silhouette in a thin central band, no characters or UI. Opaque 1536×1024 WebP at quality 86 (50,790 bytes); texture coordinates project the relevant y=390..653 strip above the rail, with low-contrast animated flecks. Same-seed X11 960×704 old/new comparison for all 3 fates moves pixels only above screen y=132; the deck, actors, doors, and footer are pixel-identical. Small window 800×586 also tested. Linux packaged smoke used clean isolated settings.
