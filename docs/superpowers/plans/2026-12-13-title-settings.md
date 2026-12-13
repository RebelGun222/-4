# Title settings implementation plan

Goal: change master volume, ambience, effects and display mode before starting a run.

1. Add a title-only settings shell. A release on the Settings button or F10 opens it, Esc or Back closes it. Use regular pause button styling and the same audio/display labels and preference methods; never create a run to apply preferences.
2. Define a fixed order: volume, ambience, effects, display, Back. Up/Down/Tab (Shift reverses), Enter, V/M and F11; pointer press/release must match. Never route a modal event to Start, map code, quit, or gameplay. F10 while entering a map code must not open the settings. Use the same click cancellation and display focus rules (including focus loss during a press) at wide and compact sizes.
3. Assert a clean first launch in the headless test, no world state mutation, the same file contents across restart, and no map form conflict. Run against the original first and observe a missing-settings failure.
4. Exercise every new item in an actual X11 window, then physical Windows smoke on the exported archive, with isolated preferences. Keep all old menu, pause, chart and route scenarios. Compare all 20 scripted runs to the existing outcome/measurements. Main and publications remain untouched.
