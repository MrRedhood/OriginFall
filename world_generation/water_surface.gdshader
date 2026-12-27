shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec2 water_world_xz;

void vertex() {
    // World coordinates bridge chunk boundaries. Never displace VERTEX.
    water_world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
    // Render-only broad wavelets. No texture sampling, reflections, screen
    // access, transparency, loops, displacement or CPU update callbacks.
    float fade = 1.0 - smoothstep(85.0, 500.0, length(VERTEX));
    // Extremely pale cyan is the existing sea-ice palette. Calm it instead
    // of suggesting flowing water over ice; source vertex colors stay intact.
    fade *= 1.0 - smoothstep(0.69, 0.75, min(COLOR.g, COLOR.b));
    float wave_b = sin(dot(water_world_xz, vec2(-0.23, 0.47)) - TIME * 0.57);
    float wave_a = sin(dot(water_world_xz, vec2(0.69, 0.28)) + TIME * 0.84 + 0.85 * wave_b);
    ALBEDO = COLOR.rgb * (1.0 + fade * (0.045 * wave_a + 0.025 * wave_b));
    ROUGHNESS = 0.24 + fade * (0.04 * wave_b);
    METALLIC = 0.0;
    NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(0.035 * wave_a, 0.0, 0.025 * wave_b) * fade);
}
