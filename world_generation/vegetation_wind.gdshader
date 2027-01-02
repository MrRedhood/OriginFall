shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D base_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_disable;
uniform bool has_base_texture = false;
uniform vec4 base_color : source_color = vec4(1.0);
uniform float roughness_value = 0.86;
uniform float metallic_value = 0.0;
uniform float cutoff = 0.42;
uniform bool cutout = false;
uniform bool vertex_color = false;
uniform float plant_bottom = 0.0;
uniform float plant_height = 1.0;
uniform float flex = 0.1;
uniform float response_exponent = 2.0;
uniform float flutter = 0.02;
uniform vec2 wind_direction = vec2(1.0, 0.0);
uniform float wind_m_s = 0.0;
uniform float visual_seconds = 0.0;
uniform bool moving = true;
// Only validated deciduous foliage surfaces opt in. Existing shared material
// and MultiMesh instance phase are reused; opaque bark never disappears.
uniform bool seasonal_canopy = false;
uniform bool solid_canopy = false;
uniform float canopy_fraction = 1.0;
uniform float autumn_amount = 0.0;
uniform vec3 autumn_pigment = vec3(1.42,0.82,0.24);
varying float instance_leaf_phase;
void vertex() {
    instance_leaf_phase = INSTANCE_CUSTOM.x;
    // Preserve seasonal canopy phase while the static mobile path avoids
    // per-vertex matrix inversion, trigonometry and deformation.
    if (moving) {
        float h = clamp((VERTEX.y - plant_bottom)/max(plant_height,0.001),0.0,1.0);
        float strength = clamp(wind_m_s/24.0,0.0,1.0);
        float phase = INSTANCE_CUSTOM.x * 6.2831853;
        float t = visual_seconds;
        vec3 local_wind = vec3(1.0,0.0,0.0);
        if (abs(determinant(mat3(MODEL_MATRIX))) > 0.000001) {
            local_wind = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(wind_direction.x,0.0,wind_direction.y));
        }
        float bend = pow(h,response_exponent)*plant_height*flex*strength*(0.65+0.35*sin(t*(1.2+strength*1.8)+phase));
        float leaf = h*h*plant_height*flutter*strength*sin(t*5.0+phase+h*8.0);
        VERTEX += local_wind*bend + vec3(-local_wind.z,0.0,local_wind.x)*leaf;
    }
}
void fragment() {
    vec4 tex = base_color;
    if (has_base_texture) { tex *= texture(base_texture,UV); }
    if (vertex_color) { tex *= COLOR; }
    if (cutout && tex.a < cutoff) { discard; }
    if (seasonal_canopy && (!solid_canopy || COLOR.a < 0.75)) {
        // Stagger complete individual canopies deterministically over several
        // game weeks. No transparent materials or per-plant draw calls.
        if (canopy_fraction <= 0.0 || (canopy_fraction < 1.0 && instance_leaf_phase >= canopy_fraction)) { discard; }
        float luminance = dot(tex.rgb,vec3(0.2126,0.7152,0.0722));
        tex.rgb = mix(tex.rgb,clamp(luminance * autumn_pigment,vec3(0.0),vec3(1.0)),autumn_amount);
    }
    ALBEDO = tex.rgb;
    ROUGHNESS = roughness_value;
    METALLIC = metallic_value;
}
