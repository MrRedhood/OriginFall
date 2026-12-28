extends SceneTree
## Low-end Compatibility project budget is compile-time, not a runtime
## mutation. The actual renderer tests are separate graphical diagnostics.
func _initialize()->void:
	var expected={"rendering/renderer/rendering_method":"gl_compatibility","rendering/renderer/rendering_method.mobile":"gl_compatibility","rendering/limits/opengl/max_lights_per_object":2,"rendering/limits/opengl/max_renderable_lights":8,"rendering/limits/opengl/max_decals":8}
	var failures:=0
	for key in expected:
		var actual:Variant=ProjectSettings.get_setting(key)
		if actual!=expected[key]:
			failures+=1;push_error("%s expected %s, actual %s"%[key,expected[key],actual])
	# Engine caps are independent of the directional-light budget. This
	# regression prevents staging/export from silently restoring defaults.
	print("COMPATIBILITY_LIGHT_BUDGET checks=",expected.size()," failures=",failures," configured=",JSON.stringify(expected))
	quit(1 if failures else 0)
