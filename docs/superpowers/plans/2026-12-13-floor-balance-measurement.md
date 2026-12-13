# Floor-by-floor playtest measurement

Goal: find where each route burns time and health before touching difficulty.
Measure only local simulation; do not add an online service, change saves,
budgets, RNG, encounters, controls, or screen layout.

1. Write failing core assertions: pause in the Book; reject hits from cover and
   invulnerability; record real loss, including overkill limited to remaining
   HP; record effective healing separately; attribute the stair tick to the old
   floor; freeze on results and clear on same-map replay.
2. Add three per-run floor counters at authoritative boundaries. Time is active
   simulation time, not wall-clock, and includes exploration/hub-of-floor time.
   Effective loss is not incoming attack strength; healing is not theoretical
   potion potency. Unvisited floors remain zero.
3. Validate the export in the existing full-run harness (sum time; reconcile
   HP; verify preservation on results and zero after replay). Log one JSON
   record per tested attempt with seed, scenario, fate, and counters.
4. Run the old regression suite, compare outcomes, then compare same-seed
   routes from the default native suite. Scripted routes are diagnostics,
   not evidence for difficulty faced by a first-time human. Keep tuning separate.
