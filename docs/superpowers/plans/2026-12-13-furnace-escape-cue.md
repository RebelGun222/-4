# Furnace fissure: communicate the exit in the room

Previous diagnostic: across six seeds and three choices, Furnace fissures accounted
for 288 of 473 floor-III HP lost; they were all 24 damage events in the Furnace
room. This is evidence of what the scripted controller hits, not of human
difficulty. Keep the existing warning time, damage, salt routes and attack RNG.

1. RED: extend the existing Furnace fixtures to test walkable dry targets for
   both axes and both fork bands, edge positions, salt inactivity, and pause.
   Run the tests against the current renderer first.
2. Render a small pair of light chevrons on the floor from the hero toward the
   nearest traversable safe point. Source geometry is the current Rust snapshot.
   Do not show arrows when already safe, during impact, or elsewhere.
3. Confirm in live runs that the cue only opens in a threatened area and tracks
   the real boss snapshots. Capture at 960×704 and 799×585. Validate native
   Windows frame creation and the old paths.
4. Compare the same regressions against 74ee4b4, including exact gameplay
   outcomes and floor metrics. Do not infer player reaction speed from the
   script. Deliver only the tested playtest build.
