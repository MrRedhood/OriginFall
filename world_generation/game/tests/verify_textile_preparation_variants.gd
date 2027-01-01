extends "res://game/tests/verify_manual_workshop_variants.gd"
## Every exact preparation, spinning and weaving site with real paid
## construction, actual named labor, stock escrow and historical save proof.
func variant_ids()->Array:return TextileVariants.ROWS.keys().filter(func(id):return not str(TextileVariants.ROWS[id][8][0]).begins_with("domestic_bark_dye_") and not str(TextileVariants.ROWS[id][8][0]).begins_with("domestic_finish_") and id!="PBL-000091")
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "TEXTILE_PREPARATION_VARIANTS_QA"
func build_workers()->int:return 1
func build_deadline()->int:return 190
