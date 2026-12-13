# Visible Pier Bridge Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Make the short route feel like crossing a real lowered gangway over the
flood, not like a regular doorway with a different label.

**Spec:** 2026-12-11-drowned-street-overhaul.md B.1–3, D.2. Keep the original
reciprocal door rules, combat locks, seeded rooms, keys and conditions.

**Architecture:** One mirrored side-rail assembly for rooms 0 and 3 on the
first floor only. Read the actual two reciprocal links, not a parallel story
flag. Draw the hinge in the side rail and its wood leaf below actors, outside the fighting
area. A lowered leaf is distinct from a combat-locked gate. Existing door
renderer, route tags and geometry remain authoritative.

**Tech Stack:** Godot 4.4.1 CanvasItem, existing Rust snapshot.

- [x] RED: the normal route walk expects a visual bridge state on the east
  bank and west bank, lowered for return only, plus absence on detour rooms.
  Test open vs combat-locked with the same underlying bridge and real door.
- [x] GREEN: draw matching assemblies on both banks and keep decorations
  outside the playable floor; no animation that could misrepresent a traversable door.
- [ ] Verify route walks past both states and capture both banks in the actual
  game window, at 960×704 and a smaller size. Compare routes and run the full
  regression suite, then verify exact commit and Windows artifacts.

Local evidence: route test failed on the old renderer and passed after the
change. The fixed routes entered both sides of the gangway, saw the combat
bar on arrival, and returned through it after combat. On the two long routes,
the raised deck stayed raised. Captured 960×704 and 797×585 X11 windows.
Fresh same-source native library: 77 Rust tests, 48 Godot scenario logs,
20 wins and matching epilogues. Windows evidence belongs to the exact export.
