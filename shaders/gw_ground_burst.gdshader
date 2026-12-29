shader_type canvas_item;
render_mode blend_premul_alpha;
// 벌어진 금에서 터져 나오는 흙 (GwGroundBurst, 37): 땅은 평평하게 있고, 밑이 굵고 끝이 갈라지는 붓 획들이 금에서 치솟았다가 끝부터 부서져 떨어진다.
// 색은 뿌리가 놓인 자리의 바닥색 (나무 갑판은 쪼개진 나무 속). 새 색 없음.
// VERTEX = 획의 뿌리 (px), UV = (뿌리 0 → 끝 1, 가로 -1 ~ 1), COLOR = (키 / HIGH, 너비 / WIDE, 기울기 / PI + 0.5, 나오는 때 / LATE), CUSTOM0 = (제멋대로 값, 갈래 0 획 · 1 부스러기, 금에 붙는 몫, 휨).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
#include "res://shaders/gw_floor.gdshaderinc"
uniform float t = 0.0;
uniform float peak = 0.12;   // 정점 (초)
uniform float stand = 0.18;  // 끝부터 부서지기 시작하는 때
uniform float gone = 0.48;   // 다 부서진 때
uniform float wood = 0.0;    // 그 바닥이 나무 갑판
uniform vec4 timber : source_color = vec4(0.46, 0.31, 0.2, 1.0);
uniform vec4 soil : source_color = vec4(0.5, 0.35, 0.2, 1.0);
uniform float loose = 0.0;   // 정복자의 땅과 같은 칸 (gw_quake_plate의 spot과 같은 셈): 획의 뿌리가 그려진 금에 놓인다
uniform float seed = 0.0;
uniform float cell = 86.0;

const float HIGH = 400.0;
const float WIDE = 130.0;
const float LATE = 0.4;

varying flat vec4 own;  // 나온 뒤 흐른 시간, 키, 너비, 제멋대로 값
varying flat float bit;
varying flat vec3 dirt;
varying vec2 at;

float shift(float row) {
	return loose > 0.5 ? 0.5 * mod(row, 2.0) : 0.0;
}

vec2 spot(vec2 c) {
	if (loose > 0.5) {
		vec2 p = c + seed * vec2(37.7, 17.3);
		vec3 a = fract(p.xyx * vec3(0.1031, 0.103, 0.0973));
		a += dot(a, a.yzx + 33.33);
		return 0.25 + 0.5 * abs(fract((a.xx + a.yz) * a.zy) * 2.0 - 1.0) + vec2(shift(c.y), 0.0);
	}
	return 0.12 + 0.76 * fract(sin(vec2(dot(c, vec2(12.9898, 78.233)) + seed * 37.7, dot(c, vec2(39.346, 11.135)) + seed * 17.3)) * 43758.5453);
}

// 이 자리에서 가장 가까운 금 위의 자리.
vec2 on_crack(vec2 p) {
	vec2 size = vec2(cell, cell * 0.8);
	vec2 u = p / size + seed * 19.0;
	vec2 g = floor(u);
	float f1 = 1e9;
	float f2 = 1e9;
	vec2 a = vec2(0.0);
	vec2 b = vec2(1.0, 0.0);
	for (int i = 0; i < 9; i++) {
		float row = g.y + float(i / 3) - 1.0;
		vec2 c = vec2(floor(u.x - shift(row)) + float(i % 3) - 1.0, row);
		vec2 v = (c + spot(c) - u) * size;
		float d = dot(v, v);
		if (d < f1) {
			f2 = f1;
			b = a;
			f1 = d;
			a = v;
		} else if (d < f2) {
			f2 = d;
			b = v;
		}
	}
	vec2 n = normalize(b - a + vec2(0.001));
	return p + n * dot((a + b) * 0.5, n);
}

vec3 look(vec2 p) {
	vec3 c = (ground(p) + ground(p + vec2(23.0, 11.0)) + ground(p + vec2(-19.0, 17.0)) + ground(p + vec2(7.0, -26.0))) * 0.25;
	float y = dot(c, LUMA);
	vec3 inside = mix(soil.rgb, timber.rgb, wood);
	c = mix(c, inside * (y / dot(inside, LUMA)), mix(0.45, 0.94, wood));  // 드러난 속: 흙은 그 바닥색에 흙빛 조금, 나무는 물들지 않은 속살
	return c * max(1.0, mix(0.24, 0.36, wood) / max(y, 0.02));  // 밤 무대에서도 보일 만큼
}

void vertex() {
	float a = t - COLOR.a * LATE;
	vec2 root = VERTEX;
	if (CUSTOM0.z > 0.5) {
		root = on_crack(root);
	}
	own = vec4(a, COLOR.r * HIGH, COLOR.g * WIDE, CUSTOM0.x);
	bit = CUSTOM0.y;
	at = UV;
	dirt = look(root);
	float tilt = (COLOR.b - 0.5) * PI;
	vec2 way = vec2(sin(tilt), -cos(tilt));
	vec2 out_way = vec2(-way.y, way.x);
	if (a <= 0.0 || a >= gone + 0.1) {
		VERTEX = root;
	} else if (bit > 0.5) {  // 부스러기: 튀어 나가 제 무게로 떨어진다
		float speed = own.y * 6.0;
		vec2 v = way * speed;
		vec2 p = root + v * a + vec2(0.0, 1900.0 * a * a);
		vec2 dir = normalize(v + vec2(0.0, 3800.0 * a));
		VERTEX = p + dir * (at.x - 0.5) * own.z * mix(1.3, 2.6, wood) + vec2(-dir.y, dir.x) * at.y * own.z * mix(0.45, 0.2, wood);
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
		if (bit > 0.5) {
			float n = texture(noise_tex, at * 0.34 + rnd * 9.0).r;
			a = smoothstep(0.0, 0.25, 1.0 - length(vec2(k * 2.0 - 1.0, x)) - 1.7 * (n - 0.3)) * (1.0 - smoothstep(0.35, 0.75, left));
			c = dirt * (0.55 + 0.7 * rnd);
		} else {
			vec2 p = vec2(x * own.z, k * own.y);
			float hair = texture(noise_tex, p / mix(vec2(170.0, 520.0), vec2(95.0, 1500.0), wood) + rnd * vec2(7.0, 3.0)).r;  // 털 자국: 획을 따라 길게
			float broad = texture(noise_tex, vec2(x * 0.3 + rnd * 13.0, p.y / 900.0 + rnd)).r;
			float lobe = texture(noise_tex, vec2(x * 0.34 + rnd * 11.0, k * 0.06 + rnd * 4.0)).r;
			float clod = texture(noise_tex, p / vec2(95.0, 125.0) + rnd * vec2(5.0, -1.0)).r;
			float fine = texture(noise_tex, p / vec2(40.0, 60.0) + rnd * vec2(2.0, 0.0)).r;
			float grit = mix(clod, fine, 0.3);  // 흙은 덩이로, 나무는 결을 따라 뜯긴다
			grit = mix(grit, 0.5 * (hair + grit), 0.7 * wood);
			float len = (mix(0.42, 0.36, wood) + mix(0.72, 0.8, wood) * smoothstep(0.3, 0.7, lobe)) * (1.0 - 0.4 * x * x);  // 갈래마다 끝나는 데가 달라 끝이 갈라진다
			a = smoothstep(0.0, 0.07, len - k + (grit - 0.5) * mix(0.95, 0.6, wood));
			a *= smoothstep(0.0, 0.1, 1.0 - abs(x) - mix(1.25, 0.75, wood) * (grit - 0.25) * (0.35 + k));
			a *= smoothstep(0.0, 0.09, mix(grit, hair, 0.45) - mix(mix(0.12, -0.1, wood), mix(0.5, 0.47, wood), smoothstep(mix(0.1, 0.35, wood), 1.05, k)));  // 끝으로 갈수록 먹이 마른다
			a *= smoothstep(0.0, 0.08, k - 0.09 * fine);  // 밑동은 금 속으로 잠긴다
			a *= smoothstep(0.0, 0.12, grit + 0.95 * (1.0 - k) - 0.25 - 1.55 * left);  // 끝부터 부서진다
			float side = 0.5 - 0.5 * x * sign(rnd - 0.5);
			float lit = smoothstep(0.36, 0.64, mix(0.4 * hair + 0.32 * broad + 0.28 * clod, 0.5 * hair + 0.38 * broad + 0.12 * clod, wood));
			float tone = mix(0.34, 1.18, lit * (0.5 + 0.7 * side)) * mix(0.45, 1.0, smoothstep(0.0, 0.3, k));
			c = dirt * mix(0.22, tone, smoothstep(0.25, 0.9, a));  // 가장자리의 가는 먹
			c = mix(c, dirt * 1.7, 0.8 * smoothstep(0.52, 0.66, hair) * smoothstep(0.12, 0.45, k) * smoothstep(0.3, 0.75, side) * smoothstep(0.3, 0.45, fine) * mix(smoothstep(0.42, 0.55, clod), 1.0, wood));  // 마른 붓이 스친 밝은 결
		}
	}
	COLOR = vec4(c * a, a);
}
