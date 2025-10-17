shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(1.0, 0.4, 0.0, 1.0);
uniform float glow_strength = 3.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float alpha = col.a;

	// Simple radial blur for fake glow
	for (float i = 0.0; i < 6.28318; i += 0.785) {
		vec2 offset = vec2(cos(i), sin(i)) * (glow_strength / 512.0);
		alpha += texture(TEXTURE, UV + offset).a * 0.5;
	}

	COLOR = vec4(glow_color.rgb, alpha * glow_color.a);
}
