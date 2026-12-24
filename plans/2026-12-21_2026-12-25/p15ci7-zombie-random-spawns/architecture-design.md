# P15ci.7 architecture note: Zombie spawns from the CSDM file

Status: ready (human request 2026-12-24; replaces Z9). Small change, no new module.

- `tf_spawn_file::ModeUsesFile` also returns true for `Mode::Zombie`. That alone makes `tf_spawn_file_server::OnLevelStart` read and validate
  `maps/<map>.spawns.cfg` for a Zombie match in multiplayer (single-player never runs Zombie; the existing `g_multiplayer` gate stays).
- `CZombieMode::GetPlayerSpawnSpot` first calls `tf_spawn_file_server::Pick( pl, false )` (modeHasTeams false: every point is allowed whatever its
  team column, the pick is random among the points not occupied and prefers distance from the nearest living other player, exactly the FFA
  rule). A non-null point is the spot (the shared `CGameRules::GetPlayerSpawnSpot` then applies the file's view angles and the telefrag rule). No
  file: the existing look-team code (Z9) runs unchanged, so a map without a file keeps today's behaviour.
- The look team (model) and `m_tfLookTeam` are untouched. TDM and FFA code paths are not edited.
- Files: unchanged import path (`:csdmspawns` copies every `*.spawns.cfg` of TF_CSDM_SPAWNS_DIR of at most 64 KiB, never overwriting); no script change is
  needed, the CSDM 2.1.2 folder holds no file above 1.4 KB. Maps Zombie can play that the CSDM folder has no file for keep the fallback.
- Overlap: P15ci.3 edits `CZombieMode` elsewhere; this change is the one hook and one include.
