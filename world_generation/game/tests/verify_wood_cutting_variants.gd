extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return ["BLD-000471", "BLD-000472", "BLD-000473", "BLD-000474", "BLD-000475", "BLD-000476", "BLD-000478", "BLD-000481", "BLD-000482", "BLD-000483", "BLD-000484", "BLD-000485", "BLD-000486", "BLD-000488", "BLD-000160"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "WOOD_CUTTING_PRESS_QA"
func build_workers()->int:return 1
func build_deadline()->int:return 190
