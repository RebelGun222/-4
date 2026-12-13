# Brazier: choose the prize before lighting it

Make the existing optional fight in the Undercroft stash a decision even with the same two opponents. F keeps the eight-shard prize. G commits to four shards and one brew (heals up to 20 HP and boosts damage for four seconds when used). If full, G does not start; if the bottle fills during the fight, convert the brew so the survivor gets the full eight shards instead. Keep cost, topology, enemies, timing, one-time payout, surrender/death behavior and unrelated G forge tuning. Both choices lock exits until victory, and choices can't be changed while fighting.

1. Before implementation extend the Rust trial fixture for explicit G, payout only on victory, repeated inputs, retry and full-bottle cases. Verify the current game has no G start.
2. Add selected-prize state scoped to the optional fight; reflect both choices and risk in the existing footer, plus a concise won message. No modal, no additional sound or healing before payment.
3. Test both choices by normal in-game inputs through a real room and on to a finale. Compare old F route and new G route at fixed seed; ordinary playtests unchanged. Verify working G in older forge route, pause blocks both buttons, single reward survives revisit. Add a separate native Windows path for G and preserve the three current ordinary routes.
4. Exact branch, evidence and private Windows build only. Never publish or touch main.

### Local proof
- Red: G did not start the old brazier. A second targeted red showed the treasure hint hid a paid prize, even though the stock changed. Green shows a 2.2-second receipt above competing pickup hints, then restores them.
- G choice unit-tests: explicit nearby start, provisional prize locked against both keys, no payment up front, paid once on victory, persists spent after exit/re-entry; full-bottle guard and no lost prize if the bottle fills during combat. Rust baseline F, failure/retry and forge tests remain. No HP, opponent, room or passive-drop changes.
- Seed 1A actual scripted play: F route HP 94, bank 166, 177.9 simulated seconds, identical to the prior runtime. G route HP 94, bank 162, 177.9 seconds; reserve gained one brew instead of 4 further shards. This is deterministic QA, not a human balance verdict. F and G reached the finale in 960×704 Linux windows, G also at actual 799×585. CI adds a fourth native Windows case dedicated to G but preserves the three normal name endings.
