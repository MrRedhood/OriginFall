extends "res://game/tests/verify_manual_workshop_variants.gd"
## Independent real settlement verifies every exact industrial variant in
## the source-backed lane without overloading the earlier historical suite.
func variant_ids()->Array:return IndustrialVariants.ROWS.keys()
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "INDUSTRIAL_MANUAL_VARIANTS_QA"
