shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_map : filter_linear_mipmap;
uniform bool detail;

void fragment() {
	vec3 tone = texture(skin, UV).rgb;
	ALBEDO = tone * vec3(1.16, 1.29, 1.34);
	EMISSION = tone * vec3(0.068, 0.053, 0.048);
	ROUGHNESS = 0.72;
	if (detail) {
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = 0.48;
		ROUGHNESS = mix(0.48, 0.9, texture(roughness_map, UV).r);
	} else {
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	}
	SPECULAR = 0.25;
}
