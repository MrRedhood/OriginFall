shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D base_texture : source_color, filter_linear_mipmap, repeat_disable;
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
void vertex() {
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
    if (moving) {
        VERTEX += local_wind*bend + vec3(-local_wind.z,0.0,local_wind.x)*leaf;
    }
}
void fragment() {
    vec4 tex = texture(base_texture,UV)*base_color;
    if (vertex_color) { tex *= COLOR; }
    if (cutout && tex.a < cutoff) { discard; }
    ALBEDO = tex.rgb;
    ROUGHNESS = roughness_value;
    METALLIC = metallic_value;
}
