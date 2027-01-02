shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D detailed_mask : filter_nearest, repeat_disable;
uniform vec2 fine_min = vec2(0.0);
uniform vec2 fine_size = vec2(0.0);
uniform vec2 coarse_min = vec2(-6000.0);
uniform vec2 coarse_max = vec2(6000.0);
uniform vec4 sky_color : source_color = vec4(0.631,0.765,0.820,1.0);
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
	// Only the coarse outer band, not the nearby detailed terrain, fades to
	// the weather-tinted background. No added geometry or transparent draw.
	vec2 edge = min(local_world_xz-coarse_min,coarse_max-local_world_xz);
	float haze = 1.0-smoothstep(0.0,640.0,min(edge.x,edge.y));
	ALBEDO = COLOR.rgb*(1.0-haze);
	EMISSION = sky_color.rgb*haze;
	ROUGHNESS = 0.93;
}
