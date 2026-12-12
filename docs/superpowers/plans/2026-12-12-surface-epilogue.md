# Surface Epilogue Implementation Plan

> **For agentic workers:** Complete the red, green, layout, and ordinary-run checks in order.

Climbing to the surface currently returns to the title panorama under an epilogue panel. The final view should finish that visual journey. Use an original art plate with the flooded village seen from the surface, a closed cabin and a little warmth. The player's three name choices stay intact.

- [ ] Specify a 960×704 cover rect, a text column ending before the cabin, and a clickable return action inside it. Make the epilogue layout test fail on the existing shared title background.
- [ ] Import the original surface plate as compressed WebP, with no titles baked in. Paint it only on a completed run; the title and defeat stay unchanged. Use the original existing figure assets to show Darya on the threshold if returned, or the ferryman with the letter on the steps if untouched; leave the landing empty if burned.
- [ ] Narrow the narrative panel and retain all three exact outcomes, Russian text, totals, and keyboard/mouse return without changing Rust or save rules.
- [ ] Check every ending's label, text width, verdict and real frame; test full ordinary-input routes to all three ends in Linux. Compare 19 prior run results; verify the Windows export and native-window runs before a Windows download is delivered.

Artwork: OpenAI image generation, using the project's existing flooded title art for stylistic continuity. Reference only; newly drawn above-water location, no third-party sprites. Original generated PNG SHA-256: 8f29b5a0e84dc3b8f3ca52505c0ca53ce191710dff84261063471547baad381c.
