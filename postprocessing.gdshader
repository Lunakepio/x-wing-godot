shader_type canvas_item;
uniform sampler2D SCREEN_TEXTURE: hint_screen_texture;
uniform float uChromaticAberration = 0;
uniform float uSaturation = 0;
uniform float uVibrancy = 0;
//void vertex() {
	//// Called for every vertex the material is visible on.
//}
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

vec3 colorSaturation( vec3 color, float saturation )
{

    float luminance = dot( color, vec3( 0.299, 0.587, 0.114 ) );

    vec3 grayscale = vec3( luminance );

    return mix( grayscale, color, 1.0 + saturation );

}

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


void fragment() {
	vec2 uv = SCREEN_UV;
	
	vec4 screenColor = texture(SCREEN_TEXTURE, uv);
	COLOR = vec4(screenColor);
	COLOR.rgb = chromaticAberration(uv, uChromaticAberration);
	COLOR.rgb = colorVibrancy(COLOR.rgb, uVibrancy);
	COLOR.rgb = colorSaturation(COLOR.rgb, uSaturation);
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
