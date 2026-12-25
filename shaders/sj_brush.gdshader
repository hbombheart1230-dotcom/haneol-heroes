shader_type canvas_item;
render_mode blend_premul_alpha;
// 세종 변형의 큰 붓 획 (32): 찍히는 글자(kind 0 = 획들이 날아와 한 글자로) · 흩날리는 글자의 꼬리(kind 1 = 길을 따라 지나가는 획).
// 금빛 몸에 털 결이 보이고, 먹은 가장자리에만 가늘게. 획이 몇이든 그리기 한 번. 그물은 SjBrushMesh.
// UV.x = 옆(−1~1) + 4 × 획 번호, UV.y = 획 길이(칸 몫 또는 px ÷ 100), COLOR.rg = 옆 방향, b = 굵기 몫 ÷ 2, a = 획 안의 몫.
uniform int kind = 0;
uniform float age = 0.0;
uniform float size = 200.0;
uniform float thick = 16.0;      // 획 반 굵기 (px)
uniform float fly = 0.3;         // 획 하나가 날아오는 시간 / 꼬리가 길을 다 가는 시간
uniform float stamp_at = 0.4;    // 찍히는 순간 (kind 0)
uniform float lift = 0.28;       // 찍히기 전에 떠 있는 만큼 더 크게
uniform float tail = 0.55;       // 꼬리 길이 (길의 몫, kind 1)
uniform float gone = 0.0;        // 0~1 결을 따라 마른다
uniform float heat = 0.0;
uniform float seed = 0.0;
uniform int strokes = 4;
uniform vec4 from[12];           // xy = 떠나는 자리(px), z = 떠나는 때(초), w = 도는 각
uniform vec2 mids[12];           // 획 가운데 (칸)
uniform vec4 hot : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform vec4 gold : source_color = vec4(0.98, 0.78, 0.27, 1.0);
uniform vec4 deep : source_color = vec4(0.62, 0.38, 0.09, 1.0);
uniform vec4 ink : source_color = vec4(0.075, 0.05, 0.035, 1.0);
varying float u;
varying float t;
varying float len;
varying float idx;
varying float show;
varying float wet;   // 0 = 마른 끝, 1 = 젖은 머리

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	idx = floor((UV.x + 2.0) / 4.0);
	u = UV.x - idx * 4.0;
	len = UV.y;
	t = COLOR.a;
	vec2 side = COLOR.rg * 2.0 - 1.0;
	float w = thick * COLOR.b * 2.0;
	show = 1.0;
	wet = 1.0 - smoothstep(0.4, 1.0, t) * 0.85;
	float cap = sqrt(clamp(min(t / 0.07, (1.0 - t) / 0.05), 0.0, 1.0));  // 둥근 붓 끝
	if (kind == 0) {
		int i = int(idx + 0.5);
		vec4 f = from[i];
		float k = clamp((age - f.z) / fly, 0.0, 1.0);
		float e = k * k * (3.0 - 2.0 * k);
		float down = clamp((age - stamp_at + 0.07) / 0.07, 0.0, 1.0);
		float big = 1.0 + lift * (1.0 - down * down);
		w *= mix(0.25, 1.0, cap) * mix(0.35 + 0.9 * (1.0 - t), 1.0, e);  // 날아올 때는 꼬리가 가는 붓 자국
		vec2 c = mids[i] * size * big;
		vec2 p = c + (VERTEX * size * big - c) * mix(0.45, 1.0, e) + side * w * u * big;  // 날아올 때는 짧은 조각, 닿으며 제 길이로
		float a = f.w * (1.0 - e);
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX = r * (p - c) + c + f.xy * (1.0 - e);
		show = smoothstep(0.0, 0.2, k);
		if (i >= strokes) {  // 겹으로 날아온 조각은 닿으며 제 획에 스민다
			show *= 1.0 - smoothstep(0.75, 1.0, k);
		}
	} else {
		float x = clamp(age / fly, 0.0, 1.0);
		float head = 1.0 - (1.0 - x) * (1.0 - x);
		float back = (head - t) / tail;  // 0 = 머리, 1 = 꼬리 끝
		w *= pow(clamp(1.0 - back, 0.0, 1.0), 0.7) * smoothstep(-0.01, 0.06, back);
		wet = 1.0 - clamp(back, 0.0, 1.0) * 0.75;
		VERTEX += side * w * u;
	}
}

void fragment() {
	if (kind == 1) {
		float x = clamp(age / fly, 0.0, 1.0);
		float head = 1.0 - (1.0 - x) * (1.0 - x);
		if (t > head || t < head - tail) {
			discard;
		}
	}
	float s = idx * 7.3 + seed;
	float run = t * len;
	float hair = noise(vec2(u * 11.0 + s, run * 0.8 + s)) * 0.65 + noise(vec2(u * 23.0 - s, run * 1.3)) * 0.35;          // 털 결: 옆으로 잘고 길로 아주 길다
	float edge = 0.95 - 0.22 * noise(vec2(run * 2.2 + s, sign(u) * 3.0 + s));
	float a = 1.0 - smoothstep(edge - 0.06, edge, abs(u));
	float dry = (1.0 - wet) * 0.9 + gone * 1.3;                     // 마른 끝에서만 털 사이가 벌어진다
	a *= smoothstep(dry - 0.42, dry - 0.2, hair * 0.75 + 0.25 * (1.0 - abs(u)));
	a *= show;
	if (a < 0.01) {
		discard;
	}
	float body = 1.0 - smoothstep(0.1, 0.75, abs(u + 0.18));        // 붓이 눌린 한쪽이 밝다
	vec3 c = mix(gold.rgb * 0.86, mix(gold.rgb, hot.rgb, 0.35), body);
	c = mix(c, deep.rgb, 0.5 * smoothstep(0.5, 0.72, hair));
	c = mix(c, hot.rgb, heat * (0.2 + 0.6 * body));
	c = mix(c, ink.rgb, smoothstep(edge - 0.24, edge - 0.14, abs(u)) * 0.92 * (1.0 - gone * 0.7));
	COLOR = vec4(c * a, a);
}
