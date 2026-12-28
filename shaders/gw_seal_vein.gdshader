shader_type canvas_item;
render_mode blend_premul_alpha;
// 정복자 '깊은 옥새' (DeepSealFx, 35): 가운데 옥새의 모서리에서 적의 발밑까지 달려가는 금 하나와, 그 끝에서 꺼진 땅. 그리기 한 번.
// 금 = 뇌진격의 금 그림(quake_crack_strip): 어두운 속에 금빛이 차 달려간 뒤 식는다. UV.x 0~1.
// 꺼진 땅 = UV.x 2~4 (가운데 3), UV.y 0~1: 몸이 박히는 구멍과 그 둘레의 내려앉은 비탈.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float seed = 0.0;
uniform float run = 0.0;    // 금이 달려간 몫 (0 ~ 1)
uniform float sunk = 0.0;   // 땅이 꺼진 몫
uniform float hole = 0.0;   // 구멍이 벌어진 몫 (몸이 도로 올라서면 좁아진다)
uniform float cool = 0.0;   // 금빛이 식은 몫
uniform float fade = 0.0;   // 걷힌 몫
uniform float grow = 1.0;   // 이 그림의 u가 끝나는 데
uniform vec2 pit_px = vec2(100.0, 56.0);  // 비탈 끝까지 (반 너비, 반 높이)
uniform vec2 from_way = vec2(-1.0, 0.0);  // 금이 온 쪽
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 soil : source_color = vec4(0.36, 0.21, 0.1, 1.0);
uniform vec4 sand : source_color = vec4(0.72, 0.52, 0.28, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.76, 0.2, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.66, 1.0);
uniform vec4 ember : source_color = vec4(0.42, 0.19, 0.05, 1.0);

float h1(float v) {
	return fract(sin(v * 12.9898 + seed * 78.233) * 43758.5453);
}

float chip(float t, float step_px, float id) {
	float u = t / step_px + 40.0;
	float i = floor(u);
	return mix(h1(i + id), h1(i + 1.0 + id), u - i) - 0.5;
}

void over(inout vec4 o, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	o = o * (1.0 - a) + vec4(c * a, a);
}

void fragment() {
	vec4 o = vec4(0.0);
	float n;
	if (UV.x < 1.5) {
		vec4 t = texture(TEXTURE, UV);
		float at = UV.x / grow;
		n = texture(noise_tex, UV * vec2(1.3, 0.3) + seed).r - 0.5;
		float shown = 1.0 - smoothstep(run - 0.05, run + 0.01, at + 0.06 * n);
		float dark = (1.0 - smoothstep(0.1, 0.3, dot(t.rgb, vec3(0.3, 0.59, 0.11)))) * smoothstep(0.5, 0.95, t.a);
		over(o, mix(t.rgb, sand.rgb * (0.4 + t.g), 0.6), t.a);
		float left = clamp(1.0 - cool * 1.5 + 0.5 * at, 0.0, 1.0);  // 옥새 쪽부터 식고 적 쪽이 마지막
		vec3 lava = mix(gold.rgb, hot.rgb, max(exp(-max(run - at, 0.0) * 7.0) * (1.0 - cool), 0.35 * smoothstep(0.0, 0.3, n)));
		over(o, mix(ember.rgb, lava, smoothstep(0.15, 0.7, left)), dark * left * 0.95);
		o *= shown;
	} else {
		vec2 q = vec2(UV.x - 3.0, UV.y * 2.0 - 1.0);
		vec2 p = q * pit_px;
		float side = atan(q.y, q.x);
		n = texture(noise_tex, p / 120.0 + seed).r - 0.5;
		// 비탈: 둥근 테가 아니라 꺾인 조각으로 들쭉날쭉하게 내려앉는다. 안쪽(위)이 그늘, 바깥 턱(아래)이 빛
		float r = length(q) + 0.42 * chip(side * 40.0, 41.9, 71.0) + 0.3 * n;
		float dish = (1.0 - smoothstep(0.62, 0.7, r)) * sunk;
		over(o, pit.rgb, dish * (0.42 + 0.28 * (1.0 - smoothstep(-0.5, 0.3, q.y))));
		over(o, sand.rgb, 0.7 * sunk * smoothstep(0.52, 0.6, r) * (1.0 - smoothstep(0.62, 0.7, r)) * smoothstep(0.05, 0.5, q.y));
		over(o, soil.rgb * 0.6, 0.7 * sunk * smoothstep(0.5, 0.58, r) * (1.0 - smoothstep(0.62, 0.7, r)) * (1.0 - smoothstep(-0.4, 0.0, q.y)));
		// 몸이 박힌 구멍
		float h = length(q * vec2(2.0, 2.3)) - hole * (1.0 + 0.7 * chip(side * 40.0, 31.4, 211.0));
		over(o, sand.rgb, 0.85 * smoothstep(0.0, 0.05, h) * (1.0 - smoothstep(0.1, 0.2, h)) * smoothstep(0.05, 0.3, q.y) * hole);
		over(o, pit.rgb * 0.6, (1.0 - smoothstep(0.0, 0.07, h)) * step(0.01, hole));
		// 금빛이 온 쪽에서 구멍으로 흘러든다 (테를 두르지 않는다)
		float way = dot(normalize(q + vec2(0.0001)), from_way);
		float pour = smoothstep(0.72, 0.98, way + 0.5 * n) * smoothstep(-0.25, 0.05, h) * (1.0 - smoothstep(0.55, 0.75, r));
		over(o, mix(ember.rgb, mix(gold.rgb, hot.rgb, 0.4 * (1.0 - cool)), 1.0 - cool), pour * sunk * (1.0 - smoothstep(0.6, 1.0, cool)));
	}
	COLOR = o * (1.0 - smoothstep(0.35, 1.0, fade + n * 0.5 * step(0.001, fade)));
}
