shader_type canvas_item;
render_mode blend_premul_alpha;
// 비처럼 떨어져 꽂히는 것 (BossHitFx, 30): 살·창은 비스듬히 떨어져 땅에 박혀 떨다가 바래고, 철환·먹비는 줄기만 남기고 땅에서 끝난다.
// 그물 (BossHitMesh.shots): VERTEX = (옆 -1·1, 땅 끝 0 → 뒤끝 1), UV.x = 4 × 벌. COLOR: r = 방향, g = 멀리, b = 늦음·기움, a = 길이.
// INSTANCE_CUSTOM: x = 태어난 때, y = 벌, w = 수명 초. 단위 = 판정 반지름.

uniform float now = 0.0;
uniform vec4 dark : source_color = vec4(0.3, 0.2, 0.12, 1.0);
uniform vec4 light : source_color = vec4(0.95, 0.85, 0.65, 1.0);
uniform vec4 feather : source_color = vec4(0.95, 0.92, 0.85, 1.0);
uniform vec4 ink : source_color = vec4(0.06, 0.04, 0.03, 1.0);
uniform int kind = 1;  // 1 살 (깃), 2 창 (굵은 자루), 3 줄기 (철환·먹비: 박히지 않음)
uniform float tall = 0.7;
uniform float wide = 0.05;
uniform float lean = 0.35;
uniform float squash = 0.8;
uniform float scatter = 0.12;  // 첫 발과 끝 발의 틈 (초)
uniform float order = 0.0;  // 1 = 가운데부터 차례로 (미리 떨어지는 것)

varying flat float life;
varying flat float t;
varying flat float k;
varying float side;
varying float s;

const float FALL = 0.06;

void vertex() {
	float age = mod(now - INSTANCE_CUSTOM.x + 8.0, 4.0);
	life = INSTANCE_CUSTOM.w;
	t = age - mix(COLOR.b, COLOR.g, order) * scatter;
	k = age / max(life, 0.01);
	side = VERTEX.x;
	s = VERTEX.y;
	float far = 0.95 * sqrt(COLOR.g);
	vec2 land = vec2(cos(COLOR.r * TAU), sin(COLOR.r * TAU) * squash) * far;
	float shake = kind == 3 ? 0.0 : 0.12 * sin(t * 70.0) * exp(-t * 11.0) * step(FALL, t);
	vec2 dir = normalize(vec2(lean + (COLOR.b - 0.5) * 0.3 + shake, 1.0));
	float up = max(FALL - t, 0.0) * 26.0;
	float len = tall * (0.75 + 0.5 * COLOR.a) * (kind == 3 ? clamp(1.0 - (t - FALL) / 0.05, 0.0, 1.0) : 1.0);
	vec2 p = land - dir * (up + len * s) + vec2(dir.y, -dir.x) * side * wide;
	bool on = abs(UV.x / 4.0 - INSTANCE_CUSTOM.y) < 0.5 && age < life && t > 0.0;
	VERTEX = on ? p : vec2(0.0);
}

void fragment() {
	float x = abs(side);
	float w;
	vec3 c;
	if (kind == 3) {
		float head = 1.0 - min(s / 0.13, 1.0);  // 땅 쪽 끝은 물방울처럼 둥글게
		w = 0.9 * pow(1.0 - s, 0.8) * sqrt(max(1.0 - head * head, 0.0));
		c = mix(light.rgb, dark.rgb, smoothstep(0.0, 0.75, s));
	} else {
		float shaft = kind == 2 ? 0.5 : 0.26;
		float vane = kind == 1 ? smoothstep(0.62, 0.72, s) * (1.0 - smoothstep(0.93, 1.0, s)) : 0.0;
		w = mix(shaft, 0.95 - 0.25 * smoothstep(0.72, 0.95, s), vane);
		c = mix(dark.rgb, light.rgb, 1.0 - smoothstep(-0.25, 0.35, side / max(shaft, 0.01)));
		c = mix(c, feather.rgb * (0.82 + 0.18 * step(side, 0.0)), vane * step(shaft * 0.8, x));
	}
	float aa = fwidth(side) + 0.04;
	float cover = 1.0 - smoothstep(w - aa, w, x);
	if (kind != 3) {
		c = mix(c, ink.rgb, smoothstep(w - aa - 0.2, w - aa, x));
	}
	float a = cover * (1.0 - smoothstep(0.62, 0.98, k));
	COLOR = vec4(c * a, a);
}
