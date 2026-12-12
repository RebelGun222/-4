# First forge: room composition

**Goal:** Глаз находит горячие угли, верстак и кузнеца, а не пустую деку с черепом.

**Architecture:** Continue the accepted «Улица под водой» plan (A.3, B.3, D.2). Light starts at the coals of the existing bench and spreads along the deck toward the smith. Keep the center, door sills, and lower left offer clean. Keep all geometry and interaction in Rust unchanged.
**Tech stack:** Godot 4.4.1 draw layers, existing bench/deck WebP.

- [x] Extend the real 1A forge walk to assert the warm floor accent is computed from the coals, is absent on the opening/deeper floors. First forge must have no generic pot or candles. Run before production changes and verify failure.
- [x] In flooded_street.gd anchor low-contrast floor reflections to the bench with the same coal origin used by its embers. Render below standing actors. Keep standard deck art identical elsewhere.
- [x] In main.gd identify the first-floor merchant room, route deck and props through that profile; neither add nor move a Rust collision, merchant or door.
- [x] Compare same seed/size before and after in an X11 window. Verify F and E, Darya's brew plus three fates, first three rooms, both old ranged paths, full local suite.
- [ ] Compare exact commit and verify Windows CI on the dev branch only.

## Local render evidence

Same 1A input and 960×704 X11 viewport: pixels under the coals warm up, the unrelated right-hand light disappears, and the center, NPCs and south sill match pixel-for-pixel in their sampled rectangles. The shorter viewport shows both NPC labels and the E price card without clipping. These are scripted game-window captures, not a manual Windows check.
