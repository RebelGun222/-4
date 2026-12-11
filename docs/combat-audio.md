# Confirmed contact feedback
An enemy hit is reported by the Rust hit list. A wood contact is inferred
from a same-room crate losing health or breaking. Missing doesn't trigger
a contact sound. Multiple targets within a simulation step produce one
sound. Contacts less than 85 ms apart cannot stack; an engine frame plays
at most one pending cue even when catching up on simulation steps.
Room transitions, ending or leaving a run discard old contact sounds.
Pause and focus loss suspend playback.

Both cues are original synthesized sounds. They are separate from
environment volume and the Bell channel. The focused test exercises event
edges and hits the enemy and a crate using normal seeded movement/attacks.
No combat parameters or hit positions are changed.
