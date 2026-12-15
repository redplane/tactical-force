# Goal: P15bd - dropped weapons never exhaust the server's edicts

Status: **APPROVED on 2026-12-15** by the main session, which the human authorized to approve (the
human chose "fix as a separate task" when the bug was found in P15bc.2). Open questions: **12 of 12
resolved** (all decided by the main session, 2026-12-15). Feature list: `../features.md` (P15bd,
F15bd.1). Task folder: `p15bd1-dropped-weapon-cleanup`.
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (this sprint). Numbering: P15bd is
the next free group after P15bc (P15bc.1-.2 are done, PrimeXT tag tf-base-233).

## The bug (found during P15bc.2)

In a multiplayer classic deathmatch (`tf_mode classic`, de_dust2_cz, 8 bots) the server dies after a
while with `Host_Error: SV_AllocEdict: no free edicts (max is 2048)` and the engine returns to the
menu. Source: `p15bc2-bot-deathmatch-roaming/implementation-plan.md`, "Implementation result" (the
classic line).

- It happens with the P15bc.2 roaming and with the legacy bot movement (`tf_dev_bot_roam_legacy 1`),
  so the bug predates P15bc.
- What piles up: dropped weapons and their ground items. The log holds about 2200 `TFWPOSE ground`
  and 1800 `TFPICKUP` events, and the ground item edict indices climb to 2047.
- Classic has no round restart, so nothing clears the dropped weapons in bulk. Team deathmatch and
  free-for-all did not hit the limit in the same time, but any long respawn-mode match could.

## Facts found in the code today (for the architect's context; the architect confirms the cause)

- Every drop path (G drop, multiplayer death drop, give-replace, NPC death drop) packs the weapon into
  its own weaponbox (`TF_PackWeaponInBox`, `server/weapons.cpp`). A box holds one weapon entity, so
  one dropped weapon costs at least 2 edicts.
- Multiplayer already expires a dropped weapon: team deathmatch and free-for-all after 15 s (P15s2,
  the setting is ignored); every other mode, classic included, after the server setting
  `tf_weapon_staytime` (P11d, default 300 s, 0 = never, at most 3600). Single-player boxes never
  expire.
- So classic keeps up to 5 minutes of drops; at classic's kill rate (8 bots, each death drops the
  primary, the secondary and the grenades) that alone may approach the limit, or the expiry may not
  free everything it should (a leak). Both are open until the architect measures them.
- `gameinfo.txt` sets `max_edicts 2048`.

## Goal

A match in a respawn mode (classic, team deathmatch, free-for-all), and a long round in a round mode,
never runs out of edicts because of dropped weapons, grenades or other items, however long it runs:
the number of edicts in use stays bounded. Single-player obeys the same bound. Nothing a player owns,
nothing the map placed and nothing a mission needs (the C4, the VIP) disappears.

## Scope and assumptions

- In: a bound on dropped items on the ground (every drop path, every mode, SP and MP), the root cause
  of the classic overflow, an audit of every other source of growing edicts during a long match, and
  long-run evidence.
- Out: raising the engine edict limit as the fix (the bound must hold at 2048), engine changes, new
  human-facing settings, changes to how and what a player drops (P11d, P12m, P15t stay as they are),
  the bots' behaviour.
- SP/MP parity (human 2026-12-02): the rule is one shared rule; SP differs only where reasoned below
  (Q6).

## Open questions (all decided by the main session, 2026-12-15)

- [x] **Q1. What counts as a "dropped item".** **Decided by the main session, 2026-12-15:** any
  weapon or grenade lying on the ground that a player, a bot or an NPC dropped (G drop, death drop,
  give-replace, NPC death drop, a shield dropped), whatever the mode. An item the map placed (an
  armoury item, a map-placed weapon) is not a dropped item while it lies where the map put it; once
  a player picks it up and drops it again, it is.
- [x] **Q2. What is never removed.** **Decided by the main session, 2026-12-15:** a weapon in a
  player's, bot's or NPC's inventory (in hand or carried); a map-placed armoury item or map-placed
  weapon that nobody has picked up; the C4, dropped or planted; the VIP's equipment and anything a VIP
  round needs; a live (thrown, not yet exploded) grenade, which ends by itself.
- [x] **Q3. Stay time per mode.** **Decided by the main session, 2026-12-15:** unchanged. Team
  deathmatch and free-for-all keep 15 s; classic and the round modes keep `tf_weapon_staytime`
  (default 300 s). Reason: the stay time is a gameplay feel the human already set; the bound comes
  from Q4, which also covers a server that sets the stay time to 0 (never).
- [x] **Q4. A cap on dropped items.** **Decided by the main session, 2026-12-15:** at most **128**
  dropped items lie in the world at once, in every mode, SP and MP. When a new drop would make 129,
  the oldest dropped item (by drop time; an item picked up and dropped again counts from its new
  drop) is removed first. 128 items are about 256 edicts, far below 2048, and more than a player can
  use. Fixed value, no new setting.
- [x] **Q5. A low-edict backstop.** **Decided by the main session, 2026-12-15:** yes. If the free
  edicts ever fall below a safety margin (about 10 % of the limit) whatever the cause, the oldest
  dropped items are removed until the margin is restored, and a log line says so. It must never be
  what normally bounds a match (the evidence shows it does not fire in the long runs).
- [x] **Q6. Single-player.** **Decided by the main session, 2026-12-15:** SP keeps its dropped items
  with no stay time (unchanged: the player may come back for an NPC's weapon), but the cap of Q4 and
  the backstop of Q5 apply in SP too. Reason: an expiry would harm SP play (a weapon left behind
  vanishes while the player explores), while a cap of 128 never bites in normal SP play and keeps the
  same edict bound as MP.
- [x] **Q7. How a removal looks.** **Decided by the main session, 2026-12-15:** the item simply
  disappears (as the stay-time expiry today), with a log line naming the item and the reason
  (expired, cap, low edicts). An item being picked up in the same moment is either picked up or
  removed, never both, never duplicated, never a crash.
- [x] **Q8. Grenades and ammunition.** **Decided by the main session, 2026-12-15:** a dropped grenade
  and any ammunition lying on the ground follow the same rule as a dropped weapon (they count toward
  the cap and expire with the stay time).
- [x] **Q9. Other edict leaks.** **Decided by the main session, 2026-12-15:** the task audits every
  source of entities that grows during a long match (bodies and corpses, gibs, thrown grenades and
  their effects, flashbang and smoke effects, shields, bot-owned helpers, respawn and kit entities,
  sound or hint entities, anything else the measurement shows) and fixes each leak it finds; a leak
  that needs a large separate change is recorded as a follow-up with its measured growth rate.
- [x] **Q10. Root cause.** **Decided by the main session, 2026-12-15:** the task first finds out why
  classic overflowed (too many items within 300 s, or items that the expiry did not free, or another
  leak) and states it in the implementation result; the cap must not hide a real leak.
- [x] **Q11. Long-run evidence.** **Decided by the main session, 2026-12-15:** a 30-minute classic
  match on de_dust2_cz with 8 bots (test build, `TF_LOADOUT_DIR` set, the P15bc.2 setup) with the
  number of edicts in use logged at least once a minute: no `Host_Error`, the count never above
  1024, and the highest count of the last 20 minutes not more than 10 % above the highest count of
  the first 10 minutes (bounded, not growing). Also 15-minute team deathmatch and free-for-all runs,
  a bomb-defuse run of several rounds, a stress run that drops far more than 128 items quickly, an SP
  run, and the real-build smoke run.
- [x] **Q12. Engine limit.** **Decided by the main session, 2026-12-15:** `max_edicts 2048` stays;
  raising it is not the fix (it would only delay the crash).

## Approval

Approved by the main session on the human's authorization, 2026-12-15. No question needs the human.
