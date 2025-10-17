shader_type canvas_item;

uniform float ray_density = 0.5;
uniform float ray_intensity = 0.8;
uniform float ray_length = 0.4;
uniform vec2 light_position = vec2(0.5, 0.5);
uniform vec4 ray_color : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform int num_samples = 50;
uniform sampler2D SCREEN_TEXTURE: hint_screen_texture;

void fragment() {
    vec2 uv = SCREEN_UV;
    vec4 original = texture(SCREEN_TEXTURE, uv);

    // Direction from current pixel to light source
    vec2 delta = uv - light_position;
    float dist = length(delta);
    vec2 step_uv = delta * ray_length / float(num_samples);

    // Accumulate light along the ray
    float illumination = 0.0;
    vec2 sample_uv = uv;

    for(int i = 0; i < num_samples; i++) {
        sample_uv -= step_uv;
        vec4 sample_color = texture(SCREEN_TEXTURE, sample_uv);
        illumination += sample_color.a * ray_density;
    }

    illumination /= float(num_samples);

    // Apply godray effect
    vec3 godray = ray_color.rgb * illumination * ray_intensity;
    COLOR = original + vec4(godray, 0.0);
}