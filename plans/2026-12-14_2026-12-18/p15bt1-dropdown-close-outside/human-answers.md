# P15bt.1: human answers

## 2026-12-16: design approved with one change to decision 2 (option B)

The human approved `architecture-design.md` with ONE change to D2:

- **Old D2:** a click on another drop-down's button while a list is open only closes the open list (the other does not open).
- **New D2 (option B):** that click closes the open list AND opens the clicked drop-down in the same click. After it exactly one list is open; there is never a frame with two open lists.

All other decisions stay: a click on anything else outside the open list (field, checkbox, switch, button, table, empty space) only closes the list and is swallowed (press and release); a click inside works as today; Escape closes only the list; lists are closed on Show / Hide; D5 (keyboard) stays.

Consequences recorded in `implementation-plan.md` (the design file and `description.txt` are not edited by the developer):

- `description.txt` acceptance criterion 2 says the click on another drop-down's button "does not open the other drop-down". It now conflicts with option B. The product-owner must change that sentence (suggested: "a click on another drop-down's button closes the open list and opens that drop-down; a click on anything else closes the list and does nothing else").
- `architecture-design.md` D2, the `tf_dropdown_rule` contract (section 4), 5.1 and 5.4 items 3 and 4 are superseded by the plan where they differ.
