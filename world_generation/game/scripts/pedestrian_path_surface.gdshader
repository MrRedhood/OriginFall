shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Uses the existing packed terrain relief grain. No physical height, stock,
// path capacity or navigation changes are inferred from this visual material.
uniform sampler2D terrain_grain : filter_linear_mipmap, repeat_enable;
void fragment() {
    float grain = texture(terrain_grain, UV * 1.7).g - 0.5;
    ALBEDO = clamp(COLOR.rgb * (1.0 + grain * 0.23), vec3(0.0), vec3(1.0));
    ROUGHNESS = 0.95;
    METALLIC = 0.0;
}
