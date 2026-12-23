# P15cg.8 - architecture design (bug fix, approved by the human 2026-12-24 via the main session)

## Findings (by reading the code; the crash itself was not reproduced, see the plan)
1. **Stale and zero handles.** `Mod_PrepareModelInstances` (map load) resets `modelhandle` only for the engine's entities and the view model. `DestroyAllModelInstances` then destroys every instance. The entities the game DLL owns keep
   their handles: `g_backEnts` (back weapons, `tf_back_weapon_draw.cpp`, which even reuses the handle while the model pointer is unchanged) and the kill cam replay entities (`g_bt`, `g_gt`, `tf_killcam_client.cpp`).
   The kill cam tracks are `memset` to 0, and `modelhandle` 0 is the first slot of the instance list (`INVALID_HANDLE` is 0xFFFF): two entities then shared one `ModelInstance_t`, or one used a slot that was freed and
   reused. `UpdateInstanceMaterials` frees and reallocates `materials`, `DestroyInstance` frees it: shared or freed slots end in a free of a pointer the allocator no longer owns.
2. **Sparse list sweeps.** `DestroyAllModelInstances` ran `i = Count()-1 .. 0` over a `CUtlLinkedList`, whose indices are sparse after removals: an instance at an index >= `Count()` was never destroyed and survived the map
   change with a stale `m_pEntity` and its `materials`. `ClearLightCache`, `StudioClearDecals` and the decal sweep used `Count()` too and touched freed indices (`PurgeDecals` on a destructed element).

## Change (client renderer and TF client code only; never the engine)
- `client/render/tf_instance_handle.h` (pure): `Owns( handle, slotLive, slotEntity, entity )`, `SweepEnd( count, maxElementIndex )`.
- `gl_studio_init.cpp`: `StudioSetupInstance` drops a handle that is not owned (stale, zero or foreign) and creates an instance of its own; `DestroyAllModelInstances` sweeps to `MaxElementIndex()`.
- `gl_studio_draw.cpp` (`ClearLightCache`), `gl_studiodecal_new.cpp` (two sweeps): `MaxElementIndex()` and `IsValidIndex`.
- `gl_world_new.cpp` `Mod_PrepareModelInstances`: also `TF_BackWeapon_InvalidateModelHandles()` and `tf_killcam_client::InvalidateModelHandles()`; `tf_killcam_client.cpp`: the tracks start with `kInvalid`.
- Self-test `tf_studio_blend_selftest` `TestInstanceHandle` (7 checks).
