shader_type canvas_item;
// 쇠 화살 비 (ArrowRain, 33 오시와케 필살): 화살 하나 = 한 조각, 떨어짐·꽂힘·떨림·삭음을 모두 남은 시간(due)으로 셈한다. 그림 파일 없음.
// 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 끌리는 획 · 1 화살 · 2 긁힌 줄 · 3 튀는 흙), y = 길이 0..1.
// INSTANCE_CUSTOM = (늦음 초, 길이 px, 기울기 rad, 씨) · COLOR = (0 먼저 · 0.55~1 나중, 살 곳까지 트인 길, 긁힌 쪽 바퀴, 긁힌 길이 ÷ 400, 흙 크기).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.87, 0.90, 0.91, 1.0);
uniform vec4 body : source_color = vec4(0.56, 0.62, 0.68, 1.0);
uniform vec4 deep : source_color = vec4(0.34, 0.39, 0.45, 1.0);
uniform vec4 ink : source_color = vec4(0.09, 0.098, 0.114, 1.0);
uniform vec4 soil : source_color = vec4(0.36, 0.30, 0.24, 1.0);
uniform bool air = false;
uniform vec2 due = vec2(-99.0);
uniform vec2 stay = vec2(0.3, 0.5);
uniform float fade = 0.4;
uniform vec2 way = vec2(0.0, 1.0);
uniform float speed = 2700.0;
uniform float streak = 210.0;
uniform float seen = 0.26;
uniform float ref_px = 114.0;
const float clip_px = 1000.0;  // ArrowRain.CLIP

varying flat vec4 k;  // 부분, 씨, 닿은 뒤 초, 삭은 몫
varying vec2 q;       // 가로 -1..1, 길이 0..1
varying flat float big;
varying flat float small;  // 작은 화살 밑의 흙 자국 (큰 화살의 갈라진 금은 0)

const float BURY = 0.14;

vec2 turn(vec2 a, float r) {
	float c = cos(r);
	float s = sin(r);
	return vec2(a.x * c - a.y * s, a.x * s + a.y * c);
}

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float v = VERTEX.x - part * 4.0;
	float u = VERTEX.y;
	bool late = COLOR.r > 0.5;
	float left = (late ? due.y : due.x) + INSTANCE_CUSTOM.x;
	float px = INSTANCE_CUSTOM.y;
	float age = -left;
	float gone = clamp((age - (late ? stay.y : stay.x)) / fade, 0.0, 1.0);
	vec2 w = turn(way, INSTANCE_CUSTOM.z);
	vec2 n = vec2(-w.y, w.x);
	vec2 pos = vec2(0.0);
	small = 0.0;
	float open_px = late ? (COLOR.r - 0.55) / 0.45 * clip_px : 99999.0;
	float back = speed * max(left, 0.0);  // 닿을 자리에서 촉까지
	bool show = false;
	big = clamp((px / ref_px - 1.0) * 0.6, 0.0, 1.0);
	if (part < 0.5) {  // 끌리는 획: 닿고 나면 꼬리가 따라 들어온다
		float len = max(streak * min(px / ref_px, 2.4) + speed * min(left, 0.0), 0.0);
		len = clamp(open_px - back - px * 0.5, 0.0, len);
		show = air && px > 1.0 && left < seen && len > 2.0;
		pos = -w * (speed * max(left, 0.0) + px * 0.5 + len * (1.0 - u)) + n * v * px * (0.07 - 0.02 * big);
	} else if (part < 1.5) {
		show = px > 1.0 && (left > 0.0) == air && left < seen && gone < 1.0 && (!air || back + px <= open_px);
		float quiver = air ? 0.0 : 0.2 * exp(-age * 8.0) * sin(age * 62.0 + INSTANCE_CUSTOM.w * 6.28) / (1.0 + big * 1.4);
		vec2 a = turn(w, quiver);
		vec2 m = vec2(-a.y, a.x);
		vec2 tip = air ? -w * speed * left : a * px * BURY;
		pos = tip - a * px * (1.0 - u) + m * v * px * 0.1;
	} else if (part < 2.5) {
		show = !air && age > 0.0 && gone < 1.0;
		float len = COLOR.b * 400.0;
		float ang = COLOR.g * 6.28318;
		vec2 g = vec2(cos(ang), sin(ang) * 0.6);
		vec2 m = normalize(vec2(-g.y, g.x));
		float bend = (INSTANCE_CUSTOM.w - 0.5) * 0.35 * sin(u * 4.4 + INSTANCE_CUSTOM.w * 9.0);
		small = step(1.0, px);
		pos = g * len * mix(1.0, 0.6, small) * (1.0 - exp(-age * 30.0)) * (u - 0.5 * small) + m * len * (bend + v * (px > 1.0 ? 0.16 : 0.085) * (1.0 - 0.75 * u));
	} else {
		float h = px * COLOR.a * 0.7;
		float life = 0.3 + 0.12 * big;
		show = !air && px > 1.0 && age > 0.0 && age < life;
		gone = age / life;
		vec2 up = normalize(vec2(-w.x * 0.8 + (INSTANCE_CUSTOM.w - 0.5) * 0.5, -1.0));
		vec2 m = vec2(-up.y, up.x);
		pos = up * h * (0.35 + 0.9 * sqrt(gone)) * (u - 0.06) + m * v * h * 0.5;
	}
	k = vec4(part, INSTANCE_CUSTOM.w, age, gone);
	q = vec2(v, u);
	VERTEX = show ? pos : vec2(0.0);
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.36) / 0.28, 0.0, 1.0);
}

void fragment() {
	float u = q.y;
	float v = q.x;
	float side = abs(v);
	float s = k.y;
	float gone = k.w;
	vec3 o = body.rgb;
	float a = 0.0;
	float along = hair(vec2(v * 0.30 + s * 7.3, u * 0.07 + s * 3.1));
	float fine = hair(vec2(v * 0.75 + s * 5.7, u * 0.16 - s * 2.3));
	float grain = along * 0.55 + fine * 0.45;
	if (k.x < 0.5) {  // 마른 붓 한 획: 머리는 차고 꼬리는 갈라진다
		float lim = pow(u, 0.7) * (1.0 - smoothstep(0.72, 1.0, u)) * (0.55 + 0.55 * along);  // 양 끝이 뾰족하고 옆이 들고 난다
		a = (1.0 - smoothstep(lim * 0.55, lim + 0.02, side)) * smoothstep(0.66 - 0.6 * u, 0.86 - 0.6 * u, grain);
		o = mix(deep.rgb, core.rgb, smoothstep(0.4, 0.95, u) * (1.0 - side));
		a *= 0.7;
	} else if (k.x < 1.5) {
		float shaft = 1.0 - smoothstep(0.17, 0.24, side);
		float f = clamp((u - 0.03) / 0.23, 0.0, 1.0);
		float vane = step(0.03, u) * (1.0 - step(0.26, u)) * (1.0 - smoothstep(-0.08, 0.04, side - mix(0.98, 0.5, f) + 0.30 * fine));
		float barb = smoothstep(0.30, 0.55, fract((u * 26.0) - side * 1.6 + s));
		float x = clamp((u - 0.76) / 0.24, 0.0, 1.0);
		float leaf = step(0.76, u) * (1.0 - smoothstep(-0.10, 0.02, side - 0.78 * pow(max(1.0 - x, 0.0), 0.8) * smoothstep(0.0, 0.22, x) - 0.03));
		float lit = 1.0 - smoothstep(-0.35, 0.35, v);
		float line = 1.0 - smoothstep(0.03, 0.09, abs(v + 0.09));  // 몸은 어두운 강철, 밝은 날 한 줄
		vec3 wood = mix(mix(ink.rgb, deep.rgb, 0.35 + 0.5 * lit * grain), hot.rgb, line * (0.55 + 0.45 * grain));
		vec3 steel = mix(deep.rgb * 0.7, body.rgb, lit * (0.5 + 0.5 * fine));
		steel = mix(steel, hot.rgb, 1.0 - smoothstep(0.03, 0.12, abs(v + 0.06)));
		vec3 feather = mix(deep.rgb, core.rgb, barb * (0.35 + 0.5 * lit));
		a = max(max(shaft * step(u, 0.9), vane), leaf);
		o = vane > 0.5 && shaft < 0.5 ? feather : wood;
		o = leaf > 0.5 ? steel : o;
		float rim = max(max(shaft * smoothstep(0.10, 0.18, side) * step(0.26, u), leaf * smoothstep(0.80, 0.99, side / max(0.78 * pow(max(1.0 - x, 0.0), 0.8), 0.05)))
			, 0.0) * (v > 0.0 ? 0.9 : 0.35);
		o = mix(o, ink.rgb, rim);
		if (k.z > 0.0) {
			a *= 1.0 - smoothstep(0.84, 0.88, u + 0.05 * (fine - 0.5));  // 땅에 묻힌 촉
			o = mix(o, ink.rgb, 0.55 * smoothstep(0.74, 0.86, u));
			o = mix(o, hot.rgb, 0.35 * exp(-k.z * 22.0));  // 꽂히는 순간 쇠가 번득
			a *= smoothstep(gone * 1.5 - 0.35, gone * 1.5 - 0.1, u * 0.75 + grain * 0.5 + 0.001);  // 깃부터 삭는다
		}
	} else if (k.x < 2.5) {  // 긁힌 자리: 짙은 골 + 한쪽 밝은 날
		float lim = 1.0 - 0.5 * along;
		a = (1.0 - smoothstep(lim - 0.2, lim, side)) * smoothstep(0.95 * u - 0.12 + gone * 0.9, 0.95 * u + 0.10 + gone * 0.9, grain + 0.32);
		o = mix(ink.rgb, deep.rgb, smoothstep(0.1, 0.8, fine) * 0.6);
		float edge = smoothstep(0.15, 0.45, -v) * (1.0 - smoothstep(0.55, 0.9, -v));
		o = mix(o, core.rgb, edge * 0.8);
		o = mix(o, core.rgb, 0.4 * exp(-k.z * 14.0));
		o = mix(o, mix(ink.rgb, soil.rgb, 0.25 + 0.5 * fine), small);  // 쇠빛이면 살대가 꺾여 이어진 것으로 읽힌다: 촉 밑 양옆의 파인 흙으로
		a *= mix(0.9, 0.6 * (1.0 - smoothstep(0.55, 1.0, abs(u - 0.5) * 2.0)), small);
	} else {  // 튀는 흙: 잘게 갈라진 알갱이와 옅은 먼지
		float clod = hair(vec2(v * 0.9 + s * 9.1, u * 0.8 + s * 4.0));
		float fan = 0.2 + 0.75 * u;
		a = smoothstep(0.42 + 0.35 * u + 0.2 * gone, 0.52 + 0.35 * u + 0.2 * gone, clod);
		a *= (1.0 - smoothstep(fan - 0.2, fan, side)) * (1.0 - smoothstep(0.6, 1.0, u)) * smoothstep(0.0, 0.08, u);
		a *= 1.0 - smoothstep(0.55, 1.0, gone);
		o = mix(ink.rgb, soil.rgb, 0.35 + 0.65 * fine);
	}
	COLOR = vec4(o, a);
}
