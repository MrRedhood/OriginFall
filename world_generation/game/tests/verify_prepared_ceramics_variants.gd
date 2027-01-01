extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return ["BLD-000252", "BLD-000253", "BLD-000254", "BLD-000264", "BLD-000274", "BLD-000284", "BLD-000294", "BLD-000255", "BLD-000265", "BLD-000275", "BLD-000285", "BLD-000295", "BLD-000256", "BLD-000266", "BLD-000276", "BLD-000286", "BLD-000296"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "PREPARED_CERAMICS_QA"
func build_workers()->int:return 1
func test_era()->String:return "Modern"
func era_day()->int:return 210
func build_deadline()->int:return 265
