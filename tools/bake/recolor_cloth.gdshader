shader_type spatial;
// 기수 옷감만 다시 칠한다 (33 아군 기병): 원래 텍스처에서 붉은 곳만 군대 색 4단으로 옮기고, 갑옷·살갗은 원래 색 그대로 (온통 한 색 장난감처럼 안 보이게).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 c0 : source_color = vec4(0.04, 0.08, 0.2, 1.0);
uniform vec4 c1 : source_color = vec4(0.1, 0.25, 0.5, 1.0);
uniform vec4 c2 : source_color = vec4(0.3, 0.5, 0.77, 1.0);
uniform vec4 c3 : source_color = vec4(0.84, 0.9, 0.97, 1.0);
uniform float red_min = 0.08;
uniform float mix_amount = 0.9;
uniform float contrast = 1.15;
uniform float gain = 1.15;
uniform float roughness_v = 0.6;
uniform float specular_v = 0.4;

vec3 ramp(float l) {
	if (l < 0.33) return mix(c0.rgb, c1.rgb, l / 0.33);
	if (l < 0.66) return mix(c1.rgb, c2.rgb, (l - 0.33) / 0.33);
	return mix(c2.rgb, c3.rgb, (l - 0.66) / 0.34);
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < 0.4) {
		discard;
	}
	float red = t.r - max(t.g, t.b);
	float w = smoothstep(red_min * 0.5, red_min * 1.5, red);
	float l = dot(t.rgb, vec3(0.299, 0.587, 0.114)) * gain;
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	ALBEDO = mix(t.rgb, ramp(l), w * mix_amount);
	ROUGHNESS = roughness_v;
	SPECULAR = specular_v;
}
