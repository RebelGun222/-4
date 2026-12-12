# Независимая громкость боевых эффектов

**Goal:** Убавить колокол, попадания и удары по дереву, не отключая воду и не закрывая паузу.

**Design:** In pause, «Эффекты · 100% · M» cycles 100 → 70 → 40 → 0 → 100 by click or M. Keep the ambient switch separate. Resume, F1, confirmation, Book and clicks retain modal priority. 0% does not remove visual warning. Do not add a control for music that is not yet in the game.
**Architecture:** Preserve independent audio.cfg with backward compatible boolean ambient key and add effects level; not part of progression save. AudioStreamPlayer gains multiply the current Bell/hit mix by the selected linear level, including true zero. No Rust changes.
**Tech Stack:** Godot 4.4.1, pause canvas UI and native audio, ConfigFile. Overhaul D.1/D.3.

- [x] RED Extend ambience_option_test.gd through real click/key to verify both channels, unchanged ambience gain, mixed legacy prefs, invalid levels, reset and independence from progression.
- [x] GREEN Use shared save for both settings, retain old ambient key; change update/dispatch/draw and document click and M. Hide M handling in active run, Book and control sheet.
- [x] Verify both window sizes, lack of clipping, failed saves and restart; exercise actual Bell cues and contact, previous options/quit and all playthroughs before committing only to the dev branch.
- [ ] Verify exact remote source, CI on both platforms, and the playtest package.

## Evidence

38 Rust tests, 23 focused Godot scenarios, quit/close and eight complete runs passed. In the actual exported 960×704 Linux game with a clean profile, click set 70%, toggling ambience preserved effects, F1 blocked M, and after relaunch 70% persisted while M stepped to 40%. Dummy audio on that system was not a listening test. Dedicated mixer tests confirm both playback gains, independent ambience/Bell playback, legacy and bad values, and failed-save isolation, with 800×586 layout checked.
