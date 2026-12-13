# Salt Belfry Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans.

**Goal:** Give the middle boss a recognizable arena tied to the flooded
village. A real bell strike should shake loose salt in the old belfry.

**Spec:** Drowned-street redesign B.2–3 and C.3. Painted mining masonry and
chain hoist occupy the backdrop north of the rail. Do not paint another bell,
fake openings, or new traversable terrain. Only a live impact releases quiet
salt flakes outside the arena, including the second strike. The room stays
visible after victory; ordinary Salt rooms keep their water and masonry.
Ring/safe radii, damage, HP, room generation, inputs, and balance unchanged.

**Architecture:** scoped texture and deterministic dust renderer in
LowerFloors; bind to the existing second-floor boss room and its ring's
active phase in the main canvas. Existing Rust snapshot is authoritative.
No new game status or saved fields.

**Tech Stack:** Godot 4.4.1 CanvasItem, WebP, Rust snapshot.

- [x] RED floor-art case: no role leakage, scope to boss after clear,
  and check paint bounds and dust response without game-state writes.
- [x] GREEN original painting and deterministic effect, no pixels crossing
  the north rail. Add live ring/echo checks to the exported-run fixture.
- [ ] Run all previous regression cases including ring choices and both
  desktop platforms. Verify exact branch and Windows export separately.

Asset provenance: original generated project art with undercroft_foundation
as a visual-style reference only. Painted salt-crusted piers, hoist and
empty chasm; no foreground actors. Source PNG SHA-256
92ea97a2bb78914ef3e1670f66d8c6a5229dd6fc7503579620d5510d9e436431.
Cropped rows 158–520 of 2172×724, resized 1152×192, encoded as 27,208-byte
WebP. Salt fall is real-time canvas drawing, not baked damage feedback.

Local verification: original missing-canvas test failed before changes.
Two live full routes, 960×704 and 797×585, saw both strikes without altering
danger regions. 77 Rust, 48 Godot logs, 20 wins/epilogues; outcome records
matched previous exactly. Exact remote Windows checks are a separate gate.
