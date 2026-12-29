shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D detailed_mask : filter_nearest, repeat_disable;
uniform vec2 fine_min = vec2(0.0);
uniform vec2 fine_size = vec2(0.0);
varying vec2 local_world_xz;
void vertex() {
	local_world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	// A 5x5 GPU mask contains exactly the actually resident fine chunks;
	// unfinished/evicted chunks retain the coarse terrain below them.
	vec2 cell = floor(local_world_xz / 128.0) - fine_min;
	if (all(greaterThanEqual(cell,vec2(0.0))) && all(lessThan(cell,fine_size))) {
		if (texture(detailed_mask,(cell+vec2(0.5))/max(vec2(1.0),fine_size)).r>0.5) discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.93;
}
