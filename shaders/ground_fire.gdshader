shader_type canvas_item;
// 바닥에 번지는 불 (FireArt, 30): 탄 땅·재·불씨 테·붓 불길·연기 가닥을 한 그물에 모아 그리기 한 번으로. 그림 파일 없음, 화면 읽기 없음.
// COLOR.r = 종류 (0 탄 땅 · 0.25 재 · 0.5 곧 붙을 칸 · 0.75 불길 · 1 연기 가닥), COLOR.g = 정도 0~1, COLOR.b = 트인 쪽 (왼 1 · 오른 2 · 위 4 · 아래 8, ÷15), COLOR.a = 씨앗.
// 땅: UV = 칸 안 자리 0~1 (둘레는 조금 넘김). 불길·연기: UV.x = 가로 0~1, UV.y = 1 밑동 → 0 끝. 무늬는 전장 자리로 읽어 이웃 칸과 이어진다.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float cell = 80.0;
uniform float wind = 0.55;  // 눕는 정도 (오른쪽)

varying flat float kind;
varying flat float amount;
varying flat float sd;
varying flat vec4 open;
varying vec2 wp;

const float TONGUE = 32.0;  // 불 혀 하나의 너비 (px)
const float ROUND = 20.0;  // 트인 모서리의 둥글기 (px)

// 공용 잡음은 결이 잘다 (약 14px): 칸을 넘는 큰 무늬는 네 배로 펴서 읽는다.
float big(vec2 p) {
	return n(p * 0.25);
}

float hash(float x) {
	return fract(sin(x * 12.9898) * 43758.5453);
}

void vertex() {
	kind = COLOR.r;
	amount = COLOR.g;
	sd = COLOR.a;
	float f = floor(COLOR.b * 15.0 + 0.5);
	open = vec4(mod(f, 2.0), mod(floor(f / 2.0), 2.0), mod(floor(f / 4.0), 2.0), floor(f / 8.0));
	wp = VERTEX;
}

// 트인 가장자리까지의 거리 (px): 이웃과 닿은 쪽은 멀다고 본다. 고르지 않은 붓 가장자리.
float inside(vec2 uv) {
	vec2 px = uv * cell;
	vec2 q = vec2(min(mix(99.0, px.x, open.x), mix(99.0, cell - px.x, open.y)), min(mix(99.0, px.y, open.z), mix(99.0, cell - px.y, open.w)));
	float d = ROUND - length(max(vec2(ROUND) - q, vec2(0.0)));
	return d + 2.5 + (big(wp * 0.0085) - 0.5) * 12.0 + (big(wp * 0.03) - 0.5) * 6.0;
}

// 이어진 쪽은 칸 끝에서 딱 멈춘다 (넘긴 여유가 이웃과 겹치면 격자 줄이 비친다).
float own(vec2 uv) {
	vec4 past = vec4(step(uv.x, 0.0), step(1.0, uv.x), step(uv.y, 0.0), step(1.0, uv.y)) * (1.0 - open);
	return 1.0 - max(max(past.x, past.y), max(past.z, past.w));
}

vec4 scorched(vec2 uv) {
	float cover = smoothstep(-1.0, 6.0, inside(uv));
	float hair = big(vec2(wp.x * 0.0035, wp.y * 0.03));  // 가로로 쓸린 붓 결
	vec3 c = mix(ink_col.rgb * 0.55, ink_col.rgb * 1.5, smoothstep(0.35, 0.75, hair));
	float vein = 1.0 - abs(big(wp * 0.013 + 0.3) - 0.5) * 11.0;  // 속에서 타는 실금
	float glow = smoothstep(0.35, 1.0, vein) * (0.55 + 0.45 * big(vec2(wp.x * 0.006 + t * 0.2, wp.y * 0.006)));
	c = mix(c, body_col.rgb, glow * 0.75 * amount);
	return vec4(c, cover * amount * (0.72 + 0.16 * hair));
}

vec4 ashes(vec2 uv) {
	float hair = big(vec2(wp.x * 0.003 + wp.y * 0.001, wp.y * 0.034)) * 0.75 + big(wp * 0.04) * 0.25;
	float thin = mix(0.72, 0.34, amount);  // 옅어질수록 붓 결만 남다가 사라진다
	float a = smoothstep(thin, thin + 0.16, hair) * smoothstep(-1.0, 12.0, inside(uv)) * smoothstep(0.0, 0.35, amount);
	return vec4(mix(ink_col.rgb, ash_dark.rgb, 0.25 + 0.3 * hair), a * 0.55);
}

vec4 catching(vec2 uv) {  // 번지기 직전: 풀이 안쪽부터 짙게 그을리고, 고르지 않은 가장자리에 불씨가 띄엄띄엄 붙는다
	float d = inside(uv) + (big(wp * 0.007 + 0.6) - 0.5) * 18.0;
	float hair = big(vec2(wp.x * 0.004, wp.y * 0.03));
	float grow = smoothstep(0.0, 1.0, amount);
	float burnt = smoothstep(0.0, 14.0, d) * smoothstep(0.72 - 0.5 * grow, 0.92 - 0.5 * grow, hair * 0.7 + big(wp * 0.008) * 0.3 + 0.15);
	float rim = 1.0 - smoothstep(4.0, 14.0, abs(d - 8.0));
	float bit = big(wp * 0.024 + 0.2);
	float spark = smoothstep(0.66 - 0.14 * grow, 0.72 - 0.14 * grow, bit) * rim * smoothstep(0.0, 0.2, amount);
	float beat = 0.55 + 0.45 * sin(t * 8.0 + bit * 40.0);
	vec3 c = mix(ink_col.rgb, mix(body_col.rgb, core_col.rgb, beat * smoothstep(0.70 - 0.14 * grow, 0.80 - 0.14 * grow, bit)), spark);
	return vec4(c, max(burnt * 0.66, spark));
}

vec4 flames(vec2 uv) {
	float w = (1.0 - uv.y) * 1.08 - 0.08 - 0.36 * big(vec2(wp.x * 0.0068 + sd * 5.0, sd * 9.0));  // 0 = 밑동: 줄로 서지 않게 자리마다 오르내린다
	float ends = mix(1.0, smoothstep(0.0, 0.20, uv.x), open.x) * mix(1.0, smoothstep(0.0, 0.20, 1.0 - uv.x), open.y);
	float fuel = smoothstep(0.34, 0.62, big(vec2(wp.x * 0.0048 + sd * 7.0, sd * 11.0 + t * 0.10)));  // 잘 타는 데와 숨죽은 데
	float power = amount * (0.35 + 0.65 * ends) * mix(0.34, 1.0, max(fuel, open.z));
	float up = max(w, 0.0);
	if (up > 1.32 * power) {  // 가장 높은 혀보다 위: 빈 곳
		return vec4(0.0);
	}
	float x = wp.x / TONGUE + sd * 13.0;
	x -= up * (wind + 0.30 * sin(t * 1.7 + wp.x * 0.012 + sd * 6.0));  // 바람에 눕고
	x += (big(vec2(wp.x * 0.006 + sd * 3.0, up * 0.8 - t * 0.9)) - 0.5) * 2.0 * up;  // 위로 갈수록 흔들린다
	float id = floor(x);
	float v = 0.0;
	for (float j = -1.0; j <= 1.0; j += 1.0) {
		float k = id + j;
		float tall = (0.52 + 0.62 * big(vec2(hash(k + sd) * 9.0, t * 0.75 + hash(k) * 5.0))) * (0.55 + 0.6 * hash(k * 1.7 + 3.0 + floor(sd * 50.0))) * power;
		float y = up / max(tall, 0.02);
		if (y < 1.0) {
			float dx = (x - k - 0.5 - (hash(k + 5.0) - 0.5) * 0.5) / ((0.55 + 0.45 * hash(k + 12.0 + floor(sd * 30.0))) * pow(1.0 - y, 0.62) * (0.85 + 0.3 * sin(y * 5.0 - t * 8.0 + k * 2.0)) + 0.001);
			float one = 1.0 - abs(dx);
			one -= smoothstep(0.42, 0.95, y) * (1.0 - smoothstep(0.0, 0.42, abs(dx + 0.12))) * 0.85 * step(0.4, hash(k + 8.0));  // 끝이 갈라진다
			v = max(v, one * (1.0 - 0.25 * y));
		}
	}
	float bed = (0.01 + 0.13 * fuel * big(vec2(wp.x * 0.016 + sd * 4.0, t * 0.5))) * power - up;  // 밑동은 이어진 낮은 불
	v = max(v, min(bed * 3.0, 0.24));
	if (w < 0.0) {
		v = min(v, 0.45) * smoothstep(-0.10, -0.01, w + (big(wp * 0.03) - 0.5) * 0.10);
	}
	float side = min(mix(9.0, uv.x, open.x), mix(9.0, 1.0 - uv.x, open.y)) - 0.02 - 0.10 * big(vec2(up * 0.7 - t * 0.8, sd * 7.0 + step(0.5, uv.x)));
	v = min(v, side * 5.0);  // 트인 옆은 불 모양으로 오므라든다 (칸 끝에서 잘리지 않게)
	float dry = big(vec2(x * 1.1, up * 0.7 - t * 1.1));  // 마른 붓 결: 끝에서만 비친다
	float a = smoothstep(0.02, 0.12, v) * (1.0 - smoothstep(0.35, 0.95, up) * smoothstep(0.42, 0.62, dry) * 0.8);
	float heat = 0.17 + v * 0.80 - up * 0.30 + (dry - 0.5) * 0.35;
	vec3 c = mix(heat_col(heat), ink_col.rgb, (1.0 - smoothstep(0.05, 0.20, v)) * 0.72);
	return vec4(c, a * smoothstep(0.0, 0.12, amount));
}

vec4 wisp(vec2 uv) {  // 가늘게 오르는 먹 연기 한 가닥
	float w = 1.0 - uv.y;
	float mid = 0.5 + (sin(w * 5.5 - t * 2.6 + sd * 20.0) * 0.17 + (big(vec2(sd * 5.0, w * 1.2 - t * 0.7)) - 0.5) * 0.5) * w + 0.12 * wind * w;
	float wide = mix(0.07, 0.20, w) * (0.7 + 0.6 * big(vec2(sd * 9.0, w * 3.0 - t * 1.6)));
	float a = (1.0 - smoothstep(wide * 0.35, wide, abs(uv.x - mid))) * smoothstep(0.0, 0.06, w) * (1.0 - smoothstep(0.45, 0.98, w));
	a *= smoothstep(w - 0.15, w + 0.05, amount * 1.6);  // 아래에서부터 오른다
	return vec4(mix(ink_col.rgb * 1.1, ash_dark.rgb, w * 0.6), a * 0.95);
}

void fragment() {
	vec4 o;
	if (kind > 0.87) {
		o = wisp(UV);
	} else if (kind > 0.62) {
		o = flames(UV);
	} else {
		o = kind < 0.12 ? scorched(UV) : (kind < 0.37 ? ashes(UV) : catching(UV));
		o.a *= own(UV);
	}
	COLOR = o;
}
