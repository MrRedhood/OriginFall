shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Read-only native chunk class material. Exactly one packed scalar-vector
// uniform plus the existing original mipmapped RGB detail texture. No new
// geometry, elevation/shoreline, deposits, species, wetness or traversal data.
uniform sampler2D detail_texture : filter_linear_mipmap, repeat_enable;
// xy: exact bounded metre phase; z: observed native class 1..9; w: visual detail 0..2, +4 for verified mapped source.
uniform vec4 chunk_phase = vec4(0.0,0.0,1.0,1.0);
varying vec2 detail_position;
// Vertex data exists only on the verified mapped mesh. Reuse the packed
// quality flag (+4) so ordinary planar material has identical math.
varying vec4 source_surface;
varying float source_slope;

void vertex(){
    // All texture periods (240,24,8,2 and directional scales 1/2,3/2,2)
    // divide the 720m CPU phase, including negative native chunks.
    detail_position = VERTEX.xz + chunk_phase.xy;
    source_surface = COLOR;
    source_slope = length(NORMAL.xz);
}

// Base sRGB palette matches the native regional class legend. Secondary
// accents are optical suggestions only (soil/litter/stone/water/peat/sand).
// Literal class table avoids extra fragment shader uniform vectors.
void style(int terrain, out vec3 base, out vec3 accent, out vec4 properties) {
    if (terrain == 1) {
        base = vec3(0.40000000, 0.51764706, 0.35294118); accent = vec3(0.53333333, 0.45490196, 0.33725490);
        properties = vec4(0.880, 0.630, 0.085, 0.460);
    }
    else if (terrain == 2) {
        base = vec3(0.18823529, 0.30196078, 0.21960784); accent = vec3(0.31764706, 0.25882353, 0.20784314);
        properties = vec4(0.930, 0.610, 0.070, 0.420);
    }
    else if (terrain == 3) {
        base = vec3(0.57647059, 0.50588235, 0.36078431); accent = vec3(0.41960784, 0.46274510, 0.33333333);
        properties = vec4(0.910, 0.610, 0.105, 0.370);
    }
    else if (terrain == 4) {
        base = vec3(0.40784314, 0.42745098, 0.47058824); accent = vec3(0.58823529, 0.58039216, 0.54509804);
        properties = vec4(0.870, 0.650, 0.115, 0.420);
    }
    else if (terrain == 5) {
        base = vec3(0.25882353, 0.43529412, 0.54509804); accent = vec3(0.38823529, 0.58039216, 0.63137255);
        properties = vec4(0.340, 0.280, 0.018, 0.280);
    }
    else if (terrain == 6) {
        base = vec3(0.18823529, 0.36470588, 0.51372549); accent = vec3(0.15686275, 0.28627451, 0.37254902);
        properties = vec4(0.280, 0.240, 0.012, 0.250);
    }
    else if (terrain == 7) {
        base = vec3(0.32549020, 0.41960784, 0.37647059); accent = vec3(0.23137255, 0.32549020, 0.29019608);
        properties = vec4(0.730, 0.530, 0.045, 0.400);
    }
    else if (terrain == 8) {
        base = vec3(0.73725490, 0.61568627, 0.41176471); accent = vec3(0.80000000, 0.70196078, 0.49019608);
        properties = vec4(0.840, 0.490, 0.075, 0.380);
    }
    else {
        base = vec3(0.54509804, 0.60784314, 0.51372549); accent = vec3(0.70588235, 0.66666667, 0.54117647);
        properties = vec4(0.830, 0.480, 0.060, 0.350);
    }
}

vec3 srgb_to_linear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment(){
    int terrain = int(chunk_phase.z + 0.5);
    int encoded_level = int(chunk_phase.w + 0.5);
    bool mapped = encoded_level >= 4;
    int level = mapped ? encoded_level - 4 : encoded_level;
    bool water_class = terrain == 5 || terrain == 6;
    bool mapped_dry_detail = mapped && !water_class && level >= 2;
    vec3 base;
    vec3 accent;
    vec4 properties; // base roughness, contrast, optical relief, accent amount
    style(terrain, base, accent, properties);
    float source_valid = mapped ? smoothstep(0.02, 0.25, source_surface.a) : 0.0;
    float source_moisture = clamp((source_surface.a - 64.0/255.0)/(191.0/255.0),0.0,1.0);
    if (mapped) {
        // Real source palette: keep class readability and avoid showing a
        // subcell river/coast on a native dry tile. Rock is optical slope
        // exposure only, not a claim of actual material inventory.
        // At two valid adjacent dry vertices, use the same source-driven
        // recipe on both sides even if native coarse Forest/Plains IDs differ.
        // Native class remains authoritative and is the masked-sample fallback.
        vec3 earth = mix(vec3(0.49,0.40,0.28),source_surface.rgb*0.78,source_moisture*0.72);
        if (mapped_dry_detail && source_valid >= 1.0) {
            // Exact fully valid dry source recipe, independent of adjacent
            // valid native dry class labels even under float rounding.
            base = source_surface.rgb;
            accent = earth;
            properties = vec4(0.92,0.64,0.085,0.42);
        } else {
            base = mix(base, source_surface.rgb, source_valid);
            accent = mix(accent,earth,source_valid);
            properties = mix(properties,vec4(0.92,0.64,0.085,0.42),source_valid);
        }
        float rocky = smoothstep(0.18,0.52,source_slope)*source_valid;
        base = mix(base,vec3(0.46,0.45,0.42),rocky*0.48);
        accent = mix(accent,vec3(0.49,0.47,0.43),rocky*0.55);
    }
    if (!OUTPUT_IS_SRGB) {
        base = srgb_to_linear(base);
        accent = srgb_to_linear(accent);
    }

    // Stable two-frequency material at Performance/Balanced. Broad patch
    // scale remains legible when zoomed out; secondary grain at strategy view.
    // No camera-based resampling scale or texture swimming on zoom/rebase.
    vec3 broad = texture(detail_texture, detail_position / 240.0).rgb;
    vec3 medium = texture(detail_texture, detail_position / 24.0).rgb;
    vec3 fine = medium;
    if (level >= 2) {
        // One optional near band. Desert and water have restrained directional
        // optical grain; this is NOT current direction or an actual river shape.
        vec2 stretch = vec2(1.0);
        if (water_class) { stretch = vec2(0.5, 2.0); }
        else if (terrain == 8) { stretch = vec2(1.5, 1.0); }
        if (mapped_dry_detail) {
            // Reuse the third lookup with fixed metre-scale UVs. Existing
            // broad and medium bands vary the grain strength without a
            // dependent texture lookup.
            // All dry mapped classes use one recipe across chunk seams.
            // 3/5, 4/5 rotation keeps integer phase periods at every
            // 720m seam while breaking the axis-aligned tile pattern.
            vec2 diagonal = vec2(dot(detail_position, vec2(0.6,-0.8)),
                                 dot(detail_position, vec2(0.8,0.6)));
            fine = texture(detail_texture, diagonal / 2.0).rgb;
        } else {
            fine = texture(detail_texture, detail_position * stretch / 8.0).rgb;
        }
    }
    float patch = smoothstep(0.27, 0.65, broad.r);
    float speckle = smoothstep(0.22, 0.76, medium.g);
    float mix_amount = properties.w * (0.10 + patch * 0.72 + speckle * 0.18);
    if (mapped) {
        // Dry source estimates increase warm litter/earth showing through;
        // humid source estimates favour the source vegetation palette.
        mix_amount *= mix(1.0, mix(1.35,0.82,source_moisture),source_valid);
    }
    vec3 surface_color = mix(base, accent, mix_amount);
    float distance_m = length(VERTEX);
    float near_detail = 1.0 - smoothstep(120.0, 550.0, distance_m);
    float variation = (broad.r - 0.46) * 0.85 + (medium.r - 0.46) * 0.50 + (medium.g - 0.5) * 0.32;
    // This is a close inspection optical ground treatment, not individual
    // harvestable leaves, blade geometry, actual soil composition or new stock.
    // Fade to the established broad source material at settlement/overview range.
    float micro_weight = mapped_dry_detail ? source_valid * (1.0-smoothstep(35.0,220.0,distance_m)) : 0.0;
    if (level >= 2 && !mapped_dry_detail) { variation += (fine.g - 0.5) * 0.34 * near_detail; }
    if (mapped_dry_detail) {
        float litter = smoothstep(0.40,0.69,fine.r + (medium.g-0.5)*0.26);
        // Fixed optical earth endpoint (sRGB and preconverted linear).
        // Source moisture controls blending; existing broad slope and
        // roughness treatment stay unchanged. No extra pow or slope field.
        vec3 micro_earth = OUTPUT_IS_SRGB ? vec3(0.36,0.31,0.23) : vec3(0.10654,0.07829,0.04323);
        surface_color = mix(surface_color,micro_earth,litter*micro_weight*(0.53-0.15*source_moisture));
        variation += micro_weight*(fine.g-0.50)*0.88;
    }
    if (mapped) { variation *= 1.0 + 0.18*source_valid; }
    ALBEDO = clamp(surface_color * (1.0 + properties.y * variation), vec3(0.0), vec3(1.0));
    // A visually smoother blue native river/lake class, not a surveyed
    // water elevation or reflection pass. Coast stays a distinct land class.
    ROUGHNESS = clamp(properties.x + (medium.b - 0.5) * (water_class ? 0.14 : 0.10), 0.20, 0.99);
    if (mapped) { ROUGHNESS = clamp(ROUGHNESS-0.10*source_moisture*source_valid,0.20,0.99); }
    SPECULAR = water_class ? 0.40 : 0.25;
    METALLIC = 0.0;

    // Optical relief only; low profile skips derivatives entirely. No
    // displaced vertices, altered native positions, terrain collision, or
    // elevation claim. Distance fade keeps high-frequency marks stable.
    if (level >= 1) {
        float relief = medium.b;
        if (level >= 2) {
            float fine_relief = mapped_dry_detail ? micro_weight*0.22 : near_detail*0.65;
            relief = mix(relief, fine.b, fine_relief);
        }
        vec3 dx = dFdx(VERTEX);
        vec3 dy = dFdy(VERTEX);
        vec3 r1 = cross(dy,NORMAL);
        vec3 r2 = cross(NORMAL,dx);
        float det = dot(dx,r1);
        vec3 gradient = (dFdx(relief)*r1 + dFdy(relief)*r2)*sign(det)/max(abs(det),0.00001);
        NORMAL = normalize(NORMAL - gradient * properties.z * near_detail);
    }
}
