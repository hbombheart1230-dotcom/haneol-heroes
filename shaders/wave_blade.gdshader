shader_type canvas_item;
// 물결 탄 초승달이 지나간 자리 (32, WaveBladeFx): 가운데서 두 갈래로 벌어지는 흰 물보라와 그 사이 잠깐 비치는 푸른 물. 꼬리부터 마른다.
// UV = 길을 따라간 px (x), 가운데에서 옆으로 px (y).
#include "res://shaders/flow_common.gdshaderinc"

uniform float half_w = 60.0;
uniform float lag = 40.0;       // 초승달 끝이 가운데보다 뒤에 있는 px
uniform float speed = 1600.0;
uniform float gone = 0.0;       // 날이 간 px (길 끝을 지나도 계속 는다)
uniform float spray_dry = 0.24;
uniform float spray_open = 0.75;
uniform float spray_a = 0.9;

void fragment() {
	float v = abs(UV.y) / half_w;
	float t = (gone - UV.x - lag * v * v) / speed;  // 날이 이 자리를 지난 뒤 초
	float side = UV.y < 0.0 ? 0.0 : 7.3;
	float st = n(vec2(UV.x * 0.0032 + seed, UV.y * 0.022 + side + seed * 2.0));  // 길을 따라 긴 붓결
	float fi = n(vec2(UV.x * 0.011 + seed * 3.0, UV.y * 0.05 + side));
	float dry = clamp(t / spray_dry, 0.0, 1.0);
	float wob = n(vec2(UV.x * 0.0065 + side + seed * 5.0, seed)) - 0.5;
	float open = 0.06 + 0.84 * pow(dry, spray_open) + wob * (0.12 + 0.5 * dry);  // 갈래의 자리: 벌어진다
	float wide = mix(0.09, 0.30, dry);
	float band = 1.0 - smoothstep(wide * 0.35, wide, abs(v - open));
	float tear = smoothstep(0.12 + dry * 0.62, 0.28 + dry * 0.62, st * 0.5 + fi * 0.5);  // 마르며 갈라진다
	float on = step(0.0, t) * (1.0 - smoothstep(0.8, 1.0, dry)) * (1.0 - smoothstep(0.93, 1.0, v)) * smoothstep(0.0, 26.0, UV.x);
	vec4 o = vec4(0.0);
	float water = (1.0 - smoothstep(open - 0.1, open + 0.12, v)) * (1.0 - smoothstep(0.0, 0.55, dry)) * smoothstep(0.3, 0.55, st);
	o = over(o, body_col.rgb, water * 0.5 * on);
	float under = 1.0 - smoothstep(wide * 0.6, wide * 1.25, abs(v - open - 0.05));  // 흰 갈래 바깥의 짙은 쪽빛 받침
	o = over(o, deep_col.rgb, under * tear * 0.6 * on);
	COLOR = over(o, mix(core_col.rgb, hot_col.rgb, smoothstep(0.35, 0.6, fi)), band * tear * spray_a * on);
}
