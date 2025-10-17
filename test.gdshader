shader_type spatial;
render_mode  blend_mix, cull_back, unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D noise_texture;
uniform float distortion_strength : hint_range(0.0, 0.1) = 0.02;
uniform float noise_speed : hint_range(0.0, 2.0) = 0.4;
uniform float fade_distance : hint_range(0.0, 5.0) = 2.0;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture;
uniform float fresnelPower = 3.;


void fragment() {
    vec2 center = vec2(0.5);
    float dist = distance(center, UV);
    float gradient = 1.0 - smoothstep(0.0, fade_distance, dist * 4.0);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnelPower);

    vec4 noise = texture(noise_texture, UV * 3. + vec2(0.0, TIME * noise_speed));

    vec2 distortion = (noise.rg - 0.5) * distortion_strength * gradient;

    vec2 screen_uv = SCREEN_UV + distortion;
    vec3 color = texture(SCREEN_TEXTURE, screen_uv).rgb;


    ALBEDO = color;
    ALPHA = 1. - fresnel;
}