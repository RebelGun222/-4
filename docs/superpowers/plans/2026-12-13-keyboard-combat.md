# One-key directional combat without a mouse

**Goal:** On keyboards and trackpads, J attacks in the direction of the last movement (including diagonals), or right before the first movement. Tap or hold; the same existing cooldown, charge, direction lock and weapon handling apply. If J and the mouse overlap, the mouse keeps aim priority and cannot produce a second hit.

1. Write `keyboard_combat_test.gd` with a real SceneTree receiving keyboard down/up, test a fast tap, last movement, sustained attack then release, modal/room isolation and mouse priority. Prove the old game ignores a safe first-hearth J tap.
2. Handle J at the existing game-input boundary, queue a fast tap and remember a deliberate hold. Use the Rust snapshot's existing movement vector, or the current movement if walking; feed the same single attack step, don't change Rust. Clear attack input on pause, chart, Book, room/map transitions and focus changes. Don't reactivate a held key until a fresh press.
3. Update hub and first-room hints, F1 and the included Windows guide. Native Windows smoke must prove a physical J tap starts combat after a genuine Retry; earlier mouse attack must also still pass. Add Godot test to both CI jobs. Run local full regressions and exported Windows tests before delivering.
