# Forge quote
The player sees the current weapon's damage before and after the purchase,
the actual shard price (including Darya's discount), and any healing at
the current HP. A shortfall says exactly how many shards are missing; no
purchase key is advertised when the offer cannot be taken. The quote
appears near the bench, away from the door and other prompts.

Costs, radius, rank, weapon tier, healing, ammo and reload handling are
unchanged. Both the quote and purchase use the Rust rules; damage includes
the currently active bonuses, not a claim about sustained DPS. The
unit test compares the quote with the actual purchase for both upgradable
tiers of all nine weapons across all three outcomes of the name decision.
Full runs compare the real quote and purchase, plus a repeated E.
