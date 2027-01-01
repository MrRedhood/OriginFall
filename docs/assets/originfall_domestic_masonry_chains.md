# Domestic masonry, concrete, glass and wire stock

All figures represent abstract game stock and exact elapsed named-work receipts, not real-life engineering/process instructions. Historical artwork and paid construction bills unchanged. No powered, thermal, sewage, pipeline or structural service automatically granted. Existing exact inputs retained; finished specialty stocks may be sold only as real produced units.

- **Prepared fired clay** (prepared_fired_clay): Fired Clay Clay Preparation Yard; Optional named clay preparation for lower paid fuel use at village kiln; requires water and extra labor.
- **Prepared terracotta clay** (prepared_terracotta_clay): Terracotta Clay Preparation Yard; Optional named clay preparation for lower paid fuel use at village kiln; requires water and extra labor.
- **Prepared stoneware clay** (prepared_stoneware_clay): Stoneware Clay Preparation Yard; Exact downstream stoneware fired stock.
- **Stoneware brick stock** (stoneware_brick_stock): Stoneware Brickworks; Finite produced trade stock; no automatic replacement of existing construction bills.
- **Stoneware tile stock** (stoneware_tile_stock): Stoneware Tile Workshop; Finite produced trade stock; no automatic replacement of existing construction bills.
- **Prepared porcelain clay** (prepared_porcelain_clay): Porcelain Clay Preparation Yard; Exact downstream porcelain fired stock.
- **Porcelain brick stock** (porcelain_brick_stock): Porcelain Brickworks; Finite produced trade stock; no automatic replacement of existing construction bills.
- **Porcelain tile stock** (porcelain_tile_stock): Porcelain Tile Workshop; Finite produced trade stock; no automatic replacement of existing construction bills.
- **Prepared refractory clay** (prepared_refractory_clay): Refractory Clay Clay Preparation Yard; Exact downstream refractory fired stock.
- **Refractory brick stock** (refractory_brick_stock): Refractory Brickworks; Finite produced trade stock; no automatic replacement of existing construction bills.
- **Refractory tile stock** (refractory_tile_stock): Refractory Tile Workshop; Finite produced trade stock; no automatic replacement of existing construction bills.
- **Lime clay mix stock** (lime_clay_mix_stock): Lime Clay Preparation Yard; Exact downstream lime masonry brick and tile batch.
- **Lime stabilized brick stock** (lime_stabilized_brick_stock): Lime Brickworks; Finite produced trade stock only, no automatic construction bill substitution.
- **Lime stabilized tile stock** (lime_stabilized_tile_stock): Lime Tile Workshop; Finite produced trade stock only, no automatic construction bill substitution.
- **Sorted gypsum rock** (sorted_gypsum_rock): Gypsum Clay Preparation Yard; Input to gypsum plaster stock.
- **Gypsum plaster stock** (gypsum_plaster_stock): Gypsum Kiln Complex; Input to gypsum block, tile and panel stock.
- **Gypsum block stock** (gypsum_block_stock): Gypsum Brickworks; Finite produced trade stock; gypsum blocks also used to prepare wall-panel stock.
- **Gypsum tile stock** (gypsum_tile_stock): Gypsum Tile Workshop; Finite produced trade stock; gypsum blocks also used to prepare wall-panel stock.
- **Gypsum wall panel stock** (gypsum_wall_panel_stock): Gypsum Masonry Works; Finite produced trade stock only; no automatic wall or insulation service.
- **Graded concrete aggregate** (graded_concrete_aggregate): Concrete Clay Preparation Yard; Input to owned aggregate concrete mix.
- **Cement clinker stock** (cement_clinker_stock): Concrete Kiln Complex; Input to portable cement grinding stock.
- **Reclaimed concrete aggregate** (reclaimed_concrete_aggregate): Concrete recycling plant; Input to finite reclaimed concrete mix.
- **Concrete brick stock** (concrete_brick_stock): Concrete Brickworks; Finite produced trade stock; bricks/tiles can be deliberately recovered. No actual pipeline or automatic structural service.
- **Concrete tile stock** (concrete_tile_stock): Concrete Tile Workshop; Finite produced trade stock; bricks/tiles can be deliberately recovered. No actual pipeline or automatic structural service.
- **Concrete pipe stock** (concrete_pipe_stock): Concrete pipe factory; Finite produced trade stock; bricks/tiles can be deliberately recovered. No actual pipeline or automatic structural service.
- **Glass bottle stock** (glass_bottle_stock): Glass bottle and container factory; Finite produced trade stock; deliberate glass recovery also available.
- **Reclaimed glass cullet** (reclaimed_glass_cullet): Glass recycling yard exterior; Exact downstream bottle stock remelting, not free waste.
- **Adobe tile stock** (adobe_tile_stock): Adobe Tile Workshop; Finite produced unfired clay trade stock; not weatherproof roof tile.

- **Recycled concrete component stock** (recycled_concrete_component_stock): Concrete Masonry Works; Finished produced-only trade stock; deliberately separate from virgin material to avoid recirculating the original recovered source.

- **Recycled glass bottle stock** (recycled_glass_bottle_stock): Glass bottle and container factory; Finished produced-only trade stock; deliberately separate from virgin material to avoid recirculating the original recovered source.

## New exact recipes
- domestic_prepare_fired_clay (BLD-000252, Neolithic, ceramic.prepared_clay): {'alluvial_clay': 10, 'river_freshwater': 2} → {'prepared_fired_clay': 9}; 6 elapsed, 4 labor.
- domestic_fire_prepared_fired_brick (BLD-000040, Neolithic, ceramic.prepared_clay): {'prepared_fired_clay': 9, 'dry_firewood': 1} → {'fired_brick': 8}; 12 elapsed, 5 labor.
- domestic_prepare_terracotta_clay (BLD-000253, Neolithic, ceramic.prepared_clay): {'alluvial_clay': 10, 'river_freshwater': 2} → {'prepared_terracotta_clay': 9}; 6 elapsed, 4 labor.
- domestic_fire_prepared_terracotta_brick (BLD-000040, Neolithic, ceramic.prepared_clay): {'prepared_terracotta_clay': 9, 'dry_firewood': 1} → {'fired_brick': 8}; 12 elapsed, 5 labor.
- domestic_fire_prepared_terracotta_roof_tile (BLD-000040, Neolithic, ceramic.prepared_clay): {'prepared_terracotta_clay': 9, 'dry_firewood': 1} → {'roof_tile': 8}; 12 elapsed, 5 labor.
- domestic_prepare_stoneware_clay (BLD-000254, Classical, ceramic.stoneware_prepare): {'ball_clay': 8, 'river_freshwater': 2} → {'prepared_stoneware_clay': 7}; 8 elapsed, 6 labor.
- domestic_fire_stoneware_brick (BLD-000264, Classical, ceramic.stoneware_fire): {'prepared_stoneware_clay': 7, 'dry_firewood': 3} → {'stoneware_brick_stock': 5}; 20 elapsed, 10 labor.
- domestic_fire_stoneware_tile (BLD-000264, Classical, ceramic.stoneware_fire): {'prepared_stoneware_clay': 7, 'dry_firewood': 3} → {'stoneware_tile_stock': 5}; 20 elapsed, 10 labor.
- domestic_prepare_porcelain_clay (BLD-000255, Classical, ceramic.porcelain_prepare): {'kaolin_clay': 8, 'river_freshwater': 2} → {'prepared_porcelain_clay': 7}; 8 elapsed, 6 labor.
- domestic_fire_porcelain_brick (BLD-000265, Classical, ceramic.porcelain_fire): {'prepared_porcelain_clay': 7, 'dry_firewood': 3} → {'porcelain_brick_stock': 5}; 20 elapsed, 10 labor.
- domestic_fire_porcelain_tile (BLD-000265, Classical, ceramic.porcelain_fire): {'prepared_porcelain_clay': 7, 'dry_firewood': 3} → {'porcelain_tile_stock': 5}; 20 elapsed, 10 labor.
- domestic_prepare_refractory_clay (BLD-000256, Iron Age, ceramic.refractory_prepare): {'fireclay': 8, 'river_freshwater': 2} → {'prepared_refractory_clay': 7}; 8 elapsed, 6 labor.
- domestic_fire_refractory_brick (BLD-000266, Iron Age, ceramic.refractory_fire): {'prepared_refractory_clay': 7, 'dry_firewood': 3} → {'refractory_brick_stock': 5}; 20 elapsed, 10 labor.
- domestic_fire_refractory_tile (BLD-000266, Iron Age, ceramic.refractory_fire): {'prepared_refractory_clay': 7, 'dry_firewood': 3} → {'refractory_tile_stock': 5}; 20 elapsed, 10 labor.
- domestic_prepare_lime_clay_mix (BLD-000257, Classical, masonry.lime_stabilized): {'slaked_lime': 3, 'alluvial_clay': 7, 'river_freshwater': 2} → {'lime_clay_mix_stock': 9}; 8 elapsed, 6 labor.
- domestic_cure_lime_brick (BLD-000277, Classical, masonry.lime_stabilized): {'lime_clay_mix_stock': 9} → {'lime_stabilized_brick_stock': 7}; 48 elapsed, 8 labor.
- domestic_cure_lime_tile (BLD-000287, Classical, masonry.lime_stabilized): {'lime_clay_mix_stock': 9} → {'lime_stabilized_tile_stock': 7}; 48 elapsed, 8 labor.
- domestic_grade_gypsum_rock (BLD-000258, Classical, masonry.gypsum_prepare): {'gypsum_rock': 8} → {'sorted_gypsum_rock': 6}; 6 elapsed, 6 labor.
- domestic_fire_gypsum_plaster (BLD-000268, Classical, masonry.gypsum_plaster): {'sorted_gypsum_rock': 6, 'dry_firewood': 2} → {'gypsum_plaster_stock': 4}; 12 elapsed, 7 labor.
- domestic_form_gypsum_block (BLD-000278, Classical, masonry.gypsum_cast): {'gypsum_plaster_stock': 4, 'river_freshwater': 2} → {'gypsum_block_stock': 4}; 24 elapsed, 8 labor.
- domestic_form_gypsum_tile (BLD-000288, Classical, masonry.gypsum_cast): {'gypsum_plaster_stock': 4, 'river_freshwater': 2} → {'gypsum_tile_stock': 4}; 24 elapsed, 8 labor.
- domestic_form_gypsum_wall_panel (BLD-000298, Classical, masonry.gypsum_panel): {'gypsum_block_stock': 4, 'gypsum_plaster_stock': 2, 'river_freshwater': 1} → {'gypsum_wall_panel_stock': 3}; 16 elapsed, 8 labor.
- domestic_grade_concrete_aggregate (BLD-000259, Modern, masonry.aggregate_grade): {'river_sand': 6, 'river_gravel': 8} → {'graded_concrete_aggregate': 12}; 8 elapsed, 6 labor.
- domestic_fire_cement_clinker (BLD-000269, Modern, masonry.clinker_stock): {'limestone': 12, 'alluvial_clay': 8, 'charcoal': 4, 'fireclay': 1} → {'cement_clinker_stock': 10}; 24 elapsed, 12 labor.
- domestic_grind_cement_clinker (BLD-005771, Modern, masonry.cement_grind): {'cement_clinker_stock': 8} → {'portland_cement': 7}; 8 elapsed, 8 labor.
- domestic_mix_graded_concrete (BLD-000299, Modern, masonry.aggregate_grade): {'portland_cement': 4, 'graded_concrete_aggregate': 12, 'river_freshwater': 2} → {'concrete_mix': 16}; 8 elapsed, 8 labor.
- domestic_mix_reclaimed_concrete (BLD-000299, Modern, masonry.concrete_recovery): {'portland_cement': 4, 'reclaimed_concrete_aggregate': 10, 'river_sand': 3, 'river_freshwater': 2} → {'recycled_concrete_component_stock': 16}; 10 elapsed, 9 labor.
- domestic_form_concrete_brick (BLD-000279, Modern, masonry.concrete_shape): {'concrete_mix': 8} → {'concrete_brick_stock': 6}; 24 elapsed, 8 labor.
- domestic_form_concrete_tile (BLD-000289, Modern, masonry.concrete_shape): {'concrete_mix': 8} → {'concrete_tile_stock': 6}; 24 elapsed, 8 labor.
- domestic_form_concrete_pipe (BLD-005786, Modern, masonry.concrete_shape): {'concrete_mix': 8} → {'concrete_pipe_stock': 6}; 24 elapsed, 8 labor.
- domestic_recover_concrete_brick (BLD-005796, Modern, masonry.concrete_recovery): {'concrete_brick_stock': 6} → {'reclaimed_concrete_aggregate': 4}; 8 elapsed, 8 labor.
- domestic_recover_concrete_tile (BLD-005796, Modern, masonry.concrete_recovery): {'concrete_tile_stock': 6} → {'reclaimed_concrete_aggregate': 4}; 8 elapsed, 8 labor.
- domestic_form_glass_bottles (PBL-000154, Industrial, material.glass_container): {'river_sand': 6, 'quicklime': 2, 'wood_ash_potash': 2, 'charcoal': 3, 'fireclay': 2} → {'glass_bottle_stock': 4}; 24 elapsed, 16 labor.
- domestic_form_recovered_glass_bottles (PBL-000154, Modern, material.glass_recovery): {'reclaimed_glass_cullet': 5, 'charcoal': 2} → {'recycled_glass_bottle_stock': 3}; 20 elapsed, 12 labor.
- domestic_recover_glass_bottles (BLD-006496, Modern, material.glass_recovery): {'glass_bottle_stock': 6} → {'reclaimed_glass_cullet': 4}; 8 elapsed, 6 labor.
- domestic_recover_glass_panes (BLD-006496, Modern, material.glass_recovery): {'glass_pane': 6} → {'reclaimed_glass_cullet': 4}; 8 elapsed, 6 labor.
- domestic_cure_adobe_tile (BLD-000281, Neolithic, masonry.adobe_tile): {'adobe_mix': 8} → {'adobe_tile_stock': 6}; 36 elapsed, 6 labor.

## Existing paid recipes at genuine original sites
- BLD-000298: ['domestic_form_gypsum_wall_panel']. Actual paid manual panel material from owned gypsum block/plaster and water. No industrial equipment, heat network or automatic wall effect.
- BLD-000299: ['concrete', 'reinforced_concrete_beam', 'domestic_mix_graded_concrete', 'domestic_mix_reclaimed_concrete']. Manual finite concrete mixing and reinforced section stock using actual owned cement, aggregates, water and steel. No powered batch plant, machine/conveyor, utility supply or automatic structure.
- BLD-000241: ['copper_wire']. Manual exact existing wire stock from owned refined copper and named labor. No automated metal-finishing utilities or waste service.

## Finished sale-only stock
{'stoneware_brick_stock': 3, 'stoneware_tile_stock': 3, 'porcelain_brick_stock': 5, 'porcelain_tile_stock': 5, 'refractory_brick_stock': 3, 'refractory_tile_stock': 3, 'lime_stabilized_brick_stock': 3, 'lime_stabilized_tile_stock': 3, 'gypsum_block_stock': 3, 'gypsum_tile_stock': 3, 'gypsum_wall_panel_stock': 4, 'concrete_brick_stock': 3, 'concrete_tile_stock': 3, 'concrete_pipe_stock': 4, 'glass_bottle_stock': 4, 'adobe_tile_stock': 2, 'recycled_concrete_component_stock': 2, 'recycled_glass_bottle_stock': 4}
No merchant starting stock or buyback.

Reclaimed outputs remain distinct sale stock (recycled_concrete_component_stock, recycled_glass_bottle_stock), cannot be put back into the virgin-material recovery input. The stock dependency graph stays acyclic, with no weakened catalog guard.
