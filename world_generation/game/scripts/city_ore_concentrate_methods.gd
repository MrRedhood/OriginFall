extends RefCounted
## Exact finite owned concentrate stock methods. No automatic manufacture,
## no powered equipment or real-world chemical process. All values are abstract game stock.
const SPECS:={
	"domestic_refine_chalcopyrite_concentrate":{"id":"domestic_refine_chalcopyrite_concentrate","inputs":{"chalcopyrite_concentrate":6.0,"charcoal":3.0,"fireclay":1.0},"outputs":{"refined_copper":4.0},"loss_units":6.0,"era":"Industrial","tech":"metal.refine_chalcopyrite_concentrate","workstation":"BLD-000211","min_hours":18.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_bornite_concentrate":{"id":"domestic_refine_bornite_concentrate","inputs":{"bornite_concentrate":6.0,"charcoal":3.0,"fireclay":1.0},"outputs":{"refined_copper":4.0},"loss_units":6.0,"era":"Industrial","tech":"metal.refine_bornite_concentrate","workstation":"BLD-000211","min_hours":18.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_chalcocite_concentrate":{"id":"domestic_refine_chalcocite_concentrate","inputs":{"chalcocite_concentrate":6.0,"charcoal":3.0,"fireclay":1.0},"outputs":{"refined_copper":4.0},"loss_units":6.0,"era":"Industrial","tech":"metal.refine_chalcocite_concentrate","workstation":"BLD-000211","min_hours":18.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_malachite_concentrate":{"id":"domestic_refine_malachite_concentrate","inputs":{"malachite_concentrate":6.0,"charcoal":3.0,"fireclay":1.0},"outputs":{"refined_copper":4.0},"loss_units":6.0,"era":"Industrial","tech":"metal.refine_malachite_concentrate","workstation":"BLD-000211","min_hours":18.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_azurite_concentrate":{"id":"domestic_refine_azurite_concentrate","inputs":{"azurite_concentrate":6.0,"charcoal":3.0,"fireclay":1.0},"outputs":{"refined_copper":4.0},"loss_units":6.0,"era":"Industrial","tech":"metal.refine_azurite_concentrate","workstation":"BLD-000211","min_hours":18.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_magnetite_concentrate":{"id":"domestic_refine_magnetite_concentrate","inputs":{"magnetite_concentrate":6.0,"charcoal":4.0,"fireclay":1.0},"outputs":{"wrought_iron":4.0},"loss_units":7.0,"era":"Industrial","tech":"metal.refine_magnetite_concentrate","workstation":"BLD-930004","min_hours":20.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_hematite_concentrate":{"id":"domestic_refine_hematite_concentrate","inputs":{"hematite_concentrate":6.0,"charcoal":4.0,"fireclay":1.0},"outputs":{"wrought_iron":4.0},"loss_units":7.0,"era":"Industrial","tech":"metal.refine_hematite_concentrate","workstation":"BLD-930004","min_hours":20.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_goethite_concentrate":{"id":"domestic_refine_goethite_concentrate","inputs":{"goethite_concentrate":6.0,"charcoal":4.0,"fireclay":1.0},"outputs":{"wrought_iron":4.0},"loss_units":7.0,"era":"Industrial","tech":"metal.refine_goethite_concentrate","workstation":"BLD-930004","min_hours":20.0,"labor_hours":12.0,"max_workers":2.0},
	"domestic_refine_cassiterite_concentrate":{"id":"domestic_refine_cassiterite_concentrate","inputs":{"cassiterite_concentrate":6.0,"charcoal":3.0,"fireclay":1.0},"outputs":{"tin_ingot":3.0},"loss_units":7.0,"era":"Industrial","tech":"metal.refine_cassiterite_concentrate","workstation":"BLD-000212","min_hours":18.0,"labor_hours":11.0,"max_workers":2.0},
	"domestic_refine_gypsum_concentrate":{"id":"domestic_refine_gypsum_concentrate","inputs":{"gypsum_concentrate":6.0,"dry_firewood":2.0},"outputs":{"gypsum_plaster_stock":4.0},"loss_units":4.0,"era":"Industrial","tech":"masonry.gypsum_concentrate_plaster","workstation":"BLD-000268","min_hours":12.0,"labor_hours":7.0,"max_workers":2.0},
	"domestic_refine_kaolinite_concentrate":{"id":"domestic_refine_kaolinite_concentrate","inputs":{"kaolinite_concentrate":6.0,"river_freshwater":2.0},"outputs":{"prepared_porcelain_clay":5.0},"loss_units":3.0,"era":"Industrial","tech":"ceramic.kaolinite_concentrate_prepare","workstation":"BLD-000255","min_hours":8.0,"labor_hours":6.0,"max_workers":2.0}
}
const EXTRA_RECIPES:={
	"BLD-000201":["domestic_refine_chalcopyrite_concentrate","domestic_refine_bornite_concentrate","domestic_refine_chalcocite_concentrate","domestic_refine_malachite_concentrate","domestic_refine_azurite_concentrate"],
	"BLD-000211":["domestic_refine_chalcopyrite_concentrate","domestic_refine_bornite_concentrate","domestic_refine_chalcocite_concentrate","domestic_refine_malachite_concentrate","domestic_refine_azurite_concentrate"],
	"BLD-000204":["domestic_refine_magnetite_concentrate","domestic_refine_hematite_concentrate","domestic_refine_goethite_concentrate"],
	"BLD-000202":["domestic_refine_cassiterite_concentrate"],
	"BLD-000212":["domestic_refine_cassiterite_concentrate"],
	"BLD-000268":["domestic_refine_gypsum_concentrate"],
	"BLD-000255":["domestic_refine_kaolinite_concentrate"]
}
const NOTES:={
	"BLD-000201":" Also accepts exact owned sorted copper ore concentrates through separately researched paid Industrial stock methods; no powered or chemical process claim.",
	"BLD-000211":" Also accepts exact owned sorted copper ore concentrates through separately researched paid Industrial stock methods; no powered or chemical process claim.",
	"BLD-000204":" Also accepts actual sorted iron ore concentrates through separately researched paid Industrial bloomery stock methods; no pig iron or powered factory.",
	"BLD-000202":" Also accepts exact owned cassiterite concentrate through the separately researched paid Industrial stock method.",
	"BLD-000212":" Also accepts exact owned cassiterite concentrate through the separately researched paid Industrial stock method.",
	"BLD-000268":" Also accepts exact owned sorted gypsum concentrate for the separately researched paid plaster stock method.",
	"BLD-000255":" Also accepts exact owned sorted kaolinite concentrate for the separately researched paid porcelain-clay preparation method."
}
