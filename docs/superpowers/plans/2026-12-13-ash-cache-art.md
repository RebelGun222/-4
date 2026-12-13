# Ash cache: a grounded Underfloor prop pass

**Goal:** Replace the brightly lit stock treasure box and diagram-like brazier only where the Underfloor trial exists. The rough pine coffer and blackened cast iron should look like objects from the same flooded village as the hearth, without making the optional trial harder to read.

1. Add a normal-route visual contract before changes: the Underfloor chest actor uses its unique coffer, the brazier stays anchored to the real interaction point, and waiting/fighting/done have monotonically different heat levels. Older cache rooms retain their visuals. Verify assets are transparent and small.
2. Crop and downsample the generated transparent sheet to two game-ready WebP files. Render coffer and brazier in the existing Y-sorted world queue. Add subdued procedural coal light only while the trial is available or active; no light when done. Keep all HUD labels and damage colors unchanged. No Rust, input, topology, hitbox, economy, reward, or timing changes.
3. Compare the same route in the old and new Windows-size Linux window, validate at a smaller window, run all existing tests and verify an exported Windows window/ZIP before distribution.

## Art source and budget

Original generated transparent sheet (2172×724, SHA-256 58f0cd2e684a53f94d085068ff107cf29957dfcfda35066e1a74b3bd29d9d5d1), guided by our existing `ash_workshop.webp` material reference. Prompt called for a low rough pine bin with folded flax and a used blackened iron brazier on slate, no ambient flames or scenery. Two separate crops, based on alpha bounds and scaled with Lanczos, keep the full silhouette and transparent corners: ash_coffer.webp 236×139 (14,370 B), ash_brazier.webp 176×119 (9,302 B). Godot owns the interactive light, leaving pixels outside the room footprint and real hitboxes untouched.
