# Next narrative slice: what comes back from beneath the village

## Why
The first choice already alters the route, economy, Darya and damage, but the game's last frame is currently the same generic ПОБЕДА/ТЫ ПАЛ panel. A paid-off consequence matters more than another palette or another boss. Keep the three-floor playable foundation, don't add another currency or a second prompt at the last second.

## Specification
- First page: one short human clue, not an exposition dump. Example tone: «Я вырезала своё имя на косяке. Если спалишь его, дом тебя ещё пустит. Меня уже нет. Д.» Preserve the numeric consequences and Esc. No name choice should still be possible; never fake a selection in the ending.
- Ending IDs from actual snapshot only: return => «Имя на косяке», burn => «Тёплый пустой дом», found/unknown => «Лист в кармане». Death never shows an ending. The outcome copy shows a physical consequence: on return, Darya knocks twice and gets an answer from inside; on burn, the same double knock is answered by the settling wood in an empty house. On ignored choice, reflect a closed book and a name still legible, not blame.
- Distinct color/light composition with the real game window art, narratively varied house detail, existing HUD/controller semantics. Quotes and tone can change during implementation. Keep Enter and the same click target returning to the hub, show book-choice summary and loot/rank, don't change save format, reward persistence or underlying damage.
- Main UI panel should read at 800x586 and 960x704 without stealing readability, use safe max width per authored line.
## Tests first
1. Add a dedicated SceneTree test for the exact names, mode and three outcome IDs, semantic distinction, fitted Russian copy and Enter and click behavior. Report real automated evidence separately from synthetic payload checks.
2. Extend normal full-run test to assert the exact ending ID using the real Rust state on both named paths. Exercise all existing regressions and save/re-entry if changed. Capture all three end cases; distinguish a direct no-choice scenario fixture from a full no-choice playthrough if only fixture achieved.
3. Cover absent/unknown fields without fabricating that the player took an action. Capture focused test in the normal and small Linux window. Build/verify native ZIP and upload privately.
## Later
An echo of the encounter can become a persistent epilogue or evolving NPC scene, but don't invent new resources in this slice. Rework broader room variation, routes, ambiences and combat feedback afterward. Still a prototype.

## Implementation checkpoint
- The opening leaf mentions Darya's two knocks. The three replay outcomes are tied to the actual Rust snapshot, and their display does not award extra resources or alter combat, controls or serialization.
- The result screen in victory uses the existing flooded panorama. Death retains the prior non-epilogue screen. Missing and unfamiliar name states fall back to the undecided text without claiming an action.
- Red test reproduced the missing ending selector. Six real automated victories (two seeds with burned, returned and unopened paths) prove the displayed IDs, and both Enter and button activation return to the hub with the same banked loot. The tests additionally check that no outcome appears during combat, in the hub or after death, and that the authored Russian strings fit.
- The exact title, art, details and authoring still leave room for a later narrative chapter; this is a result-screen revision, not a claim that the entire storyline is finished.
