shader_type canvas_item;
render_mode blend_premul_alpha;
// 세종 변형의 큰 붓 획 (32): 찍히는 글자(kind 0 = 획들이 날아와 한 글자로) · 흩날리는 글자의 꼬리(kind 1 = 길을 따라 지나가는 획)와 글자(kind 2 = 글자마다 제 자리·기울기).
// 결과 마른 끝은 손으로 그린 붓 획 그림(iron_stroke)에서: 밝은 몸 → 금빛, 어두운 테 → 가는 먹. 획이 몇이든 그리기 한 번. 그물은 SjBrushMesh.
// UV.x = 옆(−1~1) + 4 × 획 번호, COLOR.rg = 옆 방향, a = 획 안의 몫.
uniform sampler2D stroke_tex : filter_linear;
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
uniform vec4 at[8];              // 글자 자리 xy, 기울기 z (kind 2)
uniform vec4 hot : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform vec4 gold : source_color = vec4(0.98, 0.78, 0.27, 1.0);
uniform vec4 deep : source_color = vec4(0.62, 0.38, 0.09, 1.0);
uniform vec4 ink : source_color = vec4(0.075, 0.05, 0.035, 1.0);
varying float u;
varying float t;
varying float idx;
varying float show;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	idx = floor((UV.x + 2.0) / 4.0);
	u = UV.x - idx * 4.0;
	t = COLOR.a;
	vec2 side = COLOR.rg * 2.0 - 1.0;
	float w = thick;
	show = 1.0;
	if (kind == 0) {
		int i = int(idx + 0.5);
		vec4 f = from[i];
		float k = clamp((age - f.z) / fly, 0.0, 1.0);
		float e = k * k * (3.0 - 2.0 * k);
		float down = clamp((age - stamp_at + 0.07) / 0.07, 0.0, 1.0);
		float big = 1.0 + lift * (1.0 - down * down);
		w *= mix(0.6, 1.0, e);
		vec2 c = mids[i] * size * big;
		vec2 p = c + (VERTEX * size * big - c) * mix(0.6, 1.0, e) + side * w * u * big;  // 날아올 때는 짧은 조각, 닿으며 제 길이로
		float a = f.w * (1.0 - e);
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX = r * (p - c) + c + f.xy * (1.0 - e);
		show = smoothstep(0.0, 0.2, k);
		if (i >= strokes) {  // 겹으로 날아온 조각은 닿으며 제 획에 스민다
			show *= 1.0 - smoothstep(0.7, 0.95, k);
		}
	} else if (kind == 1) {
		VERTEX += side * w * u;
	} else {
		vec4 f = at[int(idx + 0.5)];
		mat2 r = mat2(vec2(cos(f.z), sin(f.z)), vec2(-sin(f.z), cos(f.z)));
		VERTEX = r * (VERTEX * size + side * w * u) + f.xy;
	}
}

void fragment() {
	float x = mix(0.13, 0.9, t);  // 그림에서 획의 몸 (왼쪽 = 눌러 댄 머리, 오른쪽 = 빠지는 끝)
	if (kind == 1) {
		float k = clamp(age / fly, 0.0, 1.0);
		float head = 1.0 - (1.0 - k) * (1.0 - k);
		float back = (head - t) / tail;  // 0 = 머리, 1 = 꼬리 끝
		if (back < 0.0 || back > 1.0) {
			discard;
		}
		x = mix(0.16, 0.99, back);
	}
	float flip = mod(idx, 2.0) < 0.5 ? 1.0 : -1.0;  // 획마다 휜 쪽이 다르게
	vec4 b = texture(stroke_tex, vec2(x, 0.5 + 0.5 * u * flip));
	float light = dot(b.rgb, vec3(0.333));
	float hair = hash(vec2(floor(u * 26.0) + idx * 7.0, floor(seed)));
	float a = b.a * show * (1.0 - smoothstep(hair * 0.55, hair * 0.55 + 0.45, gone * 1.05 - (1.0 - t) * 0.05));
	if (a < 0.01) {
		discard;
	}
	float body = smoothstep(0.16, 0.6, light);
	vec3 c = mix(deep.rgb, gold.rgb, smoothstep(0.3, 0.68, light));
	c = mix(c, hot.rgb, smoothstep(0.66, 0.8, light) * 0.35 + heat * 0.6 * body);
	c = mix(ink.rgb, c, body);
	COLOR = vec4(c * a, a);
}
