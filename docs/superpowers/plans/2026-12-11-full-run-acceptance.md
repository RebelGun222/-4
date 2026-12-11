# Full-run acceptance plan

**Goal:** Establish reproducible wins on the current base before another overhaul of combat, menus or balance.

**Scope:** Godot 4.4.1 + WatchCore, dedicated development branch, no production gameplay changes. Supports the B3/B4 gates in the drowned-street overhaul.

1. Add `godot/tests/full_run_test.gd`. Start a fresh seed with empty progression. Resolve the book via B and 1/2. Reject a run that does not actually take the selected first door.
2. Use only regular movement/aim/attack ticks and existing input handlers. Route through all three forges and bosses using open passages. Test returning to cleared rooms. Collect drops; verify smith purchase (price, weapon tier, no duplicate charge) and Dar’ya's one-time brew. Never set player, enemy, inventory, door or floor state from the test.
3. Hold the final floor in the live game at the first real fracture warning and at victory for optional captures. The run must witness all three actual boss deaths, cross N/E/S/W between the paired scenarios and end in the victory UI. A timeout or death must report seed, floor, room, HP and weapon.
4. Run both choices at seed 1A headless and in Linux windows, then add an independent seed. Keep bot versus human and Linux versus Windows evidence separate. Re-run the other existing Godot tests and Rust tests before pushing. No new Windows export if only tests and documentation changed.

## Result on gameplay revision 13a2ed5

```sh
godot --headless --path godot --script res://tests/full_run_test.gd
godot --resolution 960x704 --path godot --script res://tests/full_run_test.gd -- 1A /existing/capture-dir
godot --resolution 800x586 --path godot --script res://tests/full_run_test.gd -- AB /existing/capture-dir
```

| Seed | Name | Final HP | Banked shards | Result |
| --- | --- | ---: | ---: | --- |
| 1A | Burn | 97 | 168 | Victory |
| 1A | Return | 97 | 152 | Victory |
| AB | Burn | 82 | 165 | Victory |
| AB | Return | 96 | 150 | Victory |

All four cases won headless and repeated the exact results in Linux X11. Each killed three actual bosses, traversed four door directions, revisited six cleared rooms, visited three smiths, upgraded twice, and saw warning and impact in the final arena. Run and results UI checks include pause, resume by mouse, and return to the hub without losing the bank. Both return runs consumed a brew, and Dar’ya's talk interaction granted no duplicate.

This establishes reachability on four scenarios with a bot, not human balance, all seeds, exhaustive input coverage, or a native Windows run. Captures expose two visual faults for the next pass: the minimap clips at the top when the current room is south of previously visited rooms; the final boss bar can cover the furnace silhouette when it moves north.
