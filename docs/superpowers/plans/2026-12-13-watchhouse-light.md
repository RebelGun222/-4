# Watchhouse: a real pool of light in the opening scene

The first view should lead from the cold deck to the paper and candles. Keep
the readable UnderMine-like camera, and make the flooded street's light contrast
do the compositional work. No generated overlay art, map changes or extra HUD.
Use the existing drowned tower, deck, candles, boat, characters and doors.

1. Capture the exact current title/hearth/first fight. Write a failing test
   for anchored, bounded light which persists after the protective ring drops.
2. Warm the deck with a softly falling pool, brighter close to the wick and
   shaped by floor perspective; gentle perimeter shading, one subtle flicker.
   Reuse the source candle position for floor, wick and paper. The dotted
   protection ring is an independent core state: immediate disappearance on
   first move/attack, with no light-triggered safety when re-entering the pool.
   Draw the light beneath props and all warning cues.
3. Compare true game frames before/after in normal and small windows.
   Confirm pause freezes flicker and light never leaks to other rooms.
4. Run the full regression, and windowed Windows check the opening and routes.
