shader_type spatial;
render_mode unshaded, depth_test_disabled, blend_mix, fog_disabled, ambient_light_disabled;


// === INPUTS ===
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture;

uniform float uSaturation : hint_range(-1.0, 1.0) = 0.0;
uniform float uVibrancy : hint_range(-1.0, 1.0) = 0.0;
uniform float uChromaticAberration : hint_range(-1., 1.) = 0.0;


vec3 colorSaturation( vec3 color, float saturation )
{

    float luminance = dot( color, vec3( 0.299, 0.587, 0.114 ) );

    vec3 grayscale = vec3( luminance );

    return mix( grayscale, color, 1.0 + saturation );

}

vec3 colorVibrancy(vec3 color, float vibrancy) {
    float maxVal = max(max(color.r, color.g), color.b);
    float minVal = min(min(color.r, color.g), color.b);
    float sat = maxVal - minVal;

    float vibFactor = smoothstep(0.0, 0.5, sat); // low sat -> more vibrancy
    vibFactor = 1.0 + vibrancy * (1.0 - vibFactor);

    // Convert to perceived grayscale
    float luminance = dot(color, vec3(0.299, 0.587, 0.114));
    vec3 gray = vec3(luminance);

    return mix(gray, color, vibFactor);
}


const int NUM_RANGES = 8;
const float TWO_PI = 6.28318530718;

vec3 chromaticAberration(vec2 uv, float amount) {
  vec2 center = vec2(0.5);

  float dist = distance(uv, center);

  float strength = pow(dist, 2.0) * amount;

  vec2 direction = normalize(uv - center);

  vec2 rOffset = direction * strength *  1.0;
  vec2 bOffset = direction * strength * -1.0;

  float r = texture(SCREEN_TEXTURE, uv + rOffset).r;
  float g = texture(SCREEN_TEXTURE, uv).g;
  float b = texture(SCREEN_TEXTURE, uv + bOffset).b;

  return vec3(r, g, b);
}

void vertex() {
	POSITION = vec4(VERTEX, 1.0);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    vec3 color = texture(SCREEN_TEXTURE, uv).rgb;

    color = chromaticAberration(uv, uChromaticAberration);

    color = colorSaturation(color, uSaturation);
    color = colorVibrancy(color, uVibrancy);

    ALBEDO = color;
	ALPHA = 1.0;
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
