# Native Windows smoke test plan

1. Require the game to reach and step the opening combat, rather than taking an exit code from Godot's frame limit as proof that the game ran. Confirm the current Linux exported smoke lacks this marker.
2. Emit a versioned marker from the real success branch. Keep gameplay unchanged.
3. Enable the existing build workflow on the dedicated development branch. Smoke both the Godot source entry point and the actual export with a dedicated log, a bounded frame limit, and the positive marker. Run the existing full-run acceptance script on both platforms. Leave release conditions and main unchanged.
4. Verify the marker on native Linux and check the Windows runner on the matching commit. The runner tests the artifact it built, not the previously delivered archive or desktop keyboard/mouse.
