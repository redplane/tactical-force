# P15cl.1b design (short)
`tf_round_rules::Decide` gets a trailing parameter `ghostPlantedWin` (default false, so every other caller and test is unchanged). After the exploded and defused rows:
planted, both teams present, every Special Force dead, every Rebel dead -> `{ Rebel, SfEliminated }` (a Rebel alive is already row 4). `CBombDefuseMode::DecideRound` passes
`tf_ghost_server::MatchOn()`. No new reason, no message or wire change. The human's rule is deliberately not shared with Default (reported to the coordinator).
Tests: `TestPlantedGhostsDead` (Ghost vs Default cases), live stage `tf_test_ghost bombround <a|b|real> sfdead` (immediate end in Ghost). No existing test changes.
