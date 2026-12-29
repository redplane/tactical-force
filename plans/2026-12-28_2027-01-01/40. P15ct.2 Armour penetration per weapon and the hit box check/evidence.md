# P15ct.2 evidence

Test build (`TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`), own worktree and dist, map de_dust2_cz. PrimeXT PR 448, tag `tf-base-447`.

## Self-tests and stages
- `tf_armour_selftest`: 60 passed, 0 failed (`TestArmourPenetrationTable`, `TestArmourHitsToKill` and the unchanged armour cases).
- `tf_test_armour_hit 1 all` (28 stages, 0 failed) and `hitstokill-all`, `hitstokill:weapon_ak47:helmet`, `:headshot`: single-player (victim = host) and multiplayer (victim = bot): every gun, real hits through TraceAttack / TakeDamage with the gun in the attacker's hand, hits equal `HitsToKill`. Tables: `evidence/hits-to-kill-tables.md` (gun, class, twin, damage at 20 m, hits before (1.0) and now).
- Real build: clean x64 build, `scripts\smoke-map.bat de_dust2_cz 60`: logcheck OK.
- Whole health points: the game takes whole health points (as before), so the P90 (17 damage x 0.75 = 12 a hit) needs 9 hits, not the proposal's 8 (fractional arithmetic). AK-47 4 and M4A1 5 match. The MAC-10 (0.95) needs 12 hits (was 10): it is the one gun that gets worse, as in CS.

## Hit boxes against the drawn model (R7)
`evidence/hitbox-pose-summary.txt` (gaps in units between the engine's hit boxes and the same boxes on the drawn pose; samples from a listen server with one bot) and `evidence/hitbox-snapshots.txt` (per box).
- Standing: pelvis gap 1.2 u, torso boxes 0.3 to 1.8 u: they line up. The head box is 1 to 5 u off (more when looking up or down), the arms and hands (hit groups 4 and 5, and the group 8 box on the left hand) 7 to 16 u, the right calf and foot 6 to 8 u.
- Running (human and bot): pelvis gap 2 to 3 u, head / chest / stomach 4.5 to 9 u, the legs and feet up to 36 u.
- Crouched (human and bot): pelvis gap 4.3 to 4.9 u, head / chest / stomach 5 to 8 u, arms and the group 8 hand box 14 to 26 u.
- Crouch-walking (human): pelvis 2.7 to 3.5 u, worst box 28 u. A bot crouch-walk could not be forced (a bot ducks only when paused or on a crouch link), so there is no bot sample.
So the hit boxes do NOT fully line up with the drawn model for a moving or crouched player: the engine poses the upper sequence only (no gait layer), the drawn pose adds it. The pelvis and torso stay within a few units (a body shot still hits); the limbs, feet and the head box in a crouch drift by 15 to 36 u. A fix task is for the human to decide. Screenshots (`bot-standing-front.jpg`, `bot-standing-side.jpg`, `host-crouched-thirdperson.jpg`; red = engine boxes, green = drawn pose); the running and crouch-walking screenshots were not usable (the game could not be frozen exactly on the pose) and are not included: the numbers above are the evidence for those poses.
- The line-of-sight probe (`tf_dev_hitboxes_probe`, a real trace at each drawn box centre) is noisy as a metric (overlapping boxes: about half the centres report another group even standing), so the gaps are the figure to read.
