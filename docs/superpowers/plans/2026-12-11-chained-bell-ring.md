# Chained Bell: the ring and the quiet center

1. On floor II only, the Bell alternates an ordinary locked swing with a marked toll. If a ranged player keeps away from its swing, the toll becomes available again after a short chase. Floor I and the furnace are unchanged.
2. The toll locks its center and facing at the start of a 0.86-second warning. The marked band from 58 to 156 world units deals 10 damage once, then flashes for 0.32 seconds. The center and the area beyond the outside boundary are safe. The Bell braces while ringing; ordinary hits do not move the boundaries, and killing the Bell cancels the pending ring.
3. Rust tests use actual step and damage flow, at band/inside/outside, with pause, follow-up ordinary swipe, and killing before impact. Godot draws the exact same geometry clipped to the floor, includes a status line, and uses the existing charged/release atlas frames. Never derive gameplay from the circle renderer.
4. The full-run driver visually captures a genuine warning and hit phase, and learns to move inside or out using ordinary movement. Require both guard swipes, the bell warning/impact, the furnace fissure, and normal victory in all four cases. Compare HP/shards, but do not infer human balance from an automated test.
5. Run all regressions and native Windows CI; provide its artifact and a normal-window Linux frame. No data migration or release.
