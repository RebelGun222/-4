# Candidate next cohesive first-floor slice: the supplies left above flood line
Evidence: 1A return, 960x704: room 0 has functional pond light; room 3 has the
distinct brief gate junction, then room 4 still centers an imported bright
floating chest just above weapon + two flat reward rugs. At 799x585 on burn,
the same room is the fifth visited; exact test ends unchanged. This is a
bigger visual disconnect than a second animation tweak.
- Keep first cache status at the same positions: two choice hit circles radius
  42 from (410,350)/(550,350), weapon at (480,270). Nothing relocated, added,
  or blocked. Existing cache choose-one economy, keyboard F/E, weapon stat
  card, spent and backtracking persistence must stay unchanged.
- Replace the generic chest with a wall-side original open supply rack (left of
  the north axis to leave the door visible), and the two rug graphics with low
  wooden trays at the same anchors. A salt-stained bowl/cloth and corked bottle
  with subtle tonal identity can belong to fictional ferryman's trade. Retain
  recognizable item glyphs and accessible text. No gold loot beacon.
- Tell story physically: high dry wicker / folded cloth above the wet
  boards; under an overturned roof shutter; in-world item persists only while
  unclaimed. Don't add a new panel, key or treat reach as pick-up-on-touch.
  Empty trays remain visually empty, and relevant metal frame shows clear F
  proximity without covering weapon interaction E.
- RED assert asset selection and anchor bounds on floor 1, weapon and key
  snapshots/floor 2 and third-floor brazier untouched. GREEN normal movement
  checks both choices across two seeds, F spam/used/revisit/replay, full pack
  cap, E swap and leave, no fake new collision, original proportions from
  960x704 and 799x585. Use asset production skill and original transparency/
  atlas recipe; distinguish artwork generated for this game from official refs.
- Compare same seed before/after with matching camera and no overlays first.
  If the composition still looks like a progression-reward menu, finish
  scene integration before sending a build. Then all previous regressions.

## Production and checks

The uploaded assets are original 2D cutouts with alpha: iron-fastened wood
shelf with flax and cord; a pair of low trays; separate alder charm and
green-glass brew. Generated against the existing ash-coffer material reference,
not an external game asset. Production source SHA-256:
eee005cef6677d55f6dd45a106f84461151c84e7d39fe20c74b9dcfd557b1918
(shelf and trays) and
2cce2b7163e308696ca143de34461b9bcebb42f76dd33e20b7d2496c631e2aa0
(held items). Crop by alpha, keep full silhouettes, Lanczos reduce and store
in WebP; 53904 bytes combined, game texture is at least twice rendered
resolution. Use no new collision or background painting. Keep the shelf
behind the lip of the north gate and leave both old footprints untouched.

The extended cache test walks in with ordinary input, verifies HUD and pause,
tries both choices, presses F repeatedly, swaps the separate weapon with E,
walks out and back, then tries F again. Passed 1A return (960×704) and AB burn
(compact Linux window). The Windows variant uses the export and compares the
same bottle rectangle before and after the choice. Underfloor ash-coffer and
brazier flows remain on their previous implementation.
