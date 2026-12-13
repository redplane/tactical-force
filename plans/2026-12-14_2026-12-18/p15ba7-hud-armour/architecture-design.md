# P15ba.7 — HUD armour readout: design

Status: READY (small follow-up; the human asked for the fix directly on 2026-12-13).

## Design
- **Message:** reuse the stock Half-Life `Battery` user message (1 short: the armour value) if it is still registered in
  `server/user_messages.cpp`; otherwise register it. The server sends it from `CBasePlayer::UpdateClientData` when
  `(int)pev->armorvalue` differs from a new `m_iClientBattery` (reset to -1 in `ForceClientDllUpdate`/spawn/`InitHUD`, so a
  respawn, map change and late join always resend). Same path in SP and MP (shared player code).
- **Client:** a handler stores the value in a HUD field (e.g. `gHUD.m_Health.m_iBat` or a new `m_iArmor`), cleared to 0 on
  `VidInit`/`InitHUD`/`ResetHUD`. `hud_panels_draw.cpp` draws that field instead of `kArmorPlaceholder`; the existing clamp
  0..1000 applies. `kArmorPlaceholder` is removed (or kept only as the reset value 0).
- **Spectator:** keep whatever the health row does today for spectators; never read another player's armour from entity
  state (anti-wallhack rule: the value comes only from the local player's own message).
- **Test build:** `TestValues` keeps overriding `ac` for scripted shots. The self-test in `hud_panels_selftest.cpp` (or
  `tf_hud_selftest`) replaces the "AC always 0" check with: the drawn value equals the received value, clamp at 0 and 1000,
  reset to 0 on VidInit/ResetHUD.
- No engine or mainui change, no new cvar, no FGD change.

## Tests
- Self-tests above; existing `tf_hud_selftest` and `tf_vip_selftest` counts stay green.
- Evidence per description.txt criterion 7 (MP as_oilrig with `tf_test_vip pick`, `tf_test_hurt`; SP map with an armour give).
