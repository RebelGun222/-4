# Brazier foley implementation plan

**Goal:** The optional arena should sound like a piece of the Underfloor rather than a generic pop-up: a short iron latch with ember rush when the doors lock, and a different quieter double tick when the reward is credited. The on-screen tells remain authoritative.

1. In the normal full route, subscribe to the brazier cue before entering. Prove that looking at the offer, blocked F/G during pause, repeated input, leaves/returns and other floors play nothing extra. Both prizes must produce exactly one ignition and one payment cue, in that order. Verify the samples are distinct and pause/resume does not replay them.
2. Add a small one-channel GDScript player deriving the two cues only from authoritative same-room status transitions. Route it through the existing effects/master controls, suspend with pause and stop on scene exit/focus lifecycle. Make deterministic original foley in-engine; no changes to Rust, rewards, enemy placement or input.
3. Run the entire existing route matrix, a focused mixer gate and windowed gameplay. Verify the native Windows route log; distinguish a Dummy-driver state/stream check from a real audio recording. No changes to main, releases or game branding.
