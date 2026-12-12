# Master Volume Implementation Plan

> **For agentic workers:** Execute the following steps in order, with failing tests first.

The flooded world's soundscape and warnings are already mixed independently. Let the player turn the whole mix down without rebalancing it or losing those settings. Keep ambience as its own mute and effects at their existing levels. There is no separate music layer to expose.

- [ ] Extend the audio-option test with legacy files, pause mouse and V, combat/controls guards, master mute while effects retain their own gains, reload, malformed config, and write failure. Observe a failure on the old scene.
- [ ] Add the Master setting to the existing sound config. Nonzero 100/70/40 levels use linear gain on the Master bus; 0 mutes the bus. Leave the existing stream gains and pause behavior alone. Audio load applies defaults even without a file.
- [ ] Place the button above the existing two audio controls, preserve existing control and fullscreen targets, and document V; Escape and modal controls keep priority.
- [ ] Run audio tests and all previous gameplay regressions; capture the pause layout in small/normal windows. Windows export smoke clicks the new control, verifies a label change and a separate config write, then changes it with V before continuing the existing input route.
