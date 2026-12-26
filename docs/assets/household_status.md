# Household exterior and service visuals

142 source profiles; all 142 reviewed: 30 distinct primary, ten existing shared, nine existing composition candidates, 74 abstract internal/UI, 19 unresolved host/vehicle profiles. No unreviewed HUT profiles. Optional animated replacements for two existing HUT primaries excluded from count.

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

## Household Batch 003: exterior waste, vent and power-service objects

| Status | ID | Object | R0 triangles | R1 | R2 | Visible distinction |
|---|---|---|---:|---:|---:|---|
| ✅ | HUT-000089 | Household greywater filter | 236 | 168 | 158 | low closed exterior filtration service cabinet with access caps and symbolic pipe stubs; clean, used, damaged, maintenance. |
| ✅ | HUT-000095 | Sewer odor control vent | 324 | 196 | 140 | standing exterior capped sewer ventilation post on small surface collar; clean, used, damaged, maintenance. |
| ✅ | HUT-000101 | Covered refuse barrel | 420 | 284 | 172 | closed reinforced lidded refuse barrel with handle and foot base, no displayed contents; clean, used, damaged, maintenance. |
| ✅ | HUT-000106 | Recycling sorting bench | 312 | 276 | 144 | outdoor segmented workbench with empty separated collection trays and labeled-neutral divisions; clean, used, damaged, maintenance. |
| ✅ | HUT-000108 | Organic waste compost bin | 240 | 168 | 144 | rectangular closed timber compost enclosure, slats, exterior lid and latch; clean, used, damaged, maintenance. |
| ✅ | HUT-000119 | Open hearth ventilation hood | 176 | 156 | 144 | freestanding tapered exterior canopy hood and flue on visible supports, no hearth duplicate; clean, used, damaged, maintenance. |
| ✅ | HUT-000120 | Roof smoke vent | 222 | 78 | 54 | roof attachment exterior curb and low louvered monitor vent with weather cap; clean, used, damaged, maintenance. |
| ✅ | HUT-000130 | Room air conditioner | 194 | 152 | 130 | exterior wall-mount window air conditioner sleeve with protective grille and support brackets; clean, used, damaged, maintenance. |
| ✅ | HUT-000141 | Backup home battery cabinet | 168 | 120 | 72 | closed compact exterior wall/pad-mounted battery cabinet with opaque indicator and connection cover; clean, used, damaged, maintenance. |
| ✅ | HUT-000142 | Home emergency generator enclosure | 166 | 130 | 106 | closed skid-mounted exterior generator housing, service panel and vent grille; clean, used, damaged, maintenance. |

Final 56 exact HUT087–142 reviewed: ten new genuine exterior objects, five shared visuals, five existing host/composition candidates, eighteen indoor/hidden UI-only, eighteen unresolved host/vehicle visuals. Exact pending BLD/WTR/VEH links retained, no duplicate building/vehicle. HUT121 integrated chimney host appearances actual BLD331/333 manifest, not standalone new. HUT131 possible compressor exterior from HUT076 only, no installed AC. Closed waste volumes, no visible contents or technical treatment/electrical design. Combined 142 profiles: 30 new primary, ten shared art, nine host/composite, 74 indoor/hidden UI-only, 19 unresolved hosts. Review coverage not complete implementation or all host art.

[Editable Blender source](../../assets/blender/households/Household_Waste_Vent_Power_003.blend) · [Runtime GLB](../../assets/runtime/households/Household_Waste_Vent_Power_003.glb) · [Actual master and R0](../../assets/qa/household_waste_vent_power_003_contact.jpg) · [Actual R1/R2](../../assets/qa/household_waste_vent_power_003_lods.jpg) · [State variants](../../assets/qa/household_waste_vent_power_003_states.jpg) · [Actual reverse sides](../../assets/qa/household_waste_vent_power_003_reverse.jpg) · [32px projection](../../assets/qa/household_waste_vent_power_003_projected_small.jpg) · [Preview icon atlas](../../assets/runtime/map_icons/Household_Waste_Vent_Power_003_map.png) · [Validation manifest](../../assets/qa/household_waste_vent_power_003_manifest.json).

60 actual static nodes, ten R0 unique, zero degenerates, 10 original masters. Optional [animation companion GLB](../../assets/runtime/households/Household_Waste_Vent_Motion_003.glb), [editable source](../../assets/blender/households/Household_Waste_Vent_Motion_003.blend), [actual playback report](../../assets/qa/household_waste_vent_motion_003_manifest.json), [motion poses](../../assets/qa/household_waste_vent_motion_003_poses.jpg). Six optional mesh nodes, three actual playable transform clips for HUT101 refuse lid, HUT108 compost lid, HUT130 fan. Same aggregate R0 triangle budgets. No extra primary count, physical gameplay, service binding or measured Android FPS.
