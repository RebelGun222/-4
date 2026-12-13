# Drowned street: working deck gates

**Goal.** Room changes should look like crossing between two flooded buildings,
not stepping through an opaque seam in the rails. In the seed 1A window audit
the short route read at the hinged bridge, but the two ordinary returns and
the salted bypass still looked like the old rotated wall textures.

1. Add a failing gate-presentation matrix to the existing map test. At the four
   real Rust lips, require the same hardware profile, across open, barred, keyed
   and locked; require missing links and floors two and three to receive none.
2. Draw a recessed timber landing with a clear end of the rails and a visible
   iron grille. Keep the narrow passable mouth aligned to Rust (±50 north/south,
   ±48 east/west). Warn in battle with a dropped grille; a lock remains visibly
   closed when a key is available. Opening removes the grille, not the frame.
3. Reuse the special hinged bridge unchanged; leave the old deeper floors and
   map rules intact. Draw ordinary openings underneath world sprites where
   possible. No collision, clicks, loot, timing, map, balance or save changes.
4. Check matched 1A returns and bypass in real 960×704 and compact X11 windows,
   missing exits and all directional states. Then run full baseline, Windows
   export/GUI CI; verify the branch and ZIP matches.

Local outcome: the map fixture rejected the old gate view, then passed the
4×4 matrix. Two normal-input simulation routes reached the finale in X11
windows (same seed 1A: return at 960×704 and burn at 797×585). At the
start threshold the warm landing was exposed only after the first room was
cleared. The native Windows test uses the same aperture before/after battle
and checks the pixels in the exported game. Locally 81 Rust tests, 49 Godot
logs and 20 runs passed; all 60 outcome, epilogue and floor-stat lines were
identical to cf78126.
