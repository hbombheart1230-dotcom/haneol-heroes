shader_type canvas_item;
render_mode blend_premul_alpha;
// 정복자의 옥새 (ConquerorSealFx · DeepSealFx, 사용자 12-27 "너무 그냥 짜잔하고 나오는거 같은 느낌"): 판이 나타나는 게 아니라 내려침이 땅에 王을 눌러 새긴다.
// 옥새 그림 하나의 밝기 문턱으로 획을 뽑는다: 첫 쿵 = 어두운 음각, 쿵마다 깊어지며 가운데에서 바깥으로 금빛이 차고, 쾅에 번쩍인 뒤 식어 음각으로 남는다.
// 바닥 그림은 비쳐 보이고, 획 둘레의 그늘과 밀려난 흙조각만 얹는다. 王을 두른 네모 테두리도 같은 새김이다. VERTEX = 옥새 가운데에서의 px.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D seal_tex : filter_linear;  // 옥새 그림
uniform float half_px = 90.0;
uniform float flat_y = 1.0;  // 땅에 누운 몫 (깊은 옥새)
uniform vec4 socket = vec4(0.0);  // 깊은 옥새: 몸이 박힌 구멍의 자리 xy, 반 너비, 벌어진 몫
uniform float gorge = 0.0;  // 깊은 옥새: 네모째 한 층 꺼진 몫 (0 = 기본 옥새 그대로). 획의 벽이 높아지고 금빛은 바닥에만 고인다
uniform float round_hero = 0.0;  // 1 = 영웅이 가운데에 선다: 王의 위 두 획을 옆과 위로 늘려 몸 둘레로 나오게 (아랫획과 기둥은 그대로)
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
	px = VERTEX / vec2(1.0, flat_y);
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

// 그림에서 이 자리에 올 데 (half_px의 몫)
vec2 glyph(vec2 q) {
	if (round_hero < 0.5 || max(abs(q.x), abs(q.y)) > 0.78) {
		return q;
	}
	float wide = 1.0 - smoothstep(0.12, 0.3, q.y);
	float side = max(abs(q.x) - 0.1, 0.0);
	return vec2(sign(q.x) * (min(abs(q.x), 0.1) + side * mix(1.0, 0.6, wide)), q.y * (q.y < 0.0 ? 0.82 : 1.0));
}

vec4 seal(vec2 p) {
	vec2 q = clamp(glyph(p / half_px), -1.0, 1.0);
	return textureLod(seal_tex, crop.xy + (q + 1.0) * 0.5 * crop.zw, 0.0);
}

// 王의 획만 (그림의 테두리와 새는 뺀다)
float stroke(vec2 p) {
	vec2 q = glyph(p / half_px);
	vec4 s = seal(p);
	return smoothstep(0.24, 0.36, s.g * s.a) * step(max(abs(p.x), abs(p.y)), 0.8 * half_px) * (1.0 - step(0.42, q.x) * step(q.y, -0.42));
}

// 도장 테두리의 가운데 줄까지 (half_px의 몫)
float box(vec2 p) {
	vec2 a = abs(p) / half_px - 0.84;
	return length(max(a, vec2(0.0))) + min(max(a.x, a.y), 0.0) - 0.05;
}

// 도장 테두리 (사용자 12-27 "네모칸도 해줘야지"): 王 획의 0.7배 굵기로 네 변이 이어진다. 굵기가 조금씩 변하고, 두 군데 이가 빠지고, 모서리마다 다르게 닳았다.
float frame(vec2 p) {
	float d = abs(box(p));
	if (d > 0.12) {
		return 0.0;
	}
	bool flat_side = abs(p.y) > abs(p.x);
	vec2 along = flat_side ? p : p.yx;
	vec2 q = p / half_px;
	float side = flat_side ? sign(p.y) : 3.0 * sign(p.x);
	float w = 0.076 + 0.045 * (noise(along / vec2(170.0, 26.0) + 0.7) - 0.5) + 0.045 * chip(along.x, half_px * 0.42, side * 17.0);
	float bite = min(length((q - vec2(1.0, -0.34)) * vec2(1.0, 1.3)), length((q - vec2(-0.5, 1.0)) * vec2(1.2, 1.0)));
	float cut = smoothstep(0.055, 0.085, bite + 0.06 * (noise(p / 40.0) - 0.5));
	vec2 worn = 1.0 - abs(q);  // 모서리 끝이 비스듬히 닳는다 (자리마다 다르게)
	cut *= smoothstep(0.0, 0.03, worn.x + worn.y - 0.05 - 0.11 * h1(sign(q.x) + 3.0 * sign(q.y)) + 0.05 * (noise(p / 60.0) - 0.5));
	float dry = 1.0 - 0.85 * smoothstep(0.68, 0.76, noise(along / vec2(210.0, 15.0) + 0.3));
	return (1.0 - smoothstep(w - 0.018, w + 0.012, d)) * cut * dry;
}

// 새긴 데: 王과 테두리가 한 도장이라 같은 순간에 파이고 같은 깊이다.
float carved(vec2 p) {
	return max(stroke(p), frame(p));
}

// 획을 벽만큼 민 것: 테두리는 가늘어 벽도 낮다
float walls(vec2 p, vec2 off) {
	return max(stroke(p + off), frame(p + off * mix(1.0, 0.55, gorge)));
}

void over(inout vec4 o, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	o = o * (1.0 - a) + vec4(c * a, a);
}

void fragment() {
	vec2 p = px - vec2(0.0, 12.0 * gorge);  // 네모째 내려앉는다
	float far = max(abs(p.x), abs(p.y));
	if (far > half_px * 1.21 + 33.0 + 26.0 * gorge) {  // 흙조각도 안 닿는 빈 데는 재지 않는다
		discard;
	}
	vec4 o = vec4(0.0);
	float n = noise(p / 190.0) - 0.5;
	float fine = noise(p / 47.0) - 0.5;
	float deep = clamp(depth / 24.0, 0.0, 1.0);
	vec2 id = vec2(p.x < 0.0 ? 11.0 : 53.0, p.y < 0.0 ? 97.0 : 151.0);
	vec2 away = abs(p) - half_px - half_px * 0.14 * (vec2(chip(p.y, half_px * 0.62, id.x), chip(p.x, half_px * 0.7, id.y)) + 0.5);
	float d = max(away.x, away.y);
	float e = (2.5 + depth * 0.22) * (1.0 + 0.8 * gorge);  // 획의 벽이 보이는 너비
	float c0 = carved(p);
	float edge = smoothstep(0.78, 0.81, far / half_px);  // 1 = 테두리
	float r = mix(length(p) / half_px, min(abs(p.x), abs(p.y)) / half_px * 1.15, edge);  // 금빛이 닿는 차례: 王은 가운데에서, 테두리는 네 변의 가운데에서 모서리로 함께

	// 획 바로 둘레만 눌려 어두워진다. 그 사이는 바닥 그대로: 바닥을 칠하면 네모난 흙판으로 보인다 (메인 12-27)
	float ring = 11.0 + 0.22 * depth;
	float close = 0.0;
	if (far < half_px * 0.8 + ring) {  // 테두리 밖에서는 획이 안 닿는다
		for (int i = 0; i < 6; i++) {
			float t = float(i) * TAU / 6.0;
			close += stroke(p + ring * vec2(cos(t), sin(t)));
		}
		for (int i = 0; i < 3; i++) {
			float t = float(i) * TAU / 3.0 + 0.4;
			close += stroke(p + 0.45 * ring * vec2(cos(t), sin(t)));
		}
		close /= 9.0;
	}
	float rim = 0.9 * (1.0 - smoothstep(0.06, 0.06 + 0.75 * ring / half_px, abs(box(p)) + 0.12 * fine));  // 테두리 둘레의 그늘
	over(o, mix(soil.rgb * 0.75, pit.rgb, clamp(0.3 + 1.2 * fine + depth / 60.0, 0.0, 1.0)), max(smoothstep(0.0, 0.5, close + 0.25 * fine * step(0.001, close)), rim) * (0.6 + 0.15 * deep));
	if (d >= 0.0) {  // 바깥으로 밀려 들린 흙조각: 군데군데만
		float w = max(3.0 + 9.0 * clamp(p.y / half_px, 0.0, 1.0) + 30.0 * chip(p.x + p.y, 37.0, 307.0) + 8.0 * chip(p.x - p.y, 17.0, 91.0), 0.0) * min(0.45 + deep, 1.0) * smoothstep(0.56, 0.62, noise(p / 260.0 + 0.6));
		float a = 1.0 - smoothstep(w - 1.5, w + 1.0, d);
		over(o, mix(sand.rgb * 1.05, soil.rgb, clamp(smoothstep(0.0, max(w, 1.0), d) + 1.6 * fine, 0.0, 1.0)), a);
		over(o, pit.rgb, a * 0.85 * smoothstep(w - 3.5, w - 1.0, d));
	}

	if (gorge > 0.0) {  // 네모가 한 층 꺼졌다: 뒤(위)와 옆에 무너진 흙벽이 층지고, 안쪽 뒤와 왼쪽에 그늘이 진다
		float brink = half_px * 0.93;
		float tall = gorge * max(46.0 + 20.0 * chip(p.x, half_px * 0.3, 401.0) + 6.0 * chip(p.x, 13.0, 433.0), 0.0);
		float back = -brink - p.y;  // 뒤 벽에서 위로 간 px
		float side = abs(p.x) - brink;
		float thick = gorge * max(13.0 + 12.0 * chip(p.y, half_px * 0.34, p.x < 0.0 ? 457.0 : 479.0) + 4.0 * chip(p.y, 11.0, 503.0), 0.0);
		float strata = noise(vec2(p.x / 150.0, p.y / 22.0) + 0.4) - 0.5;
		float grit = noise(p / 30.0) - 0.5;
		float in_side = smoothstep(-1.5, 1.0, thick * clamp(back / max(tall, 1.0), 0.0, 1.0) - side);
		float wall = smoothstep(-1.0, 1.0, back) * (1.0 - smoothstep(tall - 1.0, tall + 1.0, back)) * in_side;
		float k = clamp(back / max(tall, 1.0), 0.0, 1.0);
		float step_at = 0.48 + 0.3 * chip(p.x, 29.0, 521.0);
		over(o, mix(pit.rgb * 0.8, soil.rgb, clamp(k + 0.9 * strata + 0.5 * grit, 0.0, 1.0) * mix(0.55, 1.0, step(step_at, k))), wall);
		over(o, sand.rgb * 0.75, 0.8 * wall * (1.0 - smoothstep(0.0, 2.5, abs(back - tall * step_at))) * smoothstep(-0.12, 0.05, grit));
		over(o, sand.rgb * 1.1, 0.9 * wall * smoothstep(tall - 3.5, tall - 1.5, back) * smoothstep(-0.2, 0.0, grit));
		float flank = smoothstep(-1.0, 1.0, side) * (1.0 - smoothstep(thick - 1.0, thick + 1.0, side)) * step(back, 0.0) * step(p.y, brink);
		over(o, p.x < 0.0 ? mix(pit.rgb, soil.rgb * 0.6, clamp(0.4 + strata, 0.0, 1.0)) : soil.rgb * (1.0 + strata), flank);
		over(o, sand.rgb, 0.7 * flank * smoothstep(thick - 3.0, thick - 1.0, side));
		if (far < brink) {
			float shade = max(1.0 - (p.y + brink) / (0.42 * half_px), 0.7 * (1.0 - (p.x + brink) / (0.3 * half_px)));
			over(o, soil.rgb * (0.85 + 0.7 * n + 0.7 * fine), 0.82 * gorge);  // 꺼진 바닥은 갈라진 판보다 한 층 밑의 흙: 판의 금이 이어지지 않는다
			over(o, pit.rgb, 0.85 * gorge * clamp(shade + 0.4 * n, 0.0, 1.0));
		}
	}

	// 음각: 왼쪽 위 벽은 그늘, 오른쪽 아래 벽과 턱은 빛을 받는다
	over(o, sand.rgb * 1.2, 0.8 * clamp(carved(p - vec2(1.4, 2.4)) - c0, 0.0, 1.0));
	float up = walls(p, -vec2(0.45, 0.85) * e);
	if (c0 > 0.0) {
		over(o, mix(pit.rgb * 0.7, soil.rgb * 0.55, smoothstep(0.4, 0.7, noise(p / vec2(60.0, 14.0)))), c0 * 0.94);
		over(o, sand.rgb * 0.8, 0.8 * c0 * (1.0 - walls(p, vec2(0.36, 0.68) * e)) * (1.0 - 0.45 * gorge));
		over(o, pit.rgb * 0.35, 0.95 * c0 * (1.0 - up));
		if (gorge > 0.0) {  // 높아진 벽은 두 층: 위는 흙이 보이고 밑은 어둠
			float mid = walls(p, -vec2(0.12, 0.2) * e);
			over(o, soil.rgb * (0.9 + fine), 0.9 * gorge * c0 * (1.0 - mid));
		}
	}

	// 금빛: 가운데에서 바깥으로 차오르고, 바깥부터 얼룩지며 식는다
	float reach = fill * 1.5;
	if (fill > 0.0 && cool < 1.0) {
		float ragged = 0.35 * (noise(p / 80.0 + 0.2) - 0.5) * step(fill, 0.999);
		float run = smoothstep(0.0, 0.1, reach - r - ragged);
		vec3 s = seal(p).rgb;
		if (edge > 0.0) {  // 테두리의 금은 王의 맨 아랫획에서 떠 온다: 같은 붓, 같은 금
			vec2 a = abs(p.y) > abs(p.x) ? vec2(p.x * sign(p.y), abs(p.y)) : vec2(-p.y * sign(p.x), abs(p.x));
			a = a / half_px;
			float x = 195.0 + 92.0 * clamp(a.x, -1.0, 1.0);
			s = mix(s, textureLod(seal_tex, vec2(x, 266.0 - 0.09 * x + 70.0 * clamp(a.y - 0.89, -0.1, 0.1)) / 384.0, 0.0).rgb, edge);
		}
		vec3 gold = mix(s * 1.05, vec3(1.0, 0.9, 0.52), 0.75 * flash * smoothstep(0.2, 0.6, s.g));
		gold *= 1.0 + 0.3 * gorge;
		gold += vec3(0.35, 0.25, 0.08) * exp(-max(reach - r, 0.0) * 9.0) * step(fill, 0.999);
		float k = clamp(cool * 1.6 - 0.6 * (1.0 - clamp(r / 1.3, 0.0, 1.0)) - 0.5 * fine, 0.0, 1.0);
		gold = mix(min(gold, vec3(1.0)), ember.rgb, smoothstep(0.0, 0.55, k));
		over(o, gold, c0 * run * (1.0 - smoothstep(0.5, 1.0, k)) * (1.0 - smoothstep(0.8, 1.0, cool)) * mix(1.0 - 0.55 * (1.0 - up), up, gorge));
		over(o, vec3(0.8, 0.36, 0.06), 0.5 * gorge * c0 * (1.0 - up) * walls(p, -vec2(0.3, 0.55) * e) * run * (1.0 - smoothstep(0.0, 0.6, k)));  // 바닥에 고인 금빛이 벽 밑을 비춘다
		over(o, vec3(1.0, 0.66, 0.18), max(close, 0.6 * rim) * (1.0 - c0) * smoothstep(0.0, 0.15, reach - r) * (0.1 + 0.4 * flash) * (1.0 - min(cool * 2.0, 1.0)));
	}
	if (gorge > 0.0 && far < half_px) {  // 가장자리에서 무너져 들어온 흙: 테두리 군데군데를 덮는다
		float slump = smoothstep(0.7, 0.8, far / half_px + 0.25 * n) * smoothstep(0.62, 0.65, noise(p / 330.0 + 0.9) + 0.07 * fine);
		over(o, mix(soil.rgb * 0.8, sand.rgb * 0.9, clamp(0.5 + 3.0 * (noise((p + 3.0) / 47.0) - noise((p - 3.0) / 47.0)) + fine, 0.0, 1.0)), slump * smoothstep(0.4, 1.0, gorge));
	}
	if (socket.w > 0.0) {  // 박힌 몸의 구멍: 앞 테두리가 빛을 받아 발을 가린 턱으로 보인다
		vec2 q = (px * vec2(1.0, flat_y) - socket.xy) / vec2(max(socket.z, 1.0), max(socket.z * 0.4, 1.0));
		float hole = length(q) - socket.w * (1.0 + 0.7 * chip(atan(q.y, q.x) * 40.0, 31.4, 211.0));
		over(o, sand.rgb, 0.85 * smoothstep(0.0, 0.05, hole) * (1.0 - smoothstep(0.1, 0.2, hole)) * smoothstep(0.1, 0.5, q.y) * socket.w);
		over(o, pit.rgb * 0.6, 1.0 - smoothstep(0.0, 0.07, hole));
	}
	COLOR = o * (1.0 - smoothstep(0.35, 1.0, fade + n * 0.5 * step(0.001, fade)));
}
