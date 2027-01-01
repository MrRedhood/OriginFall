# Domestic timber, cork and paper stock

All quantities are abstract game stock; no promise of real-world industrial instruction. Every action uses the original completed site, owned exact inputs, historical research gate and timed named workers. No powered machinery, insulation, heating, electricity or education bonus. Reference-only powered factories remain held.

- **Oak veneer**: oak_veneer, Oak Cutting Mill. Exact input to manual oak pressing stock.
- **Pine veneer**: pine_veneer, Pine Cutting Mill. Exact input to manual pine pressing stock.
- **Birch veneer**: birch_veneer, Birch Cutting Mill. Exact input to manual birch pressing stock.
- **Bamboo strip stock**: bamboo_strip_stock, Bamboo Cutting Mill. Exact input to manual bamboo pressing stock.
- **Bamboo panel stock**: bamboo_panel_stock, Bamboo Pressing Works. Finite produced trade stock. No automatic construction or insulation effect.
- **Cedar veneer**: cedar_veneer, Cedar Cutting Mill. Exact input to manual cedar pressing stock.
- **Teak veneer**: teak_veneer, Teak Cutting Mill. Exact input to manual teak pressing stock.
- **Willow strip stock**: willow_strip_stock, Willow Cutting Mill. Exact input to manual willow pressing stock.
- **Willow panel stock**: willow_panel_stock, Willow Pressing Works. Finite produced trade stock. No automatic construction or insulation effect.
- **Wood chip stock**: wood_chip_stock, Woodchip Production Workshop. Finite input to pulp and pellet production.
- **Wood pellet stock**: wood_pellet_stock, Wood Pellet Factory and species-specific biomass works. Finite produced trade stock; not an automatic citizen fuel or electrical source.
- **Sorted cork bark**: sorted_cork_bark, Cork Sorting Yard. Exact downstream cork processing.
- **Seasoned cork bark**: seasoned_cork_bark, Cork Drying House. Exact downstream cork processing.
- **Cork sheet stock**: cork_sheet_stock, Cork Cutting Mill. Exact downstream cork processing.
- **Cork panel stock**: cork_panel_stock, Cork Pressing Works. Finite produced trade stock; no automatic household insulation.
- **Paper pulp stock**: paper_pulp_stock, Pulp mill exterior. Input to paper sheet stock.
- **Paper sheet stock**: paper_sheet_stock, Paper mill exterior. Input to printed books or deliberate paper recovery.
- **Reclaimed paper pulp**: reclaimed_paper_pulp, Paper recycling mill exterior. Input to distinct recycled paper stock.
- **Recycled paper stock**: recycled_paper_stock, Paper recycling mill exterior. Input to printed books; distinct from virgin stock.
- **Ink stock**: ink_stock, Historical printworks exterior. Input to printed books.
- **Printed book stock**: printed_book_stock, Historical printworks exterior. Finite produced trade stock only. Does not yield research points or education effects.

## Exact paid recipes and roles

- domestic_cut_oak_panel_stock (BLD-000134, Industrial, wood.veneer_manual): {'oak_log': 8} → {'oak_veneer': 5}; elapsed 6, labor 6.
- domestic_press_oak_panel_stock (BLD-000481, Industrial, wood.panel_press_manual): {'oak_veneer': 5, 'pine_resin': 1, 'dry_firewood': 1} → {'plywood': 3}; elapsed 14, labor 10.
- domestic_convert_oak_pellet_stock (BLD-000491, Industrial, wood.biomass_manual): {'oak_log': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 5}; elapsed 12, labor 8.
- domestic_cut_pine_panel_stock (BLD-000134, Industrial, wood.veneer_manual): {'pine_log': 8} → {'pine_veneer': 5}; elapsed 6, labor 6.
- domestic_press_pine_panel_stock (BLD-000482, Industrial, wood.panel_press_manual): {'pine_veneer': 5, 'pine_resin': 1, 'dry_firewood': 1} → {'plywood': 3}; elapsed 14, labor 10.
- domestic_convert_pine_pellet_stock (BLD-000492, Industrial, wood.biomass_manual): {'pine_log': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 5}; elapsed 12, labor 8.
- domestic_cut_birch_panel_stock (BLD-000158, Industrial, wood.veneer_manual): {'birch_log': 8} → {'birch_veneer': 5}; elapsed 6, labor 6.
- domestic_press_birch_panel_stock (BLD-000483, Industrial, wood.panel_press_manual): {'birch_veneer': 5, 'pine_resin': 1, 'dry_firewood': 1} → {'plywood': 3}; elapsed 14, labor 10.
- domestic_convert_birch_pellet_stock (BLD-000493, Industrial, wood.biomass_manual): {'birch_log': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 5}; elapsed 12, labor 8.
- domestic_cut_bamboo_panel_stock (BLD-000133, Industrial, wood.veneer_manual): {'bamboo_culm': 8} → {'bamboo_strip_stock': 5}; elapsed 6, labor 6.
- domestic_press_bamboo_panel_stock (BLD-000484, Industrial, wood.panel_press_manual): {'bamboo_strip_stock': 5, 'pine_resin': 1, 'dry_firewood': 1} → {'bamboo_panel_stock': 3}; elapsed 14, labor 10.
- domestic_convert_bamboo_pellet_stock (BLD-000494, Industrial, wood.biomass_manual): {'bamboo_culm': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 5}; elapsed 12, labor 8.
- domestic_cut_cedar_panel_stock (BLD-000158, Industrial, wood.veneer_manual): {'cedar_log': 8} → {'cedar_veneer': 5}; elapsed 6, labor 6.
- domestic_press_cedar_panel_stock (BLD-000485, Industrial, wood.panel_press_manual): {'cedar_veneer': 5, 'pine_resin': 1, 'dry_firewood': 1} → {'plywood': 3}; elapsed 14, labor 10.
- domestic_convert_cedar_pellet_stock (BLD-000495, Industrial, wood.biomass_manual): {'cedar_log': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 5}; elapsed 12, labor 8.
- domestic_cut_teak_panel_stock (BLD-000158, Industrial, wood.veneer_manual): {'teak_log': 8} → {'teak_veneer': 5}; elapsed 6, labor 6.
- domestic_press_teak_panel_stock (BLD-000486, Industrial, wood.panel_press_manual): {'teak_veneer': 5, 'pine_resin': 1, 'dry_firewood': 1} → {'plywood': 3}; elapsed 14, labor 10.
- domestic_convert_teak_pellet_stock (BLD-000496, Industrial, wood.biomass_manual): {'teak_log': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 5}; elapsed 12, labor 8.
- domestic_cut_willow_panel_stock (BLD-000133, Industrial, wood.veneer_manual): {'willow_branch': 8} → {'willow_strip_stock': 5}; elapsed 6, labor 6.
- domestic_press_willow_panel_stock (BLD-000488, Industrial, wood.panel_press_manual): {'willow_strip_stock': 5, 'pine_resin': 1, 'dry_firewood': 1} → {'willow_panel_stock': 3}; elapsed 14, labor 10.
- domestic_convert_willow_pellet_stock (BLD-000498, Industrial, wood.biomass_manual): {'willow_branch': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 5}; elapsed 12, labor 8.
- domestic_chip_oak_logs (BLD-000147, Industrial, wood.chip_manual): {'oak_log': 8} → {'wood_chip_stock': 6}; elapsed 6, labor 6.
- domestic_chip_pine_logs (BLD-000147, Industrial, wood.chip_manual): {'pine_log': 8} → {'wood_chip_stock': 6}; elapsed 6, labor 6.
- domestic_pellet_chips (BLD-000148, Industrial, wood.biomass_manual): {'wood_chip_stock': 6, 'dry_firewood': 1} → {'wood_pellet_stock': 4}; elapsed 12, labor 8.
- domestic_sorted_cork_bark (BLD-000459, Industrial, wood.cork_sort): {'cork_bark': 6} → {'sorted_cork_bark': 5}; elapsed 4, labor 4.
- domestic_seasoned_cork_bark (BLD-000469, Industrial, wood.cork_season): {'sorted_cork_bark': 5} → {'seasoned_cork_bark': 4}; elapsed 48, labor 3.
- domestic_cork_sheet_stock (BLD-000479, Industrial, wood.cork_cut): {'seasoned_cork_bark': 4} → {'cork_sheet_stock': 3}; elapsed 6, labor 6.
- domestic_cork_panel_stock (BLD-000489, Industrial, wood.cork_press): {'cork_sheet_stock': 3, 'pine_resin': 1, 'dry_firewood': 1} → {'cork_panel_stock': 2}; elapsed 14, labor 10.
- domestic_convert_cork_pellet_stock (BLD-000499, Industrial, wood.biomass_manual): {'cork_bark': 8, 'dry_firewood': 1} → {'wood_pellet_stock': 4}; elapsed 12, labor 8.
- domestic_pulp_from_chips (BLD-006061, Industrial, paper.pulp_manual): {'wood_chip_stock': 6, 'river_freshwater': 3, 'dry_firewood': 1} → {'paper_pulp_stock': 5}; elapsed 12, labor 8.
- domestic_pulp_from_bamboo (BLD-006061, Industrial, paper.pulp_manual): {'bamboo_strip_stock': 6, 'river_freshwater': 3, 'dry_firewood': 1} → {'paper_pulp_stock': 5}; elapsed 12, labor 8.
- domestic_form_paper_sheet (BLD-006066, Industrial, paper.sheet_manual): {'paper_pulp_stock': 5, 'river_freshwater': 2, 'dry_firewood': 1} → {'paper_sheet_stock': 4}; elapsed 16, labor 8.
- domestic_recover_paper_pulp (BLD-006501, Modern, paper.recovery_manual): {'paper_sheet_stock': 6, 'river_freshwater': 3} → {'reclaimed_paper_pulp': 4}; elapsed 10, labor 8.
- domestic_form_recycled_paper (BLD-006501, Modern, paper.recovery_manual): {'reclaimed_paper_pulp': 4, 'river_freshwater': 2, 'dry_firewood': 1} → {'recycled_paper_stock': 3}; elapsed 16, labor 8.
- domestic_make_print_ink (BLD-006971, Industrial, paper.print_manual): {'charcoal': 3, 'river_freshwater': 2} → {'ink_stock': 3}; elapsed 6, labor 6.
- domestic_print_books_paper_sheet_stock (BLD-006971, Industrial, paper.print_manual): {'paper_sheet_stock': 3, 'ink_stock': 1, 'linen_cloth': 1} → {'printed_book_stock': 2}; elapsed 12, labor 8.
- domestic_print_books_recycled_paper_stock (BLD-006971, Modern, paper.print_manual): {'recycled_paper_stock': 3, 'ink_stock': 1, 'linen_cloth': 1} → {'printed_book_stock': 2}; elapsed 12, labor 8.

## Finished trade stock

No initial merchant stock, no buyback, no free import. Finished sale IDs and proposed bounded unit prices: {'plywood': 4, 'bamboo_panel_stock': 4, 'willow_panel_stock': 4, 'wood_pellet_stock': 2, 'cork_panel_stock': 4, 'printed_book_stock': 8}.
