shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec2 water_world_xz;
// Analytic reflected sky/sun only. No scene capture, planar or screen texture.
uniform float sky_reflection_strength = 0.0;
uniform float origin_wave_a = 0.0;
uniform float simulation_seconds = -1.0;
uniform float origin_wave_b = 0.0;
uniform vec4 sky_reflection_color : source_color = vec4(0.60,0.76,0.84,1.0);
uniform vec4 sky_reflection_horizon : source_color = vec4(0.68,0.76,0.80,1.0);
uniform vec3 sun_reflection_direction = vec3(0.0,1.0,0.0);
uniform vec4 sun_reflection_color : source_color = vec4(1.0,0.94,0.84,1.0);
uniform float sun_glint_strength = 0.0;

void vertex() {
    // World coordinates bridge chunk boundaries. Never displace VERTEX.
    water_world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
    // Render-only broad wavelets and analytic sky reflection. No texture, screen
    // access, transparency, loops, displacement or CPU update callbacks.
    float fade = 1.0 - smoothstep(85.0, 500.0, length(VERTEX));
    // Extremely pale cyan is the existing sea-ice palette. Calm it instead
    // of suggesting flowing water over ice; source vertex colors stay intact.
    fade *= 1.0 - smoothstep(0.69, 0.75, min(COLOR.g, COLOR.b));
    float phase_time = simulation_seconds < 0.0 ? TIME : simulation_seconds;
    float wave_b = sin(dot(water_world_xz, vec2(-0.23, 0.47)) + origin_wave_b - phase_time * 0.57);
    float wave_a = sin(dot(water_world_xz, vec2(0.69, 0.28)) + origin_wave_a + phase_time * 0.84 + 0.85 * wave_b);
    // UV2 is actual corner depth elsewhere normalized over 6m, and
    // exact corner wetness interpolated by the existing triangles. Old
    // materials without UV2 stay neutral. Ice and distant water remain calm.
    float wet_corner = clamp(UV2.y, 0.0, 1.0);
    float shallow = fade * smoothstep(0.0, 0.09, wet_corner) * (1.0 - smoothstep(0.10, 0.72, clamp(UV2.x, 0.0, 1.0)));
    float shore = fade * smoothstep(0.05, 0.45, wet_corner) * (1.0 - smoothstep(0.58, 1.0, wet_corner));
    // Mineral/teal shallows and a soft edge highlight; no fake transparency,
    // height changes, shore meshes or shoreline geometry capture.
    vec3 shallow_tint = COLOR.rgb * vec3(1.18, 1.16, 0.92);
    vec3 base_water = mix(COLOR.rgb, shallow_tint, shallow * 0.64);
    base_water += vec3(0.12, 0.15, 0.13) * shore * (0.34 + 0.08 * wave_b);
    ALBEDO = base_water * (1.0 + fade * (0.045 * wave_a + 0.025 * wave_b) * (1.0 - 0.25 * shallow));
    ROUGHNESS = 0.24 + fade * (0.04 * wave_b);
    METALLIC = 0.0;
    NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(0.035 * wave_a, 0.0, 0.025 * wave_b) * fade);
    float liquid = 1.0 - smoothstep(0.69, 0.75, min(COLOR.g,COLOR.b));
    vec3 eye = normalize(-VERTEX);
    vec3 reflected = transpose(mat3(VIEW_MATRIX)) * reflect(-eye,NORMAL);
    float fresnel = 0.04 + 0.96 * pow(1.0-max(dot(eye,NORMAL),0.0),5.0);
    vec3 reflected_sky = mix(sky_reflection_horizon.rgb,sky_reflection_color.rgb,clamp(reflected.y,0.0,1.0));
    ALBEDO = mix(ALBEDO,reflected_sky,liquid*sky_reflection_strength*clamp(fresnel*0.8+0.12,0.0,0.8));
    // A reflected sun glint adds bright energy for actual optional bloom; it
    // vanishes when absent direct sunlight or on the existing sea-ice palette.
    float glint = pow(max(dot(reflected,sun_reflection_direction),0.0),100.0);
    EMISSION = sun_reflection_color.rgb * glint * sun_glint_strength * liquid;
}
