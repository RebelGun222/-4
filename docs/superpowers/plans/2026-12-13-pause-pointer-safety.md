# Pause clicks: protect active runs

**Problem:** Pause activates on mouse down, so dragging off still acts and an OS double-click immediately confirms quitting. Closing overlays on a held mouse also risks forwarding the gesture into play.

1. Extend `controls_help_test.gd` with a double-click, a release outside, a release on another control, keyboard movement while held and a click whose down/up span a pause-to-controls transition. Keep the existing distinct Enter confirmations and two-click shutdown regression. Observe the first false confirmation on the unchanged build.
2. Track one pointer press against the visible pause, controls or floor map action, invoke it only on a same-action release, and consume every overlay mouse event. Reset on key activation, overlay changes, focus loss and leaving the run. Treat the second OS double-click press on Quit as the same gesture; also ignore mouse confirmations within 320 ms even if the platform omitted the double-click flag. Keyboard confirms independently. Keep all captions, button coordinates, shortcuts, and gameplay inputs.
3. Send a rapid genuine double-click to Quit in the Windows export and verify the process stays up, still prompts, and keyboard cancel/confirm works. Run full regression; additionally check small-window pointer geometry and real release using the X11 window.
