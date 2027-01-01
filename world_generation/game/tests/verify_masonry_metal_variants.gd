extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return Variants.MasonryMetal.ROWS.keys()
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "MASONRY_METAL_VARIANTS_QA"
func build_workers()->int:return 1
func test_era()->String:return "Modern"
func era_day()->int:return 210
func build_deadline()->int:return 255
