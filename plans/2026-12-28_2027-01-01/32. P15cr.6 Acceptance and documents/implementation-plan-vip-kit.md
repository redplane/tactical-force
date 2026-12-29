# P15cr.6 follow-up: VIP `kit` stage with a bot VIP (test-only)

Human decision 2026-12-29 (option A): a bot VIP holding the ballistic shield is by design (P15ba.8); the `kit` stage checks the weapon in hand only for a human VIP.

- Change: `game/primext/server/tf_vip_test.cpp`, `RunEquipStage` "kit": `botVip = FL_FAKECLIENT`; the in-hand check is skipped for a bot. Reserve 35/35, M61, flashbang, armour 200 are still checked for bots.
- No game behaviour change; test build only (`TF_DEV_TESTS`). No tests added or changed; no DB, no env vars.
- Branch/PR: fork `tf/p15cr6-vip-kit-test` from master (tf-base-439) -> master, tag next tf-base-N; hl `features/p15cr6-vip-kit-test` bumps the gitlink.
- Evidence: `tf_test_vip kit` on as_oilrig with a bot VIP and with a human VIP, both ok.
