# Deeper thresholds: salt stone and burnt frames

The first floor now distinguishes gates in-world; the deeper floors still
present rotated stock strips. Salt cells need pale stone arches, the undercroft
charred support beams. Use the existing room gate authority and preserve
physics, map, keys and battle timing; never draw a fake door where Rust has no
edge. Always reserve the real aperture, with the interior canted away from the
walkable surface. The first floor and moving bridge remain unchanged.

1. RED expand the four-state, four-direction chart test to both lower floors:
   no rendering on missing links; known aperture and orientation; no appearance
   of opening on key-ready until movement spends the key; new floors don't use
   upper-deck visuals.
2. One shared surface projection model and two scene-specific material schemes
   using existing original floor textures, no new game rules. North has a
   taller arch above the route mouth; other directions stay short and keep the
   hero legible. Battle bars cool in salt / dark iron in the undercroft.
3. Automated runs must walk through both kinds of opened threshold, check
   the locked cache with the old real spending test and leave the player no
   repeat charge. Use recorded engine shots in normal and compact windows; then
   run all prior tests and compare 20 outcomes before exporting.

Matched matrix rejected the old stock-only render. Ordinary Linux runs 1A
(return plus optional brew trial) and AB (burn) entered both deeper materials
and won at 960×704 and 797×585. The true key path showed the lock until crossing
and spent one key; opened paths had no bars. Existing floor textures are reused
under the stone/charred frames; the view adds no texture/blob and no effect
inside any combat lane. Windows takes real exported frames of both gates.
