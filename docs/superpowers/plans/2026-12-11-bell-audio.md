# Chained bell combat audio

> **For agentic workers:** Execute in order using test-driven development.

**Goal:** Make the bell readable by ear as well as by sight.
**Architecture:** Use Godot-only sounds keyed to the real Rust snapshot edges. No changes to the hitbox, timing, save format or game balance.
**Tech stack:** Godot 4.4.1, native AudioStreamWAV, GDScript.
**Spec:** The chained bell ring design and the drowned-street overhaul.

- [x] Test the actual main scene for one warning and one strike, no repetitions, stale cues or false floor matches. Verify pause, focus loss and room changes.
- [x] Synthesize two short deterministic PCM cues: strained metal rising during the charge, then a deep bronze strike. Keep levels below clipping and fade both ends. Retain the visual warning unmodified.
- [x] Use a single stream player so the strike replaces the warning without overlap; stop on room/mode change or canceled windup, pause with the game. Assert the live bell emits both cues in the full-run test.
- [ ] Run Godot regression suite and windowed Linux pass; require native Windows CI and exact artifact matching before delivery. CI runs headless, not a human audio evaluation.
