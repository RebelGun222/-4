# Forgekeeper actor
The world forge now uses a grounded character with a soot-stained leather
apron and a pair of tongs. The square marker remains on the map/doors; it
is not drawn as the character. Both the world sprite and the E interaction
use Rust's smith position. The old 82-pixel radius, cost, once-per-floor
purchase, effect and collision rules are unchanged. Darya is still
separate and appears only on her existing route.

The original transparent concept uses Darya as a material/style reference
and the approved forge screenshot as a lighting reference. Packed with
`python3 tools/pack_darya.py source.png godot/assets/forgekeeper.webp`;
rendered at 71 pixels to keep sight-lines in tight windows. Upper and lower
forges keep their own staging props.
