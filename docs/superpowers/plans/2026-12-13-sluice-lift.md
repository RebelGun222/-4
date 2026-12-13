# Sluice Lift Implementation Plan

**Goal:** After the first boss falls, the sluice visibly opens behind the north rail; the existing stairs lead to the Salt Cellars immediately.

**Architecture:** Godot renders a pair of cropped moving timber leaves, receding foam and a dark wet channel, using the authoritative cleared/exit state. Pause is validated separately in the floor-art fixture. The animation uses the existing pausable render clock and is not part of the save or Rust simulation.

**Tech Stack:** Godot 4.4.1, GDScript, existing sluice texture, Rust GDExtension, PowerShell Windows route harness.

**Spec:** Drowned Street overhaul; original sluice backdrop in `2026-12-12-sluice-vista.md`.

## Constraints
- First-floor boss room only; all changing geometry stays above y=108. No new traversable doorway, prompts, audio, collision or controls.
- An already-open state never plays from zero on entry. Switching rooms, defeat and restart clear the animation token.
- Do not wait for the lift before letting the player use the stairs.

## Checks
- [ ] Extend the floor-art fixture first: alive/cleared-without-exit stays shut, real identity change enters open, same-room clear animates monotonically, paused physics does not advance clock, returning does not replay, other room/floor remains empty.
- [ ] Render two snapshots on the ordinary first-floor boss route: closed and fully open; assert the existing exit remains unchanged through the lift. Do not alter ordinary actions or ticks.
- [ ] Implement narrow central panel/lower channel with a real texture region and a 0.52-second motion; use daylight sparingly.
- [ ] Compare gameplay frames at two window sizes, rerun all Rust and Godot regressions, then verify native Windows gameplay and pixels before giving a build link.
