shader_type canvas_item;
render_mode unshaded;
// Reuse the actual 1000x500 equal-area atlas texture. No second atlas,
// world data generation, viewport pass, or simulation activity.
uniform vec2 atlas_center = vec2(0.5);
uniform float atlas_zoom = 1.0;
void fragment() {
	vec2 p = atlas_center + (UV - vec2(0.5)) / atlas_zoom;
	COLOR = texture(TEXTURE, vec2(fract(p.x), clamp(p.y, 0.0, 1.0)));
}
