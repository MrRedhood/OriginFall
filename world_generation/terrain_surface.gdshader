shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D detail_texture : filter_linear_mipmap, repeat_enable;
uniform int detail_level : hint_range(0, 2) = 1;
uniform vec2 detail_phase = vec2(0.0);
uniform bool planar_phase = false;
uniform bool stylized_valley = false;
varying vec2 surface_xz;
varying float slope_factor;

void vertex() {
    surface_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz + detail_phase;
    slope_factor = 1.0 - abs(normalize(MODEL_NORMAL_MATRIX * NORMAL).y);
}

void fragment() {
    // Never alter the sampled shape, geometry, collision, atlas or resource stock.
    // The packed texture uses three correlated but independently layered signals:
    // broad soil/snow patches, smaller mineral/litter grain and micro relief.
    float snow = clamp(UV2.x, 0.0, 1.0);
    float moist = clamp(UV2.y, 0.0, 1.0);
    vec3 base = COLOR.rgb;
    float vegetation = smoothstep(0.01, 0.13, base.g - max(base.r, base.b)) * (1.0 - snow);
    float warm_dry = smoothstep(0.03, 0.22, base.r - base.b) * smoothstep(0.4, 0.8, 1.0 - moist) * (1.0 - snow);
    // Broad variation preserves the sample's biome colour; elongated detail
    // on warm, dry soil evokes wind-shaped mineral grain rather than leaves.
    vec2 grain_xz = surface_xz * (planar_phase ? vec2(1.0) : mix(vec2(1.0), vec2(0.65, 1.8), warm_dry));
    // V3 low uses the same single packed texture sample, but at 24m
    // instead of 48m to avoid oversized soft blobs around citizens. Both
    // wavelengths divide the existing 720m rebasing phase exactly.
    float broad_scale = stylized_valley && detail_level == 0 ? 24.0 : 48.0;
    vec3 broad = texture(detail_texture, surface_xz / broad_scale).rgb;
    float patch_signal = broad.r - 0.5;
    float grain = broad.g - 0.5;
    float relief = broad.b - 0.5;
    float near_detail = 1.0 - smoothstep(100.0, 450.0, length(VERTEX));
    if (detail_level >= 1) {
        vec3 close = texture(detail_texture, grain_xz / 8.0).rgb;
        grain = mix(grain, close.g - 0.5, near_detail * 0.85);
        // Use a restrained second-scale soil pattern only in V3. Existing
        // balanced mode still needs no extra texture object or bump path.
        if (stylized_valley) patch_signal = mix(patch_signal, close.r - 0.5, 0.28 * near_detail);
        relief = mix(relief, close.b - 0.5, near_detail * 0.7);
    }
    if (detail_level >= 2) {
        vec3 fine = texture(detail_texture, grain_xz / 1.8).rgb;
        grain += (fine.g - 0.5) * near_detail * 0.5;
        relief += (fine.b - 0.5) * near_detail * 0.55;
    }
    // The authoritative surface palette is already snow-tinted. UV2 provides
    // the actual snow/humidity sampled at this vertex, not camera-only weather.
    float rock = smoothstep(0.09, 0.55, slope_factor);
    float contrast = mix(mix(1.05, 0.65, warm_dry), 0.50, snow) * (stylized_valley ? 0.73 : 1.0);
    float value = 1.0 + contrast * patch_signal + grain * mix(0.36, 0.19, snow) * (stylized_valley ? 0.82 : 1.0);
    // Bare loam/litter among green cover, not a universal green-only noise.
    // Snow keeps the site's pale seasonal palette with subtle drift shading.
    float exposed = (1.0 - smoothstep(-0.20, 0.10, patch_signal)) * vegetation * (stylized_valley ? 0.29 : 0.38);
    vec3 earth = stylized_valley ? vec3(base.r * 1.16, base.g * 0.72, base.b * 0.66)
                                : vec3(base.r * 1.10, base.g * 0.69, base.b * 0.70);
    base = mix(base, earth, exposed);
    if (stylized_valley) {
        // Slight warm grass-tip/litter tint, not emissive light or a new
        // biome. Snow, wetness, original surface palette and normals win.
        float meadow = smoothstep(-0.05, 0.23, patch_signal + grain * 0.25) * vegetation * (1.0 - moist * 0.35);
        base *= mix(vec3(1.0), vec3(1.10, 1.035, 0.92), meadow * 0.32);
    }
    base = mix(base, base * vec3(0.90, 0.96, 1.02), snow * (1.0 - smoothstep(-0.22, 0.15, patch_signal)) * 0.33);
    // Snow collects on sheltered surfaces and stays paler than exposed banks.
    // Rain-darkened soil and the original biome palette remain dominant.
    vec3 rock_tint = mix(base, vec3(dot(base, vec3(0.30, 0.59, 0.11))), 0.16);
    base = mix(base, rock_tint * 0.89, rock * (1.0 - snow * 0.55));
    base *= 1.0 - moist * 0.04 * (1.0 - snow);
    ALBEDO = clamp(base * value, vec3(0.0), vec3(1.0));
    ROUGHNESS = clamp(0.93 - 0.15 * moist * (1.0 - snow) + relief * 0.11, 0.75, 0.99);
    METALLIC = 0.0;
    // Very subtle sampled bump, only on balanced and detail. Derivatives use
    // view-space position, avoiding discontinuous normal maps on chunk edges.
    if (detail_level >= 1 && (!stylized_valley || detail_level >= 2)) {
        vec3 dx = dFdx(VERTEX);
        vec3 dy = dFdy(VERTEX);
        vec3 r1 = cross(dy, NORMAL);
        vec3 r2 = cross(NORMAL, dx);
        float det = dot(dx, r1);
        vec3 gradient = (dFdx(relief) * r1 + dFdy(relief) * r2) * sign(det) / max(abs(det), 0.00001);
        NORMAL = normalize(NORMAL - gradient * near_detail * (detail_level == 2 ? 0.16 : 0.07));
    }
}
