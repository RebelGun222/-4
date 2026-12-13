# Quiet, material-specific footsteps

> **For agentic workers:** Start with failing behavioral tests; use actual game movement and a digital playback check before delivering.

**Goal:** Walking on wet wood, forge stone, salt and ash should sound different. Use quietly mixed original synthesized steps, not a new track or a gameplay cue.

- [ ] Prove footsteps require walked distance, choose material from the authoritative room and point, and do not fire on stillness, dash, reload, pauses or room transitions.
- [ ] Add one pooled player with four very short original samples and two deterministic variations. Under dialogue and pause discard the current footstep; no delayed sound and no duplicate audio in catch-up. Keep the balance, movement, settings format and foreground danger cues unchanged.
- [ ] Verify actual walking, menu isolation and the effects/master gains; fixtures also verify each sound's type, duration, headroom and decaying tail. Listen to/review the actual game output on a digital Linux sink and run all regressions. Windows Dummy can attest wiring and movement/state, not audible Windows playback.
