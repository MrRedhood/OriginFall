# Household exterior and service visuals

142 source profiles; first 86 reviewed: 20 distinct primary, five existing shared, four existing composition candidates, 56 abstract internal/UI, one unresolved bathhouse host. 56 remaining. Optional animated replacements for two existing HUT primaries excluded from count.

## Household Batch 001: exterior hygiene and portable service fixtures

| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |
|---|---|---|---:|---:|---:|---|
| ✅ | HUT-000006 | Portable camp toilet | 266 | 182 | 134 | closed weatherproof portable privacy cabin; no indoor geometry or person; clean, used, damaged, maintenance. |
| ✅ | HUT-000017 | River bathing platform | 324 | 240 | 192 | broad low timber bathing platform with stepped water access, rail and support piles; clean, used, damaged, maintenance. |
| ✅ | HUT-000018 | Stone wash basin | 424 | 280 | 136 | single low carved stone washing bowl on pedestal, no water-safety claim; clean, used, damaged, maintenance. |
| ✅ | HUT-000019 | Wooden wash tub | 432 | 252 | 100 | wide shallow staved wooden tub, rounded metal/rope exterior hoops; clean, used, damaged, maintenance. |
| ✅ | HUT-000020 | Communal bathing pool | 228 | 156 | 156 | open-air stone-lined pool with broad descending steps and exterior stone rim; clean, used, damaged, maintenance. |
| ✅ | HUT-000023 | Hand-pump shower | 280 | 172 | 160 | external shower upright, hand pump silhouette, wood platform and partial privacy panel; clean, used, damaged, maintenance. |
| ✅ | HUT-000024 | Gravity-fed shower | 312 | 260 | 196 | outdoor privacy enclosure with elevated covered header tank and external pipe silhouette; clean, used, damaged, maintenance. |
| ✅ | HUT-000029 | Laundry washboard | 218 | 146 | 98 | portable ribbed inclined washboard with timber surround and grip; clean, used, damaged, maintenance. |
| ✅ | HUT-000030 | Manual clothes wringer | 316 | 220 | 184 | compact stacked roller wringer with crank mounted over wooden wash tub; clean, used, damaged, maintenance. |
| ✅ | HUT-000033 | Clothes drying line | 188 | 110 | 82 | two timber supports, suspended cord and representative draped clean fabric; clean, used, damaged, maintenance. |

First 33 exact HUT profiles reviewed: ten primary visuals, two shared aliases HUT001/003→BLD034, one HUT002 existing shelter/latrine composition candidate, 19 indoor/UI-only, one HUT021 pending public bathhouse BLD3661–3665. No new waste, water, health, sanitation networks or gameplay. Closed shell cabin no interior. HUT017 broad stepped bathing platform distinct from actual BLD065 mooring dock; HUT030 stacked laundry wringer distinct from FOD027 crop crusher.

[Editable Blender source](../../assets/blender/households/Household_Exterior_Hygiene_001.blend) · [Runtime GLB](../../assets/runtime/households/Household_Exterior_Hygiene_001.glb) · [Actual master and R0 sheet](../../assets/qa/household_exterior_hygiene_001_contact.jpg) · [Actual R1/R2](../../assets/qa/household_exterior_hygiene_001_lods.jpg) · [Actual state variants](../../assets/qa/household_exterior_hygiene_001_states.jpg) · [Actual reverse sides](../../assets/qa/household_exterior_hygiene_001_reverse.jpg) · [32px projection](../../assets/qa/household_exterior_hygiene_001_projected_small.jpg) · [Preview icon atlas](../../assets/runtime/map_icons/Household_Exterior_Hygiene_001_map.png) · [Validation manifest](../../assets/qa/household_exterior_hygiene_001_manifest.json).

60 actual static meshes, 10 primary R0 unique, zero degenerates. Optional [animation companion GLB](../../assets/runtime/households/Household_Exterior_Motion_001.glb) and [editable source](../../assets/blender/households/Household_Exterior_Motion_001.blend), [actual Godot playback report](../../assets/qa/household_exterior_motion_001_manifest.json), [preview poses](../../assets/qa/household_exterior_motion_001_poses.jpg). Four mesh nodes total, two actual imported transform-playable clips for HUT023 pump handle and HUT030 crank; same R0 triangle totals as static. Zero additional primary count. No actual operation, water or service gameplay, future event-bound door/flow effects, no measured physical Android FPS.

## Household Batch 002: exterior water and utility service objects

| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |
|---|---|---|---:|---:|---:|---|
| ✅ | HUT-000037 | Clay water jar | 684 | 260 | 120 | tall shouldered narrow-neck terracotta water vessel with opposing loop handles; clean, used, damaged, maintenance. |
| ✅ | HUT-000039 | Household rain barrel | 496 | 276 | 140 | upright staved rain barrel with closed lid/downspout inlet and external tap; clean, used, damaged, maintenance. |
| ✅ | HUT-000055 | Hearth-heated water kettle | 488 | 288 | 146 | soot-dark rounded kettle with curved spout, lid and bail handle; clean, used, damaged, maintenance. |
| ✅ | HUT-000056 | Wood-fired bath boiler | 276 | 192 | 148 | closed standalone metal water boiler with lower firebox facade and chimney exterior; clean, used, damaged, maintenance. |
| ✅ | HUT-000058 | Gravity roof header tank | 164 | 140 | 122 | closed rectangular elevated roof header tank with support frame and exterior pipe silhouette; clean, used, damaged, maintenance. |
| ✅ | HUT-000060 | Manual water lift pump | 308 | 208 | 146 | small cast-metal pedestal hand pump with spout and lever, no well/building duplicate; clean, used, damaged, maintenance. |
| ✅ | HUT-000075 | Solar thermal water heater | 294 | 202 | 166 | roof-mount inclined flat collector and compact horizontal storage cylinder on frame; clean, used, damaged, maintenance. |
| ✅ | HUT-000076 | Heat-pump water heater | 326 | 232 | 156 | exterior fan compressor cabinet and closed thermal storage tank; clean, used, damaged, maintenance. |
| ✅ | HUT-000083 | Sealed holding tank | 312 | 224 | 128 | closed horizontal tank above ground, saddle supports and external cap/stubs; clean, used, damaged, maintenance. |
| ✅ | HUT-000086 | Sewer inspection chamber | 280 | 184 | 124 | surface access cover on square curb collar, no below-grade interior; clean, used, damaged, maintenance. |

53 exact HUT034–086 reviewed: 10 unique new exterior/portable objects, 3 shared visual aliases, 3 existing host/composite candidates, 37 internal/hidden/UI-only. HUT039 first visible rain barrel; WTR011 pending future reuse. HUT060 compact cast-metal pump distinct from BLD074 timber counterweight lift, WTR004 pending future compatible composition. HUT080 reuses physical BLD071 ditch shape without merging wastewater and potable/irrigation networks. No actual service, sanitation, water, heat or health simulation.

[Editable Blender source](../../assets/blender/households/Household_Water_Utility_002.blend) · [Runtime GLB](../../assets/runtime/households/Household_Water_Utility_002.glb) · [Actual master and R0](../../assets/qa/household_water_utility_002_contact.jpg) · [Actual R1/R2](../../assets/qa/household_water_utility_002_lods.jpg) · [State variants](../../assets/qa/household_water_utility_002_states.jpg) · [Actual reverse sides](../../assets/qa/household_water_utility_002_reverse.jpg) · [32px projection](../../assets/qa/household_water_utility_002_projected_small.jpg) · [Preview icon atlas](../../assets/runtime/map_icons/Household_Water_Utility_002_map.png) · [Validation manifest](../../assets/qa/household_water_utility_002_manifest.json).

60 actual static meshes, ten unique R0, zero degenerate. Optional [animation companion GLB](../../assets/runtime/households/Household_Water_Motion_002.glb), [editable source](../../assets/blender/households/Household_Water_Motion_002.blend), [actual playback report](../../assets/qa/household_water_motion_002_manifest.json), [motion pose sheet](../../assets/qa/household_water_motion_002_poses.jpg). Six mesh nodes for three imported playable clips: rain tap, manual pump handle, heat-pump rotor; same aggregate R0 triangle budgets. Zero extra primary count; no physical operation/flow/heat/power/game binding. No measured Android FPS.
