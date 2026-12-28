shader_type canvas_item;
render_mode blend_premul_alpha;
// 세종 변형의 큰 붓 획 (32): 찍히는 글자(kind 0 = 획들이 날아와 한 글자로) · 흩날리는 글자의 꼬리(kind 1 = 길을 따라 지나가는 획).
// 성좌진 별 사이 줄(kind 2 = 붓털마다 다른 길이로 빠지는 한 획, 0.3 자리가 가장 굵다. size = 길이 px).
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
uniform bool split = false;      // 꼬리가 마른 붓처럼 세 갈래로 갈라져 끝난다 (kind 1)
uniform float hairs = 0.0;       // 0보다 크면 붓 그림 대신 털 이만큼: 머리에서 가장 굵고 털마다 다른 길이로 가늘게 빠진다 (kind 1)
uniform float rim = 0.22;        // 먹 가장자리 (반폭의 몫, kind 2)
uniform float gone = 0.0;        // 0~1 결을 따라 마른다
uniform float heat = 0.0;
uniform float faint = 1.0;       // 통째로 옅게 (오래 켜져 있는 획)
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
varying float idx;
varying float show;

// 그림 속 획은 물결처럼 휘어 있다: 자리마다 가운데와 반폭을 재어 곧게 편다 (글자 획). x = 0.16~0.86을 여덟로.
const float MID[8] = {0.61, 0.497, 0.448, 0.324, 0.306, 0.364, 0.413, 0.431};
const float HALF[8] = {0.269, 0.283, 0.263, 0.26, 0.22, 0.191, 0.118, 0.06};

float straight(float x, float v) {
	float k = clamp((x - 0.16) / 0.1, 0.0, 6.999);
	int i = int(k);
	return mix(MID[i], MID[i + 1], fract(k)) + v * mix(HALF[i], HALF[i + 1], fract(k));
}

// 갈래마다 가운데(옆), 반폭, 끝나는 자리 (0 = 머리, 1 = 꼬리 끝).
const vec3 LANE[3] = {vec3(-0.64, 0.33, 0.82), vec3(0.02, 0.34, 1.0), vec3(0.66, 0.31, 0.66)};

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
		w *= mix(0.6, 1.0, e) * (1.22 - 0.42 * smoothstep(0.0, 0.28, t) - 0.14 * smoothstep(0.7, 1.0, t));  // 눌러 대고 빠진다
		vec2 c = mids[i] * size * big;
		vec2 p = c + (VERTEX * size * big - c) * mix(0.6, 1.0, e) + side * w * u * big;  // 날아올 때는 짧은 조각, 닿으며 제 길이로
		float a = f.w * (1.0 - e);
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX = r * (p - c) + c + f.xy * (1.0 - e);
		show = smoothstep(0.0, 0.2, k);
		if (i >= strokes) {  // 겹으로 날아온 조각은 닿으며 제 획에 스민다
			show *= 1.0 - smoothstep(0.7, 0.95, k);
		}
	} else {
		if (kind == 2) {
			w *= (0.45 + 0.55 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.72 * smoothstep(0.3, 1.0, t));
		}
		VERTEX += side * w * u;
	}
}

// 별에서 다음 별로 그은 붓 한 획 (떨어지는 별의 꼬리를 옆으로 그은 꼴): 가운데 털이 먼저 나서 가장 멀리 가고 바깥 털은 짧다 → 양 끝이 성기게 뾰족하다.
// 몸 안에 어두운 결은 없다: 가운데 연노랑 → 바깥 금빛, 먹은 한쪽 가장자리에만. 마르면 털마다 끝이 물러난다. 그림 없이.
vec4 line(float across, float along, float n) {
	float s = floor(seed);
	float wave = 0.6 * sin(along * 7.0 + seed * 3.0) + 0.4 * sin(along * 17.0 + seed * 5.0);
	float lane = clamp((across * 0.5 + 0.5) * 9.0 + 0.25 * wave, 0.0, 8.999);
	float who = floor(lane) + n * 17.0;
	float mid = abs((floor(lane) + 0.5) / 4.5 - 1.0);
	float h1 = hash(vec2(who, s));
	float h2 = hash(vec2(who, s + 3.0));
	float h3 = hash(vec2(who, s + 5.0));
	float start = 0.2 * pow(mid, 1.3) * (0.6 + 0.8 * h2);
	float reach = 1.0 - 0.56 * pow(mid, 0.9) * (0.55 + 0.75 * h1) - 0.06 * h3 - start;
	float k = clamp((along - start) / max(reach * (1.0 - gone * (0.45 + 0.5 * h2)), 0.01), 0.0, 1.0);
	float wide = 0.56 * min(smoothstep(0.0, 0.16, k), min(pow(1.0 - k, 0.55) * 1.25, 1.0)) * (1.0 - 0.35 * gone * h3);
	float tip = age < fly ? age / fly * 1.14 - 0.14 * h1 : 2.0;
	float a = (1.0 - smoothstep(wide - 0.07, wide + 0.05, abs(fract(lane) - 0.5))) * step(0.001, k) * step(k, 0.999)
			* (1.0 - smoothstep(tip - 0.04, tip, along)) * (1.0 - smoothstep(0.8, 1.0, gone)) * faint;
	float off = abs(across + 0.1);
	vec3 c = mix(gold.rgb, deep.rgb, clamp(off * 1.1 - 0.15 + (h3 - 0.5) * 0.55, 0.0, 1.0));
	c = mix(c, hot.rgb, max((1.0 - smoothstep(0.05, 0.45, off)) * (1.0 - 0.4 * along), heat * 0.5));
	c = mix(c, ink.rgb, smoothstep(1.0 - rim, 1.1 - rim, across + 0.05 * wave) * (1.0 - smoothstep(0.5, 0.75, along)));
	return vec4(c * a, a);
}

void fragment() {
	if (kind == 2) {
		COLOR = line(u, t, floor(idx + 0.5));
	} else {
		float n = floor(idx + 0.5);  // 보간 오차로 결이 뒤집히지 않게
		float flip = mod(n, 2.0) < 0.5 ? 1.0 : -1.0;  // 획마다 결이 다르게
		float hair = hash(vec2(floor(u * 26.0) + n * 7.0, floor(seed)));
		vec2 p;
		float inner = 0.0;
		float ends = 1.0;
		float edge = 1.0;
		if (kind == 1) {
			float k = clamp(age / fly, 0.0, 1.0);
			float head = 1.0 - (1.0 - k) * (1.0 - k);
			float back = (head - t) / tail;  // 0 = 머리, 1 = 꼬리 끝
			if (back < 0.0 || back > 1.0) {
				discard;
			}
			p = vec2(mix(0.16, 0.99, back), 0.5 + 0.5 * u * flip);
			if (split) {
				float x = mix(0.16, 0.52, back);  // 그림의 뾰족한 끝은 쓰지 않는다: 갈래가 저마다 끝난다
				p = vec2(x, mix(0.5 + 0.38 * u * flip, straight(x, u * 0.8 * flip), smoothstep(0.08, 0.3, back)));  // 뒤로 갈수록 획을 곧게 펴 갈래마다 금빛이 실린다
				float near = -1.0;
				for (int i = 0; i < 3; i++) {
					float far = clamp((back - 0.1) / (LANE[i].z - 0.1), 0.0, 1.0);
					near = max(near, LANE[i].y * (1.2 - 1.12 * pow(far, 1.3)) - abs(u * flip - LANE[i].x - 0.05 * sin(back * 11.0 + LANE[i].x * 9.0)));
				}
				near += 1.0 - smoothstep(0.06, 0.2, back) - hair * 0.2 * smoothstep(0.1, 0.3, back);
				float row = floor(u * 13.0) + n * 5.0;
				float dash = back * 7.0 + hash(vec2(row, 2.0)) * 7.0;  // 털마다 끊기는 자리가 다르다
				float dry = step(0.6, hash(vec2(row, floor(seed) + floor(dash)))) * smoothstep(0.0, 0.25, 0.5 - abs(fract(dash) - 0.5));
				ends = smoothstep(0.0, 0.05, near) * smoothstep(hair * 0.03, hair * 0.03 + 0.02, back) * (1.0 - dry * smoothstep(0.12, 0.75, back));
				edge = smoothstep(0.02, 0.1, near);
			}
		} else {
			float x = mix(0.18, 0.8, t);
			p = vec2(x, straight(x, u * 1.2 * flip));
			inner = 1.0 - smoothstep(0.5, 0.75, abs(u));  // 몸 안쪽의 결은 먹빛까지 가지 않는다
			ends = smoothstep(hair * 0.05, hair * 0.05 + 0.02, t) * (1.0 - smoothstep(0.98 - hair * 0.14, 1.0 - hair * 0.14, t));
		}
		vec4 b = texture(stroke_tex, p);
		float light = dot(b.rgb, vec3(0.333));
		if (hairs > 0.5 && kind == 1) {  // 붓 그림은 배가 불러 짧은 획에서 잎으로 보인다
			float back = (1.0 - (1.0 - clamp(age / fly, 0.0, 1.0)) * (1.0 - clamp(age / fly, 0.0, 1.0)) - t) / tail;
			float lane = clamp((u * 0.5 + 0.5) * hairs, 0.0, hairs - 0.001);
			float who = floor(lane) + n * 5.0;
			float mid = abs((floor(lane) + 0.5) / hairs * 2.0 - 1.0);
			float thin = back / ((1.0 - 0.85 * mid) * (0.74 + 0.26 * hash(vec2(who, floor(seed)))));
			float off = abs(fract(lane) - 0.5);
			float wide = 0.5 * (1.0 - 0.75 * pow(clamp(thin, 0.0, 1.0), 1.5));
			b.a = 1.0;
			ends = (1.0 - smoothstep(0.9, 1.0, thin)) * (1.0 - smoothstep(wide - 0.06, wide + 0.08, off) * smoothstep(0.0, 0.25, thin));
			light = 0.3 + 0.22 * hash(vec2(who, floor(seed) + 3.0));  // 해시계의 짙은 금
			edge = 1.0 - 0.8 * smoothstep(wide - 0.2, wide, off) * smoothstep(0.0, 0.2, thin);
		}
		float a = b.a * show * ends * faint * (1.0 - smoothstep(hair * 0.55, hair * 0.55 + 0.45, gone * 1.05 - (1.0 - t) * 0.05));
		if (a < 0.01) {
			discard;
		}
		float body = (hairs > 0.5 && kind == 1 ? 1.0 : smoothstep(0.16, 0.6, light)) * edge;
		vec3 c = mix(deep.rgb, gold.rgb, smoothstep(0.25, 0.62, light));
		c = mix(c, hot.rgb, smoothstep(0.66, 0.8, light) * 0.3 + heat * 0.6 * body);
		c = mix(c, ink.rgb, (1.0 - body) * (1.0 - inner * 0.85));
		COLOR = vec4(c * a, a);
	}
}
