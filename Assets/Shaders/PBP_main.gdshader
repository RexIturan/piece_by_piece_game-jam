shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;
uniform float ao_light_affect : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.7;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;


uniform float abn_relief_strength : hint_range(0.0, 4.0) = 0.8;
uniform float abn_sample_radius : hint_range(0.5, 4.0) = 1.5;
uniform float abn_roughness_influence : hint_range(-0.5, 0.5) = 0.15;

varying vec3 v_obj_pos;
varying vec3 v_obj_normal;

void vertex() {
	// Called for every vertex the material is visible on.

	// Capture local object space data before godot converts it to view space
	v_obj_pos = VERTEX;
	v_obj_normal = NORMAL;
}

void fragment() {
	// Called for every pixel the material is visible on.
	vec2 scaled_uv = UV * uv_scale;
	//Rec. 709
	vec3 base_color = texture(albedo_tex, scaled_uv).rgb;
	float luma = dot(base_color, vec3(0.2126, 0.7152, 0.0722));

	vec2 texel = (1.0 / vec2(textureSize(albedo_tex, 0))) * abn_sample_radius;
	//sample brightness on all 4 sides for detecting brushtrokee edges
	float luma_r = dot(texture(albedo_tex, scaled_uv + vec2(texel.x, 0.0)).rgb, vec3(0.2126, 0.7152, 0.0722));
	float luma_l = dot(texture(albedo_tex, scaled_uv - vec2(texel.x, 0.0)).rgb, vec3(0.2126, 0.7152, 0.0722));
	float luma_d = dot(texture(albedo_tex, scaled_uv + vec2(0.0, texel.y)).rgb, vec3(0.2126, 0.7152, 0.0722));
	float luma_u = dot(texture(albedo_tex, scaled_uv - vec2(0.0, texel.y)).rgb, vec3(0.2126, 0.7152, 0.0722));

	float dL_u = luma_r - luma_l;
	float dL_v = luma_d - luma_u;

	vec3 n_ts = texture(normal_tex, scaled_uv).rgb * 2.0 - 1.0;
	n_ts.x -= dL_u * abn_relief_strength;
	n_ts.y += dL_v * abn_relief_strength;
	n_ts = normalize(n_ts);
	//back from -1,1 to 0,1
	ALBEDO = base_color;
	NORMAL_MAP = n_ts * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_strength;
	AO = texture(ao_tex, scaled_uv).r;
	AO_LIGHT_AFFECT = ao_light_affect;

	ROUGHNESS = clamp(roughness_value + (luma - 0.5) * abn_roughness_influence, 0.05, 1.0);
	METALLIC = metallic_value;
}
//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}