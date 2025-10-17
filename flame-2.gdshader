// NOTE: Shader automatically converted from Godot Engine 4.5.stable's StandardMaterial3D.

shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;
uniform vec4 albedo : source_color;
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_texture;
uniform ivec2 albedo_texture_size;
uniform float point_size : hint_range(0.1, 128.0, 0.1);

uniform float roughness : hint_range(0.0, 1.0);
uniform sampler2D texture_metallic : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 metallic_texture_channel;
uniform sampler2D texture_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;

uniform float specular : hint_range(0.0, 1.0, 0.01);
uniform float metallic : hint_range(0.0, 1.0, 0.01);

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;
uniform vec3 uv2_scale;
uniform vec3 uv2_offset;


uniform vec4 color: source_color;
uniform vec3 fresnel_color : source_color = vec3(0.2, 0.6, 1.0);
uniform float fresnel_power : hint_range(0.1, 100.0) = 4.0;
uniform float fresnel_strength : hint_range(0.0, 100.0) = 1.0;
uniform float edge_softness : hint_range(0.01, 1.0) = 0.2;
uniform float taper_power : hint_range(0.1, 5.0) = 2.0;
uniform float taper_strength : hint_range(0.0, 1.0) = 1.0;


void vertex() {
	UV = UV * uv1_scale.xy + uv1_offset.xy;
	//float taper = pow(1.0 - UV.y, taper_power);
	//VERTEX.y = abs(VERTEX.y * 1.);
	//VERTEX.xz *= mix(1.0, taper, taper_strength);


}

void fragment() {
	vec2 base_uv = UV;
	vec3 view_dir = normalize(-VIEW);
	vec3 normal = normalize(NORMAL);
	float fresnel = pow(1.0 - dot(view_dir, normal), fresnel_power);
	vec4 noise = texture(noise_texture, fract(vec2(UV.x, UV.y * 0.3 + TIME * 1.)));
	float edge_factor = abs(dot(view_dir, TANGENT));

	float fade_base = clamp(1.0 - edge_factor, 0.01, 1.0);
	float fade = pow(fade_base, fresnel_power);


	ALBEDO = vec3(albedo.rgb);
	ALPHA = fade * clamp(UV.y - noise.r * 0.9, 0., 1.);
	//ALPHA = UV.y;
}
