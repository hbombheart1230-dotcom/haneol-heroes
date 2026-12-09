shader_type spatial;
// 부위별 다시 칠하기 (tools/bake/recolor_regions.gd): 정점 색 = 부위 무게 (r 머리, g 몸통, b 허리, a 다리, 나머지 손·무기).
// 원래 텍스처의 밝기(무늬·주름)는 그대로 두고 부위마다 다른 한복 색을 입힌다. 몸통·다리 안에서는
// 거칠기 텍스처가 매끈한 곳(갑옷·옻칠)을 armor 색으로. 어두운 곳은 먹, 밝은 곳은 그 색의 옅은 빛으로.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D rough_tex : hint_roughness_g, filter_linear_mipmap;
uniform bool has_rough = false;
uniform vec4 c_head : source_color = vec4(0.2, 0.24, 0.35, 1.0);
uniform vec4 c_coat : source_color = vec4(0.29, 0.36, 0.5, 1.0);
uniform vec4 c_armor : source_color = vec4(0.12, 0.11, 0.1, 1.0);
uniform vec4 c_belt : source_color = vec4(0.79, 0.56, 0.33, 1.0);
uniform vec4 c_legs : source_color = vec4(0.35, 0.3, 0.26, 1.0);
uniform vec4 c_hands : source_color = vec4(0.55, 0.45, 0.35, 1.0);
uniform float armor_rough = 0.6;
uniform float shadow_hue = 0.0; // 0 = 그림자는 먹, 1 = 그림자도 그 색의 어두운 빛
uniform float highlight = 0.55; // 밝은 끝을 상아빛 쪽으로 (영웅처럼 밝은 하이라이트는 0.7)
uniform float mix_amount = 0.9;
uniform float contrast = 1.15;
uniform float gain = 1.8;
uniform float roughness_v = 0.65;
uniform float specular_v = 0.25;

const vec3 INK = vec3(0.07, 0.065, 0.06);
const vec3 IVORY = vec3(0.9, 0.86, 0.78);

vec3 shade(vec3 c, float l) {
	if (l < 0.5) return mix(mix(INK, c * 0.3, shadow_hue), c, l * 2.0);  // 그림자에도 그 색이 남게 (영웅처럼 채도 유지)
	vec3 lit = min(c * 1.35, vec3(1.0));  // 밝은 쪽은 먼저 같은 색을 밝게 (채도 유지)
	if (l < 0.8) return mix(c, lit, (l - 0.5) / 0.3);
	return mix(lit, mix(lit, IVORY, highlight), (l - 0.8) / 0.2);  // 맨 위만 상아빛
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < 0.4) {
		discard;
	}
	float l = dot(t.rgb, vec3(0.299, 0.587, 0.114)) * gain;
	l = clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0);
	vec4 w = clamp(COLOR, 0.0, 1.0);
	float hands = clamp(1.0 - (w.r + w.g + w.b + w.a), 0.0, 1.0);
	float smooth_part = has_rough ? 1.0 - smoothstep(armor_rough - 0.04, armor_rough + 0.04, texture(rough_tex, UV).g) : 0.0;
	vec3 torso = mix(c_coat.rgb, c_armor.rgb, smooth_part);
	vec3 legs = mix(c_legs.rgb, c_armor.rgb, smooth_part * 0.6);
	vec3 c = (c_head.rgb * w.r + torso * w.g + c_belt.rgb * w.b + legs * w.a + c_hands.rgb * hands)
		/ max(w.r + w.g + w.b + w.a + hands, 0.001);
	ALBEDO = mix(t.rgb, shade(c, l), mix_amount);
	ROUGHNESS = roughness_v;
	SPECULAR = specular_v;
}
