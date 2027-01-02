extends RefCounted
## Exact original paid plant-processing sites using existing named batch
## recipes and real finite inputs. No new assets, recipes, stock, powered
## equipment, habitat grant, automatic harvest or preservation effect.
const ROWS:={
	"BLD-001662":["Grassland Seeds Plant Sorting Shelter","Neolithic",10,8,"hall","family_1_industry","BLD-000075","Grassland grain sorter",["foodlane2_clean_barley","foodlane2_clean_maize","foodlane2_clean_millet","foodlane2_clean_buckwheat"],"Manual sorting and cleaning of actual owned barley, maize, millet or buckwheat grain using the exact existing paid batches. Produces finite cleaned edible grain, not additional planting seeds, automatic harvest or milling."],
	"BLD-001668":["Savanna Tubers Plant Sorting Shelter","Neolithic",10,8,"hall","family_1_industry","BLD-000075","Cassava root sorting worker",["foodlane2_clean_cassava"],"Manual cleaning and sorting of owned cassava roots, yielding exact cleaned root and peel stocks through the existing paid recipe. No underground harvest, new planting material, tropical growth bonus or starch manufacture."],
	"BLD-001774":["Cork Bark Bark Preparation Shed","Neolithic",5,4,"stall","family_1_industry","BLD-000459","Cork bark preparation worker",["domestic_sorted_cork_bark"],"Manual sorting of owned raw cork bark into prepared sorted bark through the exact existing recipe after its required Industrial research and era. No tree tapping, felling, insulation manufacture or automatic materials."],
	"BLD-001784":["Cork Bark Wild Product Drying Hut","Neolithic",5,4,"stall","family_1_industry","BLD-000469","Cork bark seasoning worker",["domestic_seasoned_cork_bark"],"Timed manual seasoning of existing owned sorted cork bark through the unchanged recipe after its required Industrial research and era. No accelerated drying, passive resource creation or panel manufacture."],
	"BLD-000487":["Palm Pressing Works","Neolithic",10,8,"hall","family_1_industry","BLD-000076","Palm oil pressing worker",["press_owned_oil_palm_fruit"],"Manual oil-palm fruit pressing uses owned fruit, fresh river water and dry firewood, exact existing recipe and elapsed named work. Bronze Age oil research and required era apply. No palm timber pressing, electricity, automatic crop harvest or refining bonus."]
}
# The grain/cassava/cork recipes already have exact immutable signatures in
# FoodProcessing and WoodVariants. This palm signature is the existing
# catalog recipe, pinned explicitly rather than admitting an entire station.
const SPECS:={
	"press_owned_oil_palm_fruit":{"id":"press_owned_oil_palm_fruit","inputs":{"oil_palm_fruit":10.0,"river_freshwater":2.0,"dry_firewood":1.0},"outputs":{"palm_oil":3.0},"loss_units":10.0,"era":"Bronze Age","tech":"food.oil","workstation":"BLD-000076","min_hours":5.0,"labor_hours":5.0,"max_workers":2.0}
}
