# Darya in the flooded forge
A new original still sprite replaces the geometry-only placeholder. The
generated concept used the approved flooded street for color and the
ferryman reference for proportions and material. Darya wears wet wool,
a rust scarf and a forge apron; the cup connects her silhouette with her
one-time brew. The 95×240 alpha WebP is rendered 66px high at the same Rust
foot position. Label and F prompt remain separate text. No animated poses
or changes to the brew, path, enemy behavior, or dialogue were added.

Asset normalization: `python3 tools/pack_darya.py source.png godot/assets/darya_forge.webp`.
The game's renderer receives Darya's position only on the returned-name
first-floor forge path. Automated coverage walks to that forge, checks
anchoring/alpha, talks twice and spends the one brew, and checks placement
on all three name outcomes in full runs.
