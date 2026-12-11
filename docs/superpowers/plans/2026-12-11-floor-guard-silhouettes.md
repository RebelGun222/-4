# Visual pass for the first two floor bosses

1. The floodgate at the flooded street gets a wood-and-rope gatekeeper. The salt vault gets a bronze bell in a chain frame. Their silhouette and wind-up should read at about 110 pixels; avoid borrowing the walking furnace's color or outline.
2. Use one eight-frame sequence per guard: idle, two strides, stagger, draw back, charged hold, swing follow-through, collapse. Align the contact point; test all cells and the three phases. Keep current kind 2, damage, locked arc, timing and room placement. The new looks are not two new attack patterns.
3. Put each boss name and health bar in the existing right footer. Test after the room is entered normally and before the live melee attack; do not inject boss or transition state into the full-run acceptance test.
4. Re-run the entire workflow on Linux and Windows. Capture both bosses in a regular rendered run; deliver the matching artifact after the Windows executable reaches the first room in CI.
