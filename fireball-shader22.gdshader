shader_type spatial;

render_mode unshaded, fog_disabled, ambient_light_disabled, blend_mix, depth_draw_never;
uniform sampler2D noise_texture;
uniform vec3 albedo: source_color;
uniform float fresnelPower = 3.;


void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnelPower);
	ALBEDO = albedo;
    ALPHA = 1.0 - fresnel;
}
