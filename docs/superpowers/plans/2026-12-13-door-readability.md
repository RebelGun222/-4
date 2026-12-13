# Door Readability Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans.

**Goal:** Let the player read onward paths from the room itself, even when
leaving the early rooms without using Tab.

**Spec:** Drowned-street overhaul B.3 and D.1. A doorway shows a small floor
chevron only when the way is open. During a fight, bars have priority over
any lock indicator. A locked cache shows a subdued key, or a warm key when
one is in the pack. A short text hint explains use only next to that door.
Do not point toward missing paths or a raised gangway. Keep map fog,
the staircase, route names, and all collision/keys and combat rules.

**Architecture:** One read-only Godot gate state for map, wall frame and
floor markings, driven by the existing room snapshot and key count. Rust
remains authoritative. No light or click target inside attack lanes.

**Tech Stack:** Godot 4.4.1 CanvasItem and the existing Rust snapshot.

- [x] RED: verified map/world state for barred, keyless, key-ready and
  open in all four directions; contextual hints only after clearance and
  within reach. Ordinary first-floor route verifies changes and missing
  directions before/after battle.
- [x] GREEN: synchronized atlas frame, reserved key icon, and floor chevron;
  contextual lock prompt. Check normal and compact gameplay captures.
- [ ] Run preceding suite and exact remote source; verify exported Windows
  executable before making the build available.

Local: red test rejected the old unsynchronized presentation. Green checked
four directions × four states, near/far hints, and the ordinary three
opening routes. At the third-floor cache, the real path showed the key cue,
spent exactly one key on crossing, cleared the lock and won the run.
Captured 960×704 and 797×585 game windows. All 77 Rust tests, 48 Godot logs,
and 20 completed routes passed; final route records matched 747fd85 exactly.
