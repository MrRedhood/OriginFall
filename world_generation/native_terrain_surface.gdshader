shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Native terrain class is the only authoritative geographic input. This
// material reuses original packed soil/grain/microrelief art. No displacement,
// tile elevation, collision, moisture or hidden resource/route claims.
uniform sampler2D detail_texture : filter_linear_mipmap, repeat_enable;
uniform vec4 class_tint : source_color = vec4(0.5,0.5,0.5,1.0);
uniform float base_roughness : hint_range(0.0,1.0) = 0.9;
uniform float contrast : hint_range(0.0,1.0) = 0.5;
uniform float relief_strength : hint_range(0.0,0.2) = 0.06;
uniform vec2 chunk_phase = vec2(0.0);
varying vec2 detail_position;
void vertex(){
    // Bounded integer-derived phase is invariant across render-origin shifts.
    detail_position = VERTEX.xz + chunk_phase;
}
void fragment(){
    vec3 coarse = texture(detail_texture, detail_position / 48.0).rgb;
    vec3 grain = texture(detail_texture, detail_position / 8.0).rgb;
    float v = 1.0 + contrast * ((coarse.r - 0.5) * 0.7 + (grain.g - 0.5) * 0.3);
    ALBEDO = clamp(class_tint.rgb * v, vec3(0.0), vec3(1.0));
    ROUGHNESS = clamp(base_roughness + (coarse.b - 0.5) * 0.10, 0.20, 0.99);
    METALLIC = 0.0;
    // Sampled optical relief, not geometry. Fade distant grain safely.
    float near_detail = 1.0 - smoothstep(120.0, 500.0, length(VERTEX));
    vec3 dx = dFdx(VERTEX);
    vec3 dy = dFdy(VERTEX);
    vec3 r1 = cross(dy,NORMAL);
    vec3 r2 = cross(NORMAL,dx);
    float det = dot(dx,r1);
    vec3 gradient = (dFdx(grain.b)*r1 + dFdy(grain.b)*r2)*sign(det)/max(abs(det),0.00001);
    NORMAL = normalize(NORMAL - gradient * relief_strength * near_detail);
}
