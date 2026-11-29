# P12q implementation plan (recorded; implemented in the same session, human authorised "keep working")

Fork branch `tf/p12q-scoped-weapon-framework` from `tf-base-40`, PR #41, tag `tf-base-41`; hl branch `features/p12q-scoped-weapon-framework` (gitlink bump, `events/scopezoom.sc` replaces `awpzoom.sc`, plans, evidence).

Changes: exactly the file list of architecture-design.md section 6 (tf_scope, tf_scoped_weapon new, awp, m3, famas_g2, weapon_context.h, tf_weapon_registry, server/client.cpp, weapon_predicting_context.cpp, weapon_awp.cpp, hud_sniper_scope, scope_math, scope_zoom_event new / awp_zoom_event removed, game_event_manager, TACTICAL_FORCE.md).

Tests (dev self-tests, new only, no existing test changed): scope_selftest TestScopeRows, TestDecideZoomResumeMoved, TestAccuracyModeRowDriven, TestReticleSlot, TestScopedContext (live); tf_weapons_selftest TestWeaponClasses, TestNetExtraRoundTrip. Smoke E1-E5 per design 7.3.

Database impact: none. New environment variables: none.
