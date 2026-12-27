# OriginFall preview graphics profiles

Three independent presentation profiles, with explicit and separately selectable 35/45/60/90/120 FPS caps. A cap is a maximum, not measured FPS. Lower target settings may reduce CPU/GPU load, battery usage and heat, but physical Android performance remains unverified. Resolution scaling uses Godot bilinear 3D scaling; normal 2D UI resolution is preserved. Camera far and skeletal detail affect presentation only, not which animals actually exist. All authoritative simulation decisions, resource ownership, save state, clocks and world generation stay unchanged.

## Integrate into the existing menu by owner

Copy only `game/scripts/preview_quality_profiles.gd` and `game/scripts/preview_quality_panel.gd`. No model or scene duplication. The existing menu and preview controllers stay authoritative.

- Existing menu preferences schema 1 has three fields. Migrate exact valid schema1 settings to schema2 with added `graphics = Profiles.default_preferences()`. Validate the old fields and `Profiles.is_valid(raw.graphics)` on new schema2. Retain malformed-settings fallback. Atomic existing menu persistence should save schema2; no world save changes.
- Create `PreviewQualityPanel.new()` in the existing Settings card. Call `set_preferences(pending_settings.graphics)` before or after adding it. Signal `preferences_changed(preferences)` copies the validated dictionary into pending settings; no effects occur until the existing Save Preferences succeeds.
- On menu startup and successful Preferences save, `Profiles.apply_preferences(settings.graphics, get_viewport())` applies only frame cap and 3D resolution, even before world exists.
- On actual new or restored world after camera and living presenter exist, `Profiles.apply_preferences(selected_graphics, get_viewport(), camera, living.presenter)` applies all three presentation parameters. Controller can supply the validated preference or read existing menu store, with no new file ownership.
- Do not connect wall-clock timing directly into simulation. Engine max FPS is only a maximum; the engine may render slower, particularly on emulator. 90/120 caps need supporting display/hardware. Do not label low preset "guaranteed 35 FPS."
- Use existing Godot animal presenter `set_detail_limit()`; the renderer reconciles near/far detail during normal updates. This does not delete life entities or alter species IDs. No change to actual world chunk generation or simulation work budgets.

Actual Godot4.8 headless test `tests/verify_quality.gd`: 87/87 passes over 15 profile/cap combinations, actual Camera3D.far, SubViewport.scaling_3d_scale, Engine.max_fps, existing AnimalAnimationPresenter.max_near, real panel signals, invalid preference rejection and JSON roundtrip. Engine.time_scale is preserved. Headless test proves settings are applied, not physical rendering performance.

Primary Godot documentation: [Resolution scaling](https://docs.godotengine.org/en/4.8/tutorials/3d/resolution_scaling.html), [Project settings and runtime controls](https://docs.godotengine.org/en/4.8/tutorials/editor/project_settings.html).
