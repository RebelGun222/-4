# Salt Entry Crossfire Implementation Plan

> **For agentic workers:** Apply the test-first gates before changing battle geometry.

**Goal:** The first fight in the salt cellars plays differently from the northern line in ordinary rooms: two flanking shooters, a left/right approach using existing destructible cover.
**Architecture:** Rust selects one entry layout by floor and room, uses the same turn of the room RNG for each original spawn and crate, and shows a short entry cue. Existing Godot draws actual actors, crates, health and warning trajectories. No new interaction, objective, enemy power, stats, navigation, reward or art dependency.
**Contract:** User-approved drowned street redesign, plan 2026-12-11-drowned-street-overhaul.md. Do not modify boss arenas, procedural destinations, room count, return path or shared seed algorithm.

- [x] RED: Rust test checks 128 map seeds, both firing wings, existing four foes/two crates/stats, no spawn at an arrival, preserved RNG position. Replay and route guard.
- [x] Implement formation plus shifted crates and first-visit text. A normal route tests actors in expected bands on entry, leaves the central spawn open, uses real input and captures the new layout.
- [x] Verify first fight and all prior commands, 19 original regression routes. Compare stats across the same seeds: outcomes and ending identities must match; measure HP/duration/bank, don't claim real player difficulty.
- [ ] Confirm exact commit, native Windows scene+routes and build artifact; deliver only private dev build.

### Local evidence

- Red geometry assertion fired on seed 0. Green: 128 seeds have all four original enemies, two crates, unchanged HP, role and RNG; cover lies on its matching flank's line of attack when entering the shelter lane. The actual 960×704 Windows gate is separate from the Linux proof.
- Eight deterministic map seeds (1, 2, 3, 4, 11, 1A, A5, AB), three story paths per seed, paired runner with normal input: 24/24 wins and matching endings on both versions. Mean first salt fight took 5.61 → 7.33 simulated seconds. Mean HP lost in that fight 0.75 → 0.00; final HP 91.04 → 90.38; final bank 146.58 → 148.12; total duration 158.13 → 160.27 simulated seconds. These are bot data, not human difficulty. The change in bank is an encounter outcome, not an altered reward table.
- Both 960×704 and 799×586 Linux windows took the return path to the finale with the new layout; old 960×704 captured on the same seed/route for comparison.
