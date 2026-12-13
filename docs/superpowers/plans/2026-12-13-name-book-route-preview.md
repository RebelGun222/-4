# First minute: show the route before choosing Darja's fate

The Book listed the reward for returning Darja's name, but presented only damage for burning it. The game gave no immediate confirmation in the safe zone that the corresponding exit rule changed. Preview real direction and payoff in the Book, then confirm below the hearth. Do not alter gates, RNG, rewards, safe zone, story, or input.
1. Extend name_choice_test.gd before UI work. Assert both directions, explicit persistence on defer, measured card bounds, untouched core snapshot on preview, and truthful consequences on both clicks. Confirm the text disappears before combat.
2. Extract book_route_card(action) and draw with the existing buttons. Explicitly say after combat; returning opens a new route without closing the old. Restore B hint when undecided. No new modal or mutable state.
3. Retest mouse, drag, keyboard, outcomes and defer. Run all existing scenario and route regression. Capture 960×704 and 799×586 windows; use Win32 smoke and three native routes before delivery. No main.

### Local proof
- Red: the old Book lacked a route preview. Green: correct direction and timing, language fits each column, no snapshot mutation, mouse commit changes only the existing outcome, Esc/defer leave choice undecided, opening combat hides the confirmation. Existing click/drag/echo tests retained.
- X11 at 960×704 and compact 799×585 captures both Book and real choice results. Playable normal click/keyboard paths are unchanged. Native Win32 smoke additionally samples both chips in the actual desktop window.
