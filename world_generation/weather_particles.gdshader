shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// One bounded camera-local mesh, no simulation particles or gameplay state.
// Wrap visual particles within a local volume; GPU time affects rendering only.
uniform vec3 drift = vec3(1.0,-7.0,0.0);
uniform bool snow = false;
uniform float simulation_seconds = -1.0;
uniform float strength : hint_range(0.0,1.0) = 0.5;
uniform float luminance : hint_range(0.0,1.0) = 0.8;
varying float particle_alpha;

void vertex() {
    vec3 range = vec3(70.0,40.0,40.0);
    float phase_time = simulation_seconds < 0.0 ? TIME : simulation_seconds;
    vec3 origin = fract(INSTANCE_CUSTOM.xyz + phase_time * drift / range);
    vec3 center = (origin - vec3(0.5,0.5,0.0)) * range - vec3(0.0,0.0,60.0);
    vec2 direction = normalize(drift.xy + vec2(0.0001,-0.0001));
    vec2 across = vec2(-direction.y,direction.x);
    float jitter = INSTANCE_CUSTOM.w;
    float width = snow ? mix(0.085,0.19,jitter) : mix(0.025,0.075,jitter);
    float length_scale = snow ? width : mix(0.50,1.05,jitter);
    VERTEX = center + vec3(across * VERTEX.x * width + direction * VERTEX.y * length_scale,0.0);
    vec3 edge = smoothstep(vec3(0.0),vec3(0.055),origin) * (vec3(1.0)-smoothstep(vec3(0.945),vec3(1.0),origin));
    particle_alpha = edge.x * edge.y * edge.z * mix(0.35,1.0,jitter);
}
void fragment() {
    float feather = snow ? 1.0-smoothstep(0.15,0.5,length(UV-vec2(0.5))) :
        (1.0-smoothstep(0.15,0.5,abs(UV.x-0.5))) * (1.0-smoothstep(0.15,0.5,abs(UV.y-0.5)));
    ALBEDO = mix(vec3(0.61,0.72,0.84),vec3(0.93,0.96,1.0),luminance);
    ALPHA = feather * particle_alpha * strength * (snow ? 0.78 : 0.62) * mix(0.55,1.0,luminance);
}
