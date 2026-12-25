shader_type canvas_item;
render_mode blend_premul_alpha;
// 정복자 몰아치기의 깊은 옥새 (DeepSealFx, 32): 옥새가 찍힌 네모 땅이 그대로 꺼져 내려간다. 위쪽에 깎인 흙벽이 드러나고 옥새는 바닥에 남는다.
// VERTEX = 옥새 가운데에서의 px. 옥새 그림의 색은 손대지 않고 벽 그늘만 얹는다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 half_px = vec2(100.0, 86.0);
uniform float depth = 0.0;   // 꺼진 깊이 px
uniform float press = 1.0;   // 찍히는 몫 (0 = 막 내려옴, 1 = 닿음)
uniform float fade = 0.0;    // 걷힌 몫
uniform float seed = 0.0;
uniform float glow = 0.0;    // 찍히는 순간의 금빛 (1) → 꺼지며 어두워짐 (0)
uniform vec4 socket = vec4(0.0);  // 몸이 박힌 구멍: 자리 xy, 반 너비, 벌어진 몫
uniform vec4 crop = vec4(0.158, 0.135, 0.7, 0.685);  // 그림에서 옥새 네모만 (둘레 번개 금은 뺀다)
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 soil : source_color = vec4(0.36, 0.21, 0.1, 1.0);
uniform vec4 sand : source_color = vec4(0.72, 0.52, 0.28, 1.0);

varying vec2 px;

void vertex() {
	px = VERTEX;
}

float h1(float v) {
	return fract(sin(v * 12.9898 + seed * 78.233) * 43758.5453);
}

// 큰 조각으로 꺾이는 가장자리: 매듭 사이는 곧은 선 (잔 톱니 없음). -0.5 ~ 0.5
float chip(float t, float step_px, float id) {
	float u = t / step_px + 40.0;
	float i = floor(u);
	return mix(h1(i + id), h1(i + 1.0 + id), u - i) - 0.5;
}

void fragment() {
	vec2 p = px / mix(1.35, 1.0, press);
	float n = texture(noise_tex, p / 190.0 + seed).r - 0.5;
	float torn = min(depth / 14.0, 1.0);  // 꺼지며 가장자리가 판 조각째 떨어져 나간다
	vec2 id = vec2(p.x < 0.0 ? 11.0 : 53.0, p.y < 0.0 ? 97.0 : 151.0);
	vec2 away = abs(p) - half_px - torn * 24.0 * vec2(chip(p.y, 41.0, id.x), chip(p.x, 47.0, id.y));
	float d = max(away.x, away.y);
	vec4 o = vec4(0.0);
	if (d < 0.0) {
		float side = depth * 0.24;
		float top = -half_px.y + depth;
		vec2 uv = vec2((p.x + half_px.x - side) / (2.0 * (half_px.x - side)), (p.y - top) / (2.0 * half_px.y - depth));
		if (uv.y > 0.0 && uv.x > 0.0 && uv.x < 1.0) {
			vec4 s = texture(TEXTURE, crop.xy + clamp(uv, 0.0, 1.0) * crop.zw);
			vec3 c = mix(pit.rgb, s.rgb, s.a);
			float shade = 0.62 * exp(-uv.y * 5.0) + 0.3 * exp(-uv.x * 11.0) + 0.2 * exp(-(1.0 - uv.x) * 14.0);
			c = mix(c, pit.rgb, clamp(shade * min(depth / 22.0, 1.0), 0.0, 0.8));
			c = mix(c, min(s.rgb * 1.75 + vec3(0.1, 0.06, 0.0) * s.a, vec3(1.0)), glow * s.a);
			vec2 q = (p - socket.xy) / vec2(max(socket.z, 1.0), max(socket.z * 0.4, 1.0));
			float hole = length(q) - socket.w * (1.0 + 0.7 * chip(atan(q.y, q.x) * 40.0, 31.4, 211.0));
			c = mix(pit.rgb * 0.6, c, smoothstep(0.0, 0.07, hole));
			float lip = smoothstep(0.0, 0.05, hole) * (1.0 - smoothstep(0.1, 0.2, hole)) * smoothstep(0.1, 0.5, q.y) * socket.w;  // 구멍 앞 테두리가 빛을 받아 발을 가린 턱으로 보인다
			c = mix(c, sand.rgb, lip * 0.85);
			o = vec4(c, 1.0);
		} else if (p.y < top) {  // 드러난 흙벽: 위에서 아래로 쓸린 붓결, 아래로 갈수록 어둡다
			float k = clamp((p.y + half_px.y) / max(depth, 1.0), 0.0, 1.0);
			float dry = texture(noise_tex, vec2(p.x / 38.0, p.y / 170.0) + seed).r;
			vec3 c = mix(soil.rgb, sand.rgb, smoothstep(0.5, 0.62, dry) * 0.75 * (1.0 - k));
			c = mix(c, pit.rgb, smoothstep(0.25, 1.0, k + (dry - 0.5) * 0.5));
			o = vec4(c, 1.0);
		} else {
			o = vec4(pit.rgb, 1.0);
		}
		float line = smoothstep(-4.5, -1.0, d) * min(depth / 8.0, 1.0);  // 먹 윤곽
		o.rgb = mix(o.rgb, pit.rgb, line);
	} else {  // 밀려 올라온 턱: 앞쪽(아래)이 두껍고 끊겨 있다
		float w = max(5.0 + 7.0 * clamp(p.y / half_px.y, 0.0, 1.0) + 20.0 * chip(p.x + p.y, 33.0, 307.0), 0.0) * min(depth / 20.0, 1.0);
		float a = 1.0 - smoothstep(w - 1.5, w + 1.0, d);
		float ink = smoothstep(w - 3.5, w - 1.5, d);  // 턱 바깥도 먹 선으로 닫는다
		o = vec4(mix(sand.rgb, soil.rgb, smoothstep(0.0, max(w, 1.0), d)), 1.0) * a;
		o.rgb = mix(o.rgb, pit.rgb * a, ink * 0.8);
	}
	float left = 1.0 - smoothstep(0.35, 1.0, fade + n * 0.5 * step(0.001, fade));
	COLOR = o * left * smoothstep(0.0, 0.5, press);
}
