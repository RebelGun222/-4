# Arena HUD readability plan

**Goal:** Keep the minimap fully visible and the furnace sprite unobstructed by its health bar. Keep battle rules and camera unchanged.

1. Reproduce on 1A return, third floor, first fracture: room dots north of the current room lie outside the viewport (the map anchors on the player); the world-layer boss bar crosses the top of the furnace sprite.
2. Add a Godot geometry regression for one room, a nine-room north–south route, a nine-room east–west route, and a neighboring but unvisited room. Preserve fog-of-war, connections and current-room highlighting. Assert that switching the current room does not recenter an unchanged set of rooms.
3. Fit only visible room centers inside a fixed right-hand HUD rectangle, with padding for its outline. Move the furnace label and health bar to the empty right half of the footer; preserve the fracture instructions on the left.
4. Repeat the four full-run scenarios and prior regressions. Inspect live final-room captures on both Linux window sizes. Export Windows x64 only after tests; verify the archive, and distinguish structural validation from Windows runtime.
