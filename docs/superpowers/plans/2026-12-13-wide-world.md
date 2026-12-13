# Next candidate: preserve room scale, remove empty widescreen sidebars

Evidence from exact 66b6e72 source in a native X11 1920×1080 surface: xwininfo shows 1920×1080 while screenshots show fitted game frame from about x224 to x1696; the outside ~23% is black. 960×704 reference should remain unchanged; a wide monitor can show more of the flooded world without moving or shrinking any arena/UI marker. User's approved visual brief wants wider, calmer scenery and more visible detail.

Alternatives:
1. Leave letterboxing: least risk but spends wide screen area showing nothing.
2. Stretch or zoom central 960×704: reject, either distorts actors/icons or hides real walls and attack cues.
3. Expand only the viewport's horizontal extra space on wide aspect; center the unscaled logical 960×704 game and fill extra bands with dark scenic continuation, with transitions across all floors. Recommended, for no change in geometry, balance, or UI positions relative to the room.

Test before code:
- At X11 1920×1080 snapshot central playfield top/bottom HUD, clickable Book buttons, pause controls and F11. Probe no-click behavior anywhere in side bands; especially ensure clicking decorative scenery never attacks/resolves an action. The existing background is black: derive pre-change failure from pixels in only the side bands, not a method-name check.
- At 960×704 and compact 797×585 capture same seed/start/Book/paused first room: compare frozen center pixel regions before and after and control behavior, not full moving ambience frames. A tall and ultrawide simulated resize must maintain containment and bounded art work.
- On Windows extend one native smoke path with a client-relative mapping computed from actual ClientRect and 960×704 logical fit. Use coordinates and focus verification, not cursor guess. Prefer add independent wide-layout test or mode (do not replace the verified historical 960×704 run).
- Preserve safe zone, arena collision/targeting, room/weapon/counter timing, chest labels, modal priority, and control settings. Preserve old 20 outcomes; four Win windowed runs; no main/Steam action.

Implementation after RED:
- Investigate content_scale_aspect expand plus center a dedicated noninteractive world gutter canvas. Compute layout from the actual canvas transformed viewport; tall windows keep old behavior. Keep offsets identical at reference size and stop extra decoration under meaningful HUD shapes.
- For top level use dark existing flooded-world imagery only where useful as seamless continuation; make salt and ash gutter materials subtly distinct. No new sign, fake door or walkway. Do not mirror a recognizable hero, platform or foreground object. Test at least four modes (hub/run/option/ending), map text entry and resize while modal is open.
- If X11/Win scaling cannot be made consistent without changing input plumbing unrelated to the art, stop this candidate and keep the validated 66b6e72 layout rather than shipping a regression.

## Verification coordinates and evidence
- Use Godot's keep-height scale aspect: on tall or nearly reference windows the old fitted frame remains; a wide viewport exposes only extra horizontal canvas. A Linux resize probe measured logical width 1251 for 1920×1080, leaving exactly 960 units for the centered game. On the original branch the native window was 1920×1080 while its rendered content measured 1472×1080.
- The new static side painter is below interactive priority; a press beginning there suppresses the attack until release. It shares dimming with the Book and pause. No sideband opens a door, claims an item or resolves a choice.
- `godot/tests/wide_world_test.gd` checks the rendered width, both side bands, centered mouse actions, Book dimming, then shrinks to the compact window and commits the intended Book choice. The two lower frames are visual fixtures, not full play-throughs; the original complete route suite still runs unchanged.
- The shipped Windows workflow repeats native rendering and input checks at 1000×620 (fits the interactive runner), then 799×585. Linux also checks the physical 1920×1080 surface with operating-system mouse events. At 960×704, frozen standard menu, hearth and Book PNGs must match the previous commit byte for byte.
