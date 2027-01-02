# Local renewable grid capacity planner

This is independent OriginFall V2 capacity planning, not a physical electricity meter or a production-power authority. No extra asset, fuel, battery, currency, saved receipt or electricity stock is created. Existing powered recipes are not retroactively blocked.

## Exact participants

- BLD-000718 Solar Generation House: modern exact exterior, up to 12 abstract energy units/game day.
- BLD-000748 Solar Distribution Substation and PBL-000181 Grid substation and transformer yard: modern exact exteriors, 16-unit throughput each.
- BLD-000139 Electric Sawmill: 8-unit modeled demand.
- BLD-000159 Plywood and Veneer Factory: 10-unit modeled demand.
- BLD-000928 Electricity Applied Research Laboratory: 5-unit modeled demand.

A site contributes only when the real construction is complete, structurally operational, and current purchased research and all definition technologies are present. Generator capacity uses sampled humidity, precipitation, storm and snow; missing weather gives zero. This deliberately uses game units, not measured watts, irradiance or engineering energy yield. Generic Wind Generation House has no verified modern turbine definition and is excluded, as are unverified fuel, nuclear, geothermal and battery pathways.

## Bounded network

A selected physical site surveys at most 32 exact registered buildings in a 1 km radius. Oversized neighborhoods fail closed rather than silently omitting a possible node. Solar-to-relay link range 250 m; relay-to-relay 200 m; relay-to-load 120 m. Every relay is split into input/output with 16-unit capacity. Relay edges have bounded 12-unit capacity. Integer residual network allocation conserves all units: total source used equals total assigned demand; generation minus allocation is unused, demand minus allocation shortfall. Stable ID sorting and deterministic BFS give the same allocation for the same paid city and weather. A local result does not assert an offscreen or citywide grid.

Integration: city_renewable_grid.gd exposes view(session, point, day), read(world, construction, selected_id, day, techs) and caption(result). Both inspection paths are read-only; view requires a synchronized day and chooses an actual nearby structure. Existing source/definition/playability policies remain authoritative. The planner's label explicitly states that no recipes or buildings receive actual power. The diagnostic grid itself does not authorize production. Actual approved powered recipes use the separate commissioned owner described below.

## Verification

Run Godot headless with script res://game/tests/verify_city_renewable_grid.gd from world_generation.

The test uses the exact ordinary V2 catalog and current research families, real construction and material-consumption authority (explicit controlled fixture supplies/weather), two paid generator buildings, a paid transformer and four paid loads. It checks 24 potential / 26 requested / 16 allocated / 8 unused / 10 shortage; storms reduce generation and allocation to 4; isolated demand stays unserved; repair disconnects the maintained relay; exact save reconstruction and repeated query mutate neither stock nor construction. This is host-model evidence, not physical Android performance measurement or verified power-gated industrial operation.


## Separate paid feeder: select a sawmill or plywood press

The real independent settlement has a single lifetime commissioned solar
feeder, selected in the ordinary transformer inspector. Complete the original
research-gated solar house, transformer and desired powered facility. Choose
the sawmill or plywood feeder review explicitly. The exact three paid
endpoints, source-to-transformer (<=250m) and transformer-to-load (<=120m)
length-priced cable bill, eight solar cells, two transformer cores and one
imported electric motor are required. The original merchant lot contains
only one motor, so the alternatives are mutually exclusive, not an additional
lot or multiple load network.

The same daily weather, finite charge reserve (8 units), charge limit (4),
throughput, named worker and maintenance owner govern both types. The original
sawmill admits three witnessed log recipes at 8 delivered game energy units.
The plywood press admits only the existing Industrial plywood_panel recipe:
six oak planks and six pine planks are reserved, one full 10-unit powered
shift supplies the required five elapsed and eight crew-hours, ten plywood
is produced once (two forestry-product units lost). The required planks can
already be manufactured at the paid manual sawing workshop. Insufficient
power or named work gives no production progress. A completed but unrelated
shell receives no electricity. Energy conservation is exact and no electrical
stock or device-level engineering power is implied.

Old saved sawmill feeder schemas 1/2 retain their exact route, receipt digest,
historical weather/energy/work replay and maintenance semantics. A press
requires an explicit load_type equal to the exact original factory definition
in its schema3/4 route and paid receipt digest, checked again against the
actual station and permitted recipe during restore. The one-motor merchant
history and all older stock/trade formats remain unchanged. A forged legacy
shape, load type, job location, duty or maintenance record cannot authorize
new output. Current scope is one lifetime route; wider multi-load distribution,
lab instrumentation, other powered processes and actual citywide electricity
remain unimplemented.
