# V1 CI shared picker type repair

Original issue from V1 CI run53047052400 job164260109295. Actual existing game/tests/verify_city_orchard_textile_visual_links.gd locally reproduced BOTH diagnostics while its assertions still reported84/0:
- Invalid operands String and Dictionary in operator != at OriginFallRecipeBookPanel._sync_resource_links line487, then _resource_details line529, _selected line430, select_reference line555, open_resource_reference line575, _request_resource_link line511. An asset-mode stock link uses String metadata; resource-mode actual route uses Dictionary.
- Invalid operands Dictionary and String in operator == at _sync_resource_links line486, _resource_details line529, refresh_live_readiness line628, orchard test line71. Aborted initial comparison left old String in picker.

Narrow typed repair: only compare prior route if it is a Dictionary; only compare retained item with route Dictionary after verifying it is Dictionary. Wrong-mode metadata makes normal unchanged check false and uses existing clear/rebuild. No diagnostic suppression, no weakening assertion, no stock, research, route policy or owner behavior changes. Original actual orchard test retained unchanged.

Actual final isolated Godot4.8 tests, all exit0 and no SCRIPT ERROR or ERROR: lines:
- Orchard textile developer84/0, explicit V1 content policy84/0 (same exact old test through one-line test-local wrapper; imported legacy source stage, actual compact export root independently checks).
- Resource route31/0; recipe guide53/0; resource supply281/0; dependency guide138/0; complete recipe workflow1750/0.
- Explicit V1 policy actual household stock visual99/0; rev12 stock visual308/0; rev11 stock visual364/0; PFD visual167/0.
Total3359/3359 checks. Exact baseline repro.log, final orchard.log/v1.log, route.log/recipe.log/source.log/dependency.log/workflow.log and four named visual link logs.

One-file patch /workspace/shared/resource-route-typefix/resource-route-typed-metadata.patch, SHA256 eb50f3ef7b836b50da2ec76789729c3b4ae77894ae35c399ae3c400b8d60c52d. No remote refs changed by worker. Parent can group latest CI recovery candidate and rerun exact V1 export.
