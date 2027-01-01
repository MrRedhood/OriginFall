extends "res://game/tests/verify_manual_workshop_variants.gd"
## Actual dyeing, finishing and woven rug output roles. Every exact input
## and output is conserved in the existing production owner.
func variant_ids()->Array:return TextileVariants.ROWS.keys().filter(func(id):return str(TextileVariants.ROWS[id][8][0]).begins_with("domestic_bark_dye_") or str(TextileVariants.ROWS[id][8][0]).begins_with("domestic_finish_") or id=="PBL-000091")
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "TEXTILE_FINISHING_VARIANTS_QA"
func build_workers()->int:return 1
func build_deadline()->int:return 190
