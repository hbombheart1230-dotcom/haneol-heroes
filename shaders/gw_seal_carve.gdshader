shader_type canvas_item;
render_mode blend_premul_alpha;
// 정복자의 옥새 (ConquerorSealFx, 사용자 12-27 "너무 그냥 짜잔하고 나오는거 같은 느낌"): 판이 나타나는 게 아니라 내려침이 땅에 王을 눌러 새긴다.
// 옥새 그림 하나의 밝기 문턱으로 획을 뽑는다: 첫 쿵 = 어두운 음각, 쿵마다 깊어지며 가운데에서 바깥으로 금빛이 차고, 쾅에 번쩍인 뒤 식어 음각으로 남는다.
// 바닥 그림은 비쳐 보이고, 눌린 흙·그늘·밀려난 흙턱만 얹는다. VERTEX = 옥새 가운데에서의 px.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D seal_tex : filter_linear;  // 옥새 그림
uniform float half_px = 90.0;
uniform float seed = 0.0;
uniform float depth = 0.0;  // 새긴 깊이 (0 ~ 24)
uniform float fill = 0.0;   // 금빛이 찬 몫
uniform float flash = 0.0;  // 쾅의 번쩍임
uniform float cool = 0.0;   // 식은 몫 (1 = 어두운 음각만)
uniform float fade = 0.0;   // 걷힌 몫
uniform vec4 crop = vec4(0.158, 0.135, 0.7, 0.685);  // 그림에서 옥새 네모만
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 clay : source_color = vec4(0.47, 0.31, 0.18, 1.0);
uniform vec4 soil : source_color = vec4(0.36, 0.21, 0.1, 1.0);
uniform vec4 sand : source_color = vec4(0.72, 0.52, 0.28, 1.0);
uniform vec4 ember : source_color = vec4(0.42, 0.19, 0.05, 1.0);

varying vec2 px;

void vertex() {
	px = VERTEX;
}

float noise(vec2 p) {
	return texture(noise_tex, p + seed).r;
}

float h1(float v) {
	return fract(sin(v * 12.9898 + seed * 78.233) * 43758.5453);
}

// 큰 조각으로 꺾이는 가장자리 (-0.5 ~ 0.5)
float chip(float t, float step_px, float id) {
	float u = t / step_px + 40.0;
	float i = floor(u);
	return mix(h1(i + id), h1(i + 1.0 + id), u - i) - 0.5;
}

vec4 seal(vec2 p) {
	vec2 q = clamp(p / half_px, -1.0, 1.0);
	return textureLod(seal_tex, crop.xy + (q + 1.0) * 0.5 * crop.zw, 0.0);
}

// 새긴 획. 테두리는 조각마다 어긋나고 군데군데 끊긴다: 반듯한 네모로 안 보이게.
float carved(vec2 p) {
	float fr = smoothstep(0.8, 0.84, max(abs(p.x), abs(p.y)) / half_px);
	float keep = 1.0;
	if (fr > 0.0) {
		keep = mix(1.0, smoothstep(0.5, 0.58, noise(p / 95.0 + 0.4)), fr);
		p += fr * 9.0 * vec2(chip(p.y, 31.0, 7.0), chip(p.x, 37.0, 19.0));
	}
	vec2 q = p / half_px;
	vec4 s = textureLod(seal_tex, crop.xy + (clamp(q, -1.0, 1.0) + 1.0) * 0.5 * crop.zw, 0.0);
	return smoothstep(0.24, 0.36, s.g * s.a) * (1.0 - smoothstep(0.99, 1.03, max(abs(q.x), abs(q.y)))) * keep;
}

void over(inout vec4 o, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	o = o * (1.0 - a) + vec4(c * a, a);
}

void fragment() {
	vec2 p = px;
	vec4 o = vec4(0.0);
	float n = noise(p / 190.0) - 0.5;
	float fine = noise(p / 47.0) - 0.5;
	float deep = clamp(depth / 24.0, 0.0, 1.0);
	vec2 id = vec2(p.x < 0.0 ? 11.0 : 53.0, p.y < 0.0 ? 97.0 : 151.0);
	vec2 away = abs(p) - half_px - half_px * 0.42 * vec2(chip(p.y, half_px * 0.62, id.x), chip(p.x, half_px * 0.7, id.y));
	float d = max(away.x, away.y);
	float e = 2.5 + depth * 0.22;  // 획의 벽이 보이는 너비
	float c0 = carved(p);
	float r = length(p) / half_px;

	// 눌린 땅과 위쪽 벽의 그늘
	over(o, mix(clay.rgb, soil.rgb * 0.8, clamp(0.35 + 1.4 * fine + 0.8 * n + depth / 60.0, 0.0, 1.0)), (1.0 - smoothstep(-0.42 * half_px, 2.0, d + 0.55 * half_px * n + 18.0 * fine)) * (0.75 + 0.25 * (1.0 - smoothstep(0.5, 1.2, r))) * (0.62 + 0.12 * deep));  // 가장자리는 얼룩지며 바닥에 섞인다: 고르면 어두운 바닥에서 갈색 판으로 보인다
	if (d < 0.0) {
		over(o, pit.rgb * 0.8, 0.6 * smoothstep(0.42, 0.55, noise(p / 85.0 + 0.1)) * (1.0 - smoothstep(0.0, 3.0 + depth * 0.55, -d)) * smoothstep(0.2, -0.4, (p.y + 0.4 * p.x) / half_px));
	} else {  // 바깥으로 밀려 들린 흙조각: 군데군데만
		float w = max(3.0 + 9.0 * clamp(p.y / half_px, 0.0, 1.0) + 30.0 * chip(p.x + p.y, 37.0, 307.0) + 8.0 * chip(p.x - p.y, 17.0, 91.0), 0.0) * min(0.45 + deep, 1.0) * smoothstep(0.5, 0.58, noise(p / 75.0 + 0.6));
		float a = 1.0 - smoothstep(w - 1.5, w + 1.0, d);
		over(o, mix(sand.rgb * 1.05, soil.rgb, clamp(smoothstep(0.0, max(w, 1.0), d) + 1.6 * fine, 0.0, 1.0)), a);
		over(o, pit.rgb, a * 0.85 * smoothstep(w - 3.5, w - 1.0, d));
	}

	// 음각: 왼쪽 위 벽은 그늘, 오른쪽 아래 벽과 턱은 빛을 받는다
	over(o, sand.rgb * 1.15, (0.75 - 0.45 * smoothstep(0.8, 0.84, max(abs(p.x), abs(p.y)) / half_px)) * clamp(carved(p - vec2(1.4, 2.4)) - c0, 0.0, 1.0));
	float up = carved(p - vec2(0.45, 0.85) * e);
	if (c0 > 0.0) {
		over(o, mix(pit.rgb * 0.7, soil.rgb * 0.55, smoothstep(0.4, 0.7, noise(p / vec2(60.0, 14.0)))), c0 * 0.94);
		over(o, sand.rgb * 0.8, 0.8 * c0 * (1.0 - carved(p + vec2(0.36, 0.68) * e)));
		over(o, pit.rgb * 0.35, 0.95 * c0 * (1.0 - up));
	}

	// 금빛: 가운데에서 바깥으로 차오르고, 바깥부터 얼룩지며 식는다
	float reach = fill * 1.5;
	if (fill > 0.0 && cool < 1.0) {
		float ragged = 0.35 * (noise(p / 80.0 + 0.2) - 0.5) * step(fill, 0.999);
		float run = smoothstep(0.0, 0.1, reach - r - ragged);
		vec4 s = seal(p);
		vec3 gold = mix(s.rgb * 1.05, vec3(1.0, 0.9, 0.52), 0.75 * flash * smoothstep(0.2, 0.6, s.g));
		gold += vec3(0.35, 0.25, 0.08) * exp(-max(reach - r, 0.0) * 9.0) * step(fill, 0.999);
		float k = clamp(cool * 1.6 - 0.6 * (1.0 - clamp(r / 1.3, 0.0, 1.0)) - 0.5 * fine, 0.0, 1.0);
		gold = mix(min(gold, vec3(1.0)), ember.rgb, smoothstep(0.0, 0.55, k));
		over(o, gold, c0 * run * (1.0 - smoothstep(0.5, 1.0, k)) * (1.0 - 0.55 * (1.0 - up)));
		float halo = 0.25 * (carved(p + vec2(8.0, 3.0)) + carved(p + vec2(-8.0, -3.0)) + carved(p + vec2(-3.0, 8.0)) + carved(p + vec2(3.0, -8.0)));
		over(o, vec3(1.0, 0.66, 0.18), halo * (1.0 - c0) * smoothstep(0.0, 0.15, reach - r) * (0.1 + 0.4 * flash) * (1.0 - min(cool * 2.0, 1.0)));
	}
	COLOR = o * (1.0 - smoothstep(0.35, 1.0, fade + n * 0.5 * step(0.001, fade)));
}
