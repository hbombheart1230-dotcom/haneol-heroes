shader_type canvas_item;
render_mode blend_premul_alpha;
// 벌어진 금에서 터져 나오는 흙 (GwGroundBurst, 37): 땅은 평평하게 있고, 밑이 굵고 끝이 갈라지는 붓 획들이 금에서 치솟았다가 끝부터 부서져 떨어진다.
// 색은 뿌리가 놓인 자리의 바닥색 (나무 갑판은 먹이 섞인 흙빛). 붓은 어느 바닥에서나 하나. 새 색 없음.
// VERTEX = 획의 뿌리 (px), UV = (뿌리 0 → 끝 1, 가로 -1 ~ 1), COLOR = (키 / HIGH, 너비 / WIDE, 기울기 / PI + 0.5, 나오는 때 / LATE), CUSTOM0 = (제멋대로 값, -, -, 휨).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
#include "res://shaders/gw_floor.gdshaderinc"
uniform float t = 0.0;
uniform float peak = 0.12;   // 정점 (초)
uniform float stand = 0.18;  // 끝부터 부서지기 시작하는 때
uniform float gone = 0.48;   // 다 부서진 때
uniform float wood = 0.0;    // 그 바닥이 나무 갑판
uniform vec4 timber : source_color = vec4(0.45, 0.35, 0.24, 1.0);  // 갑판에서: 덜 붉은 흙빛
uniform vec4 soil : source_color = vec4(0.5, 0.35, 0.2, 1.0);

const float HIGH = 400.0;
const float WIDE = 130.0;
const float LATE = 0.8;

varying flat vec4 own;  // 나온 뒤 흐른 시간, 키, 너비, 제멋대로 값
varying flat vec3 dirt;
varying vec2 at;

vec3 look(vec2 p) {
	vec3 c = (ground(p) + ground(p + vec2(23.0, 11.0)) + ground(p + vec2(-19.0, 17.0)) + ground(p + vec2(7.0, -26.0))) * 0.25;
	float y = dot(c, LUMA);
	vec3 inside = mix(soil.rgb, timber.rgb, wood);
	c = mix(c, inside * (y / dot(inside, LUMA)), mix(0.45, 0.94, wood));  // 드러난 속: 흙은 그 바닥색에 흙빛 조금, 갑판은 물들지 않은 흙빛
	c *= mix(0.82, 1.0, wood);  // 흙은 그 바닥보다 한 단계 짙어야 밝은 땅에서도 읽힌다
	return c * max(1.0, mix(0.24, 0.33, wood) / max(dot(c, LUMA), 0.02));  // 밤 무대에서도 보일 만큼
}

void vertex() {
	float a = t - COLOR.a * LATE;
	vec2 root = VERTEX;
	own = vec4(a, COLOR.r * HIGH, COLOR.g * WIDE, CUSTOM0.x);
	at = UV;
	dirt = look(root);
	float tilt = (COLOR.b - 0.5) * PI;
	vec2 way = vec2(sin(tilt), -cos(tilt));
	vec2 out_way = vec2(-way.y, way.x);
	if (a <= 0.0 || a >= gone + 0.1) {
		VERTEX = root;
	} else {
		float g = 1.0 - pow(1.0 - min(a / peak, 1.0), 3.4);
		float fall = max(a - peak, 0.0);
		float k = at.x;
		float len = own.y * g;
		vec2 p = root + way * len * k + vec2(sign(tilt + 0.001), 0.0) * CUSTOM0.w * len * k * k;
		p.y += k * k * 900.0 * fall * fall;
		p.x += sign(tilt) * k * 60.0 * fall;
		float w = own.z * 0.5 * mix(0.8, 1.35, k) * (1.0 + 0.45 * exp(-k * 10.0));
		VERTEX = p + out_way * at.y * w;
	}
}

void fragment() {
	float k = at.x;
	float x = at.y;
	float a = 0.0;
	vec3 c = dirt;
	float rnd = own.w;
	if (own.x > 0.0) {
		float left = clamp((own.x - stand) / (gone - stand), 0.0, 1.0);
		vec2 p = vec2(x * own.z, k * own.y);
		float hair = texture(noise_tex, p / vec2(170.0, 520.0) + rnd * vec2(7.0, 3.0)).r;  // 털 자국: 획을 따라 길게
		float broad = texture(noise_tex, vec2(x * 0.3 + rnd * 13.0, p.y / 900.0 + rnd)).r;
		float lobe = texture(noise_tex, vec2(x * 0.34 + rnd * 11.0, k * 0.06 + rnd * 4.0)).r;
		float clod = texture(noise_tex, p / vec2(95.0, 125.0) + rnd * vec2(5.0, -1.0)).r;
		float fine = texture(noise_tex, p / vec2(40.0, 60.0) + rnd * vec2(2.0, 0.0)).r;
		float grit = mix(clod, fine, 0.3);  // 덩이로 뜯긴다
		float len = (0.42 + 0.72 * smoothstep(0.3, 0.7, lobe)) * (1.0 - 0.4 * x * x);  // 갈래마다 끝나는 데가 달라 끝이 갈라진다
		a = smoothstep(0.0, 0.07, len - k + (grit - 0.5) * 0.95);
		float brink = 1.0 - abs(x) - 1.25 * (grit - 0.25) * (0.35 + k);  // 뜯긴 옆 가장자리까지
		a *= smoothstep(0.0, 0.1, brink);
		a *= smoothstep(0.0, 0.09, mix(grit, hair, 0.45) - mix(0.12, 0.5, smoothstep(0.1, 1.05, k)));  // 끝으로 갈수록 먹이 마른다
		a *= smoothstep(0.0, 0.08, k - 0.09 * fine);  // 밑동은 금 속으로 잠긴다
		a *= smoothstep(0.0, 0.12, grit + 0.95 * (1.0 - k) - 0.25 - 1.55 * left);  // 끝부터 부서진다
		float side = 0.5 - 0.5 * x * sign(rnd - 0.5);
		float lit = smoothstep(0.36, 0.64, 0.4 * hair + 0.32 * broad + 0.28 * clod);
		float tone = mix(0.34, 1.18, lit * (0.5 + 0.7 * side)) * mix(0.45, 1.0, smoothstep(0.0, 0.3, k));
		float rim = wood * smoothstep(0.6, 0.75, side) * smoothstep(0.1, 0.3, k) * (1.0 - smoothstep(0.1, 0.2, brink)) * smoothstep(0.3, 0.5, hair);  // 어두운 갑판: 밝은 쪽 가장자리만 가늘게 산다
		c = dirt * mix(mix(0.22, 1.7, rim), mix(tone, 1.7, rim), smoothstep(0.25, 0.9, a));  // 가장자리의 가는 먹
		c = mix(c, dirt * 1.7, 0.8 * smoothstep(0.52, 0.66, hair) * smoothstep(0.12, 0.45, k) * smoothstep(0.3, 0.75, side) * smoothstep(0.3, 0.45, fine) * smoothstep(0.42, 0.55, clod));  // 마른 붓이 스친 밝은 결
	}
	COLOR = vec4(c * a, a);
}
