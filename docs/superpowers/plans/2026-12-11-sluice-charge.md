# Sluice Guard charge implementation

> **For agentic workers:** execute on the isolated development branch and run the existing room, combat, route and UI regressions as well as the new tests.

**Goal:** Give the first-floor boss a readable attack based on moving sideways rather than the Bell's radial safe zone or the Furnace's fissures.

**Design:** The guard braces, lifts the sluice, rushes down a short locked corridor, and gets stuck briefly at the end. A close player can still bait the old swipe. The encounter stays on the existing floor and preserves the room graph, both names routes, rewards and progression. The corridor is visible without audio and is drawn below all characters.

- [x] Freeze the geometry when the warning begins: cap length at 225 px or the nearest wall and reserve 27 px on either side. If the wall is too close, don't start it.
- [x] Implement separate 0.75 s warning, 0.30 s rush and 0.55 s recovery states. Sweep the player's position against the newly traversed segment and apply at most one hit. Death and restored room state cancel the attack.
- [x] Draw an amber outline, cool water track, visible direction arrows and an exposed recovery pose. Show concise HUD cues. Keep the new ring audio test paced so the audio thread can release its streams as it does in an actual run.
- [x] Test with movement only: staying in the path, moving sideways, the wall limit and the extended recovery. Verify the ordinary close swipe. Complete both paths on 1A and AB with live warning, rush and recovery phases; repeat both 1A paths in a Linux window.
- [ ] Confirm native CI exports and smoke tests on Windows and Linux before sending the updated bundle. This is not a substitute for human difficulty and audio evaluation.
