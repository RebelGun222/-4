# Floor ambience
| Floor | Sound |
| --- | --- |
| Улица под водой | Filtered water and soft taps through flooded timber |
| Соляной ход | Thin air and brief dry, higher-frequency knocks |
| Подклеть | Lower resonances and an ember-like hiss |

These are original ten-second mono loops, regenerated with
`python3 tools/make_floor_ambience.py`. The checked-in PCM and its import
settings are part of the build; no internet access or asset service is
needed. Room switches do not reset the sound. Going down a floor blends the
beds for 0.36 seconds; leaving the run stops both. Pause/focus loss suspend
rather than seek, and restoring focus alone does not resume the run.
The sound is intentionally quiet so it does not replace or mask the Bell's
warning. The Bell still has a separate channel and damage is still Rust's
responsibility. This slice adds no control or change to saved settings.

The focused Godot test opts into audio on headless runners to verify
routing, looping PCM, and crossfades. Headless rendering/gameplay tests
otherwise omit floor sound; ordinary windowed runs use it by default.
