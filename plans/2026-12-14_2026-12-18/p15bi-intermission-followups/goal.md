# Goal: P15bi - the follow-ups left open by P15be.1 (round armoury test on fy_ maps, a player joining during the intermission)

Status: **APPROVED on 2026-12-15** by the main session, which the human authorized to approve (the human said "Fix the
still open issues"). Open questions: **7 of 7 resolved** (the product owner's recommendations, accepted as written; one
addition to Q3). Feature list: `../features.md` (P15bi, F15bi.1 and F15bi.2). Task folders: `p15bi1-round-armoury-fy`,
`p15bi2-intermission-late-joiner` (independent of each other).
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (this sprint). Numbering: P15bi (P15bg is taken by another
session). Source: the "Result (implemented)" section of `../p15be1-intermission-view-crash/implementation-plan.md` (main,
PrimeXT tf-base-242).

## The two open items

1. **Round armoury test on fy_ maps.** `tf_test_round` passes 8 of 8 on de_dust2_cz but fails 2 cases on fy_dust_c11
   (elimination): "taking the armoury hides it" and "the reset reports a taken armoury". The P15be.1 developer guessed the
   knife-only spawn on fy_ / aim_ maps (P15as.5) causes it and did not check the build before P15be.1.
2. **A player who joins during the end-of-match screen.** In the P15be.1 evidence (run 7.5) a second client joined during a
   120 s intermission: it connected, played through the map change and did not crash, but its log shows no
   `TFINTERMISSION client` line during that intermission (its first one appears only at its next intermission). So a player
   who joins then apparently never sees the end-of-match view.

## Facts found in the code today (for the architect's context; the architect confirms them)

- The failing cases are in `tf_test_round` (`server/gamerules/tf_mode.cpp`): the test creates an AWP `armoury_entity`
  (CS item 10) at player 1's feet, makes player 1 touch it, and expects the item to be hidden and not solid, then expects
  the round reset to report it as taken. So on fy_dust_c11 either the touch does not give the AWP to player 1 (the item stays
  visible), or the test's premise does not hold there (for example player 1 already carries something, a pick-up rule
  differs, or the item was refused for another reason).
- P15as.5 already has a test stage `tf_test_loadout ... melee-map-pickup` that shows "an armoury item can be picked up" after
  a knife-only spawn on a melee map (with the AK-47, CS item 4). So the code's present rule appears to be: on fy_ / aim_
  maps the spawn is knife-only, but armoury items can still be picked up. Nothing found so far says armoury items on fy_
  maps are deliberately disabled.
- A difference worth checking: the failing test uses the AWP, a sniper rifle; the passing P15as.5 stage uses the AK-47.
- The stock multiplayer join path (`CHalfLifeMultiplay::InitHUD`, `server/gamerules/multiplay_gamerules.cpp`) already sends
  the intermission message to one joining client when the match is over (`g_fGameOver`); TF's own intermission start is in
  `server/tf_intermission_server.cpp`. Why the joiner in run 7.5 printed no client line (the message is not sent at that
  moment, it arrives before the client can show it, the joiner sits in the team or loadout menu, or the client log line is
  only written on a path the joiner does not take) is for the architect to find.

## Goal

Both items left open by P15be.1 are closed with evidence: the round test is correct on every map kind and the game's
armoury behaviour on fy_ / aim_ maps is the decided one; a player who connects or finishes loading during an intermission
sees the same end-of-match view as everyone else until the map change, and nobody crashes.

## Scope and assumptions

- In (item 1): finding whether the test or the game is wrong on fy_dust_c11, fixing whichever is wrong, the round test
  passing on every map kind (de_, cs_, as_, fy_, aim_), armoury pick-up and per-round reset on fy_ / aim_ maps as decided
  in Q1, a check of the build before P15be.1 so a regression is ruled out or found.
- In (item 2): a player who connects, or finishes loading, while an intermission runs; what he sees and can do until the map
  change; the map change and his normal join into the next match; no crash on either side.
- Out: engine changes; a new intermission screen or scoreboard; the intermission length (`mp_chattime`); the knife-only
  spawn rule itself (P15as.5, unchanged); the map-change rules; the P15be.1 spot choice (unchanged; a joiner uses it).
- SP/MP parity (human 2026-12-02): item 1 is a gameplay rule (armoury pick-up and reset) and is covered in both SP and MP.
  Item 2 is multiplayer only by nature (a single-player game has no second client joining); recorded as such, not a parity
  gap.

## Open questions (all decided by the main session, 2026-12-15)

- [x] **Q1. Armoury items on fy_ / aim_ maps: pickable at all?** The knife-only spawn (P15as.5) says nothing about armoury
  items, and the P15as.5 test `melee-map-pickup` shows they are pickable today.
  **Recommendation:** yes, pickable, and reset at each round start exactly as on every other map (taken items come back,
  untaken items stay). Fighting for the armoury weapons is the point of a fy_ map in CS. The knife-only rule stays about the
  spawn only.
  **Decided by the main session, 2026-12-15:** recommendation accepted: pickable, and reset at each round start exactly as on every other map; the knife-only rule (P15as.5) is about the spawn only.
- [x] **Q2. If the game turns out to be wrong (the pick-up or the reset fails on fy_ maps), fix the game in this task?**
  **Recommendation:** yes. If the test is wrong (a premise that does not hold on fy_ maps, for example the item it uses or
  what player 1 carries), fix the test so it checks the same rule on every map kind, and say which it was in the result.
  Either way, check the build before P15be.1 (PrimeXT tf-base-241) to state whether the failure is a regression.
  **Decided by the main session, 2026-12-15:** recommendation accepted: the game is fixed if it is wrong, the test is fixed if its premise does not hold on fy_ maps; the result says which it was, and the build before P15be.1 (tf-base-241) is checked so a regression is ruled out or found.
- [x] **Q3. Coverage of the round test.** **Recommendation:** `tf_test_round` passes on at least one map of each kind that
  plays rounds (de_dust2_cz, fy_dust_c11, one aim_ or cs_ map if installed, as_oilrig), in MP, and the armoury pick-up and
  reset are shown in SP on fy_dust_c11 too; plus an in-game check on fy_dust_c11 with bots: a player picks up a map armoury
  item, the next round starts and the item is back.
  **Decided by the main session, 2026-12-15:** recommendation accepted: as recommended, with one addition: the aim_ or cs_ map run happens only if such a map is installed; otherwise the result states it was skipped.
- [x] **Q4. A player who joins during the intermission: intermission view, or spectate until the map change?**
  **Recommendation:** the intermission view, as in CS: from the moment he can see the game until the map change he sees the
  same end-of-match scoreboard and fixed camera as everyone else, no weapon, no HUD beyond what the others see, he cannot
  move, shoot or spawn. Then he joins the next match normally.
  **Decided by the main session, 2026-12-15:** recommendation accepted: the intermission view, as in CS (not spectating).
- [x] **Q5. The joiner's camera.** The P15be.1 rule chooses a spot on each client (a random map spot, else the player's own
  view). A joiner has no "own view" from the match. **Recommendation:** the same P15be.1 rule (a random map spot when the
  map has one); on a map with no spot, the place he would be put at on joining (his spawn or spectator start), standing
  still. The view need not be the same spot as the other players see. Never a crash, never an invalid place.
  **Decided by the main session, 2026-12-15:** recommendation accepted: the P15be.1 rule (a random map spot); on a map with no spot, the place he would be put at on joining, standing still.
- [x] **Q6. Menus and the scoreboard for the joiner.** **Recommendation:** no team, class or loadout menu opens during the
  intermission (it opens after the map change, as for any new player); he is listed on the scoreboard with 0 kills like a
  CS joiner; a bot added during the intermission (bot quota) behaves the same: no spawn, no action until the map change,
  no crash.
  **Decided by the main session, 2026-12-15:** recommendation accepted: no team, class or loadout menu during the intermission; listed on the scoreboard with 0 kills; a bot added during the intermission waits until the map change.
- [x] **Q7. Evidence for item 2.** **Recommendation (test build, `TF_LOADOUT_DIR` set to a scratch folder):** a second client
  (a) connects during an intermission and (b) connects just before it and finishes loading during it, on a map with
  intermission spots and on one without; each joiner's log shows its `TFINTERMISSION client` line during that intermission;
  a screenshot of the joiner's view; both clients go through the map change into the next match with no crash; a joiner
  that disconnects during the intermission leaves no crash; plus the real-build smoke run (`TF_EXPECT_KIND=game`) with one
  late join.
  **Decided by the main session, 2026-12-15:** recommendation accepted: as recommended.

## Approval

Approved by the main session on the human's authorization, 2026-12-15. No question needs the human.
