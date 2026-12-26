# OriginFall — Yield Simulation Specification v0.1 (Planning Only)

## Definitions
- **Standing stock**: material physically available in a specific source instance.
- **Gross yield**: material removed from source before sorting/processing.
- **Recoverable yield**: material added to inventory after harvesting losses; cannot exceed standing stock.
- **Throughput**: quantity per worker-hour, machine-hour, or operation. **Do not confuse throughput with recovery fraction.**
- **Byproducts**: share one mass balance; do not count ore, concentrate, and tailings as independent new deposits.
- **Biological output**: animal-day, tree-harvest, hectare-season, patch-day etc. as applicable. Not all resources use kilograms.

## Harvest formula
`harvested = min(remaining_stock, baseline × method_factor × source_quality × season_factor × accessibility_factor × worker_skill_factor × weather_factor)`

For per-time output, multiply by elapsed production time. For animal yields, cap by physiological limits, reproductive status and welfare constraints. For crop yields, limit by field area, season and harvest window. For manufactured outputs, use recipe input stoichiometry and efficiency rather than the generic formula. A missing tool may mean the method is **unavailable**, not merely less efficient.

## Example factors (gameplay defaults, calibrate)
- Source quality: depleted 0.2–0.6; average 1.0; rich 1.1–1.5.
- Worker skill: novice 0.6; competent 1.0; expert 1.2.
- Accessibility: steep terrain 0.4–0.8; accessible terrain 1.0.
- Season: species and region specific, can be 0 during dormancy.
- Weather: 0.4–1.0 for hazardous or disruptive weather.
- Technology: tools change recovery, throughput, and feasibility separately.

## Equipment tiers
1. No tools: hand collection only; no mining solid bedrock, no powered processing.
2. Primitive tools: stone tools, baskets, bone implements, simple traps and hand digging.
3. Improved hand tools: iron/steel implements, carts, nets, saws, simple irrigation.
4. Industrial tools: mechanized harvesting, pumps, crushers, powered mills.
5. Advanced tools: precision extraction, automation, sensors, controlled-environment production.

## Example physically constrained scenarios
| Source and output | No tools | Primitive | Improved hand | Industrial | Advanced | Unit and source |
|---|---:|---:|---:|---:|---:|---|
| Mature oak usable wood | 0–15 | 40–90 | 180–260 | 260–330 | 300–360 | kg/tree with 360 kg potential |
| Wild berries | 0.3 | 0.8 | 1.5 | 2.5 | 3.0 | kg/worker-hour in productive season |
| River fish | 0.05 | 0.5 | 1.5 | 5 | 8 | kg/worker-hour, healthy fishery |
| Wheat grain | 0.15 | 0.5 | 0.9 | 1.2 | 1.5 | tonne/hectare-season, illustrative |
| River clay | 5 | 15 | 30 | 250 | 400 | kg/worker-hour at accessible bank |
| Hard-rock iron ore | 0 | 5 | 25 | 500 | 900 | kg/worker-hour, highly simplified |
| Cow milk | 0 | 2 | 3 | 4 | 5 | L/lactating-animal-day, breed-specific |

**These are balancing examples only**; the same physical source cannot give unlimited yield. Industrial tools frequently increase collection speed more than total material available. Fishery and forest recovery must be limited by ecosystem regeneration. Some no-tool scenarios are impossible or unsafe. Source quality and ore grade are separate from collection speed.

## Ore mass balance example
For 1,000 kg run-of-mine ore containing 2% recoverable metal-bearing material: 20 kg is theoretical contained target material; a plant with 80% recovery captures 16 kg target material in concentrate (plus gangue). Tailings retain the remainder. Never interpret a generic `600 kg concentrate per tonne` placeholder as a universal geological truth.

## Implementation guidance for Dot
- The CSV is a **planning sheet**, not directly executable Godot data.
- Each source entity must track stock, maximum stock, regeneration, source quality, location, extraction method and tool gates.
- Each resource must have stable ID, unit, yield profile, source type, processing recipe, and constraints.
- Add output quality and spoilage for perishables; disease, animal welfare and habitat constraints for biological products.
- For distant settlements aggregate yields per simulated day; for nearby operations show worker actions and stock changes.
- Log mass-balance checks, save/load determinism, no-negative-stock invariants, seasonal zero yields, equipment restrictions and nonrenewable depletion.
- Review the generated yield rows **manually**: profile inference from names is approximate and many early catalog entries are processed goods, which require recipes instead of harvesting.
