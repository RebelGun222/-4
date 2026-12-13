# First Forge Dialogue Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans.

**Goal:** Make the first forge acknowledge the consequences of the name choice
through a human-sized moment, without forcing dialogue before the next room.

**Spec:** 2026-12-11-drowned-street-overhaul.md D.2 and existing two-knocks
motif. The smith responds to all three fates; Darya still gives one brew on F,
then relates a memory of the flooded approach on the second F. Neither pauses
the game. The separate lower dialogue strip appears only on interaction,
within the same speaker reach; no replay on return without F.

**Architecture:** Rust remains authoritative for speaker, message, inventory,
and smith prices. Godot presents the successful F reply in the existing
footer and clears it as the actor or game state changes. No save format,
economy, map or room layout change.

**Tech Stack:** Rust, Godot 4.4.1

- [x] RED: keep the existing forge reach/reward checks; assert distinct
  fate replies, the two separate Darya beats and reach-based dismissal.
- [x] GREEN: write concise original lines and place them below the room,
  not over the player or trade panel. Check both real window sizes.
- [ ] Re-run all source tests and complete routes, then verify the exact
  commit and exported Windows run before sending the playable archive.

Local results: Rust rejected the old response and Godot rejected the old
generic footer. After the change, the forge walk gave one brew and showed
both beats, dismissed on use and on stepping out of range, and did not
replay on return. The full-routes check verified the smith's three responses,
no cost on F, and the normal cost/tier checks on E/G. 77 Rust, 48 Godot logs,
20 wins and matching epilogues; every final route record matched the last
verified build, including duration, HP and bank. The two dialogue captures
are from the game at 960×704 and 797×585.
