# Keyboard Pause Navigation

> **For agentic workers:** Run the red test before changing handlers, then verify modal transitions, native input and all prior gameplay.

Every existing pause action must work without a mouse. Use Up/Down or Tab/Shift+Tab and Enter, with a visible focus outline. Keep mouse hit boxes and established shortcuts. A fresh pause focuses Continue; changing away from Quit cancels confirmation, and holding Enter never confirms it. Controls and map sheets consume their own keys and cannot fall through into the battle.

- [ ] Make the controls test fail when Tab and Enter cannot adjust master volume or toggle ambience. Add reverse wrapping, all actions, disabled gameplay, and safe confirmation checks.
- [ ] Share one ordered list of button hit boxes and one action dispatcher between mouse and keyboard. Provide visual focus and a short keyboard legend. Keep Esc, F1/F11, V/M and the book shortcuts unchanged.
- [ ] Confirm real key switch at both window sizes and turn the change through the existing all-route suite. Verify Enter opens/backtracks, does not fire, and a second distinct Enter can confirm quit.
- [ ] Verify the Windows EXE with the legacy Win32 mouse checks and the newly added physical Up/Down/Enter sequence; retain the three full scripted window routes and all earlier regression gates.
