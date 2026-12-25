# P15cl.1c design (short)
The P15cl.1b row in `tf_round_rules::Decide` no longer needs its `ghostPlantedWin` flag: it applies to every caller of `Decide` (the bomb-defuse mode; VIP and elimination use their own deciders). Flag, default argument and the `MatchOn()` call removed.
Tests: `TestPlantedGhostsDead` cases without the flag; the pre-existing line "everybody dead with the bomb planted -> no decision" changes to Rebel / SfEliminated (the human's decision). Live stage `bombround ... sfdead` expects the immediate end in every mode.
