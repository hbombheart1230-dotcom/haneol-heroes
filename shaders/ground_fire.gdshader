shader_type canvas_item;
// 바닥에 번지는 불 (FireArt·FireView, 30): 불난 자리·붓 불길·연기 가닥을 한 그물에 모아 그리기 한 번으로. 그림 파일 없음, 화면 읽기 없음.
// COLOR.r = 종류 (0 땅 · 0.5 둥근 불 · 0.75 불길 · 1 연기 가닥), COLOR.g = 정도 0~1, COLOR.b = 불길 표시 (트인 왼 1 · 오른 2 · 늘 잘 탐 4 · 작은 불 8, ÷15), COLOR.a = 씨앗.
// 땅: 칸 상태 표(state_map, 칸 하나 = 점 하나: r 타는 칸(0.5~1, 꺼져 갈수록 낮다)이나 막 꺼진 칸(0.35 → 0) · g 곧 붙을 정도 · b 재의 진하기 · a 예고에 비켜 줌)를 둘레 여덟 칸까지 섞어 읽어 한 덩어리의 불난 자리로 그린다 — 칸의 네모가 안 보인다.
// 불길·연기: UV.x = 가로 0~1, UV.y = 1 밑동 → 0 끝. 무늬는 전장 자리로 읽는다.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float cell = 80.0;
uniform sampler2D state_map : hint_default_black, filter_nearest, repeat_disable;
uniform vec2 map_from = vec2(0.0);  // 표의 첫 점이 뜻하는 칸
uniform vec2 pool = vec2(1.0, 0.0);  // 둥근 불 (FirePool): 번진 정도 0~1 · 꺼진 정도 0~1, 반지름은 cell
uniform float wind = 0.55;  // 눕는 정도 (오른쪽)

varying flat float kind;
varying flat float amount;
varying flat float sd;
varying flat vec4 open;
varying vec2 wp;

const float TONGUE = 32.0;  // 불 혀 하나의 너비 (px)
const float PUSH = 10.0;  // 불난 자리를 바깥으로 이만큼 넓혀 깎인 모서리의 몫을 갚는다 (px)
const float WAVE = 30.0;  // 가장자리의 큰 굽이 (px, 물결 하나 220px쯤): 곧은 변의 가운데가 안팎으로 휜다. 안으로는 얕게, 모서리에서는 없다
const float BITE = 20.0;  // 맞는 칸 안으로 파이는 끝 (px): 볼록한 모서리에서만 여기까지 간다
const float OUT = 28.0;  // 맞는 칸을 넘는 끝 (px): 오목한 모서리를 메우는 몫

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

// 불난 자리: 재 → 곧 붙을 칸 → 탄 땅과 숯불, 셋을 한 번에 얹는다.
vec4 ground() {
	vec2 g = wp / cell;
	vec2 k = floor(g);
	vec2 p = (g - k) * cell;
	vec2 e = p / cell - 0.5;  // 칸 가운데에서 -0.5~0.5: 이웃 칸과 둥근 언덕(이차 곡선)으로 섞어 계단이 매끈한 굽이가 된다 (37)
	vec2 lo = 0.5 * (0.5 - e) * (0.5 - e);
	vec2 hi = 0.5 * (0.5 + e) * (0.5 + e);
	vec2 slope = vec2(0.0);  // 타는 정도가 바뀌는 쪽: 곧은 변에서는 가로나 세로, 모서리에서는 비스듬하다
	ivec2 at = ivec2(k - map_from + vec2(0.5));
	ivec2 size = textureSize(state_map, 0);
	float own = 0.0;
	float to_on = 99.0;
	float to_off = 99.0;
	vec4 sum = vec4(0.0);  // 타는 · 곧 붙을(정도) · 재(진하기) · 비켜 줌
	float live = 0.0;  // 아직 잘 타는 정도 (꺼져 가는 칸은 낮다)
	float warm = 0.0;  // 타는 칸 + 막 꺼진 칸 (1초 남짓 줄어든다): 옆 칸이 꺼질 때 숯이 툭 사라지지 않게
	vec2 has = vec2(0.0);  // 곧 붙을 칸 · 재 칸
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 c = at + ivec2(x, y);
			vec4 v = vec4(0.0);
			if (c.x >= 0 && c.y >= 0 && c.x < size.x && c.y < size.y) {
				v = texelFetch(state_map, c, 0);
			}
			float wx = x < 0 ? lo.x : (x > 0 ? hi.x : 1.0 - lo.x - hi.x);
			float wy = y < 0 ? lo.y : (y > 0 ? hi.y : 1.0 - lo.y - hi.y);
			float on = step(0.4, v.r);
			live += v.r * on * wx * wy;
			warm += (on > 0.5 ? 1.0 : v.r / 0.35) * wx * wy;
			v.r = on;
			sum += v * wx * wy;
			slope += v.r * vec2((x < 0 ? e.x - 0.5 : (x > 0 ? e.x + 0.5 : -2.0 * e.x)) * wy, wx * (y < 0 ? e.y - 0.5 : (y > 0 ? e.y + 0.5 : -2.0 * e.y)));
			has += vec2(step(0.001, v.g), step(0.001, v.b)) * wx * wy;
			if (x == 0 && y == 0) {
				own = v.r;
			} else {
				vec2 far = vec2(x < 0 ? p.x : (x > 0 ? cell - p.x : 0.0), y < 0 ? p.y : (y > 0 ? cell - p.y : 0.0));
				if (v.r > 0.5) {
					to_on = min(to_on, length(far));
				} else {
					to_off = min(to_off, length(far));
				}
			}
		}
	}
	if (sum.r + has.x + has.y < 0.001) {
		return vec4(0.0);
	}
	float rag = WAVE * sin(dot(wp, vec2(0.023, 0.016)) + 1.6 * sin(dot(wp, vec2(-0.012, 0.021)))) + 8.0 * tanh((big(wp * 0.017 + 0.4) - 0.5) * 6.0) + (big(vec2(wp.x * 0.075, wp.y * 0.016)) - 0.5) * 12.0;  // 큰 굽이 + 잔 굽이 + 탄 풀 끝
	slope = abs(slope);
	float turn = smoothstep(0.1, 0.7, min(slope.x, slope.y) / (max(slope.x, slope.y) + 0.0001));  // 모서리인가 0~1
	rag *= rag > 0.0 ? 1.0 - turn : 0.4;  // 모서리는 물결이 메우지 않아 깎인 채로, 안으로는 얕게: 데는 자리에 불이 비지 않게
	float d = (sum.r - 0.5) * cell;
	d = (d < 0.0 ? d * 1.6 : d) + PUSH + rag;
	d = own > 0.5 ? max(d, to_off - BITE) : min(d, OUT - to_on);
	vec2 sw = wp + (vec2(big(wp * 0.004 + 0.1), big(wp * 0.004 + 0.6)) - 0.5) * 120.0;  // 결이 곧은 가로줄로 서지 않게 비틀어 읽는다 (33)
	float hair = big(vec2(sw.x * 0.007 + sw.y * 0.004, sw.y * 0.020 - sw.x * 0.007));  // 비스듬히 휘는 붓 결
	float bit = big(wp * 0.028 + 0.2);
	vec4 o = vec4(0.0);
	// 재: 붓 결만 남아 옅어진다
	if (has.y > 0.001) {
		float left = sum.b / has.y;
		float thin = mix(0.72, 0.34, left);
		float ad = (sum.r + has.y - 0.5) * cell + rag * 0.8 - 8.0;  // 재에는 판정이 없다: 칸 안쪽에서 풀어진다
		float strand = hair * 0.55 + big(wp * 0.011 + 0.3) * 0.25 + big(wp * 0.04) * 0.20;
		float a = smoothstep(thin, thin + 0.16, strand) * smoothstep(-10.0, 30.0, ad) * smoothstep(0.0, 0.35, left) * smoothstep(0.0, 0.4, has.y);
		o = over(o, mix(ink_col.rgb, ash_dark.rgb, 0.25 + 0.3 * strand), a * 0.55);
		// 막 꺼진 자리의 숯: 불에서 먼 한가운데부터 둥글게 비어 바깥으로 번진다 (37: 한꺼번에 비면 네모 구멍과 불 액자가 남았다). 불빛은 없다
		float gone = smoothstep(-0.12, 0.22, (1.0 - left) * 3.4 - warm * 3.0 - 0.2 + (big(wp * 0.009 + 0.2) - 0.5) * 1.2 + (bit - 0.5) * 0.5);
		o = over(o, ink_col.rgb * 0.9, (1.0 - gone) * (0.78 + 0.14 * hair) * smoothstep(-14.0, 6.0, ad) * smoothstep(0.0, 0.3, has.y));
	}
	// 곧 붙을 칸: 풀이 짙게 그을리고 바깥 가장자리에 불씨가 띄엄띄엄
	if (has.x > 0.001) {
		float grow = smoothstep(0.0, 1.0, sum.g / has.x);
		float cd = (sum.r + has.x - 0.5) * cell + PUSH + rag;
		float near = smoothstep(0.0, 0.35, has.x);
		float burnt = smoothstep(-6.0, 30.0, cd - 8.0) * smoothstep(0.72 - 0.5 * grow, 0.92 - 0.5 * grow, hair * 0.7 + big(wp * 0.008) * 0.3 + 0.15) * near;
		o = over(o, ink_col.rgb, burnt * 0.62);
		float spark = smoothstep(0.66 - 0.14 * grow, 0.72 - 0.14 * grow, bit) * (1.0 - smoothstep(4.0, 12.0, abs(cd - 6.0))) * smoothstep(0.0, 0.2, grow) * near;
		o = over(o, mix(body_col.rgb, core_col.rgb, (0.55 + 0.45 * sin(t * 8.0 + bit * 40.0)) * smoothstep(0.70 - 0.14 * grow, 0.80 - 0.14 * grow, bit)), spark);
	}
	// 타는 칸: 탄 땅, 속에서 타는 숯불, 바깥 선을 따라 타들어 가는 불
	// 바깥은 그을음이 마른 붓으로 번지다 풀어진다 (34: 칸의 네모 윤곽이 보였다). 불이 아니라 옅은 먹이라 데는 자리로 읽히지 않는다
	float soot = smoothstep(-26.0, 6.0, d + (bit - 0.5) * 22.0) * smoothstep(0.34, 0.66, hair * 0.65 + bit * 0.35) * smoothstep(0.0, 0.12, sum.r);
	o = over(o, ink_col.rgb, soot * 0.5);
	float cover = smoothstep(-3.0 - 7.0 * bit, 3.0 + 6.0 * bit, d);  // 번지는 폭만 넓히고 가운데는 전과 같은 자리: 데는 자리에서 불이 안 보이지 않게
	cover *= own > 0.5 ? 1.0 : 1.0 - 0.012 * min(to_on, OUT);  // 데지 않는 바깥 테는 멀어질수록 옅은 그을음
	if (cover > 0.0) {
		float calm = 1.0 - 0.75 * clamp(sum.a / max(sum.r, 0.2), 0.0, 1.0);
		calm *= own * smoothstep(0.0, 10.0, to_off - 6.0 * smoothstep(0.35, 0.65, big(wp * 0.012 + 0.5)));  // 불빛은 데는 칸 안에만: 바깥 테는 그을음뿐이다. 칸 끝에서 들쭉날쭉 0이 된다 (37)
		calm *= clamp((live + 0.5 * sum.b) / max(sum.r + sum.b, 0.05) * 1.3 - 0.3, 0.35, 1.0);  // 꺼져 가는 칸은 숯불이 어둡다 (끝까지 조금은 남아 데는 자리로 읽힌다)
		vec3 c = mix(ink_col.rgb * 0.55, ink_col.rgb * 1.5, smoothstep(0.35, 0.75, hair));
		float slow = big(wp * 0.006);
		float beat = 0.55 + 0.45 * sin(t * 2.6 + slow * 30.0);
		float vein = smoothstep(0.30, 1.0, 1.0 - abs(big(wp * 0.013 + 0.3) - 0.5) * 11.0);
		float coal = smoothstep(0.56, 0.72, big(wp * 0.015 + 0.7)) * (0.35 + 0.65 * bit) * (0.45 + 0.55 * beat);
		c = mix(c, deep_col.rgb, max(vein * 0.55, coal) * 0.85 * calm);
		c = mix(c, body_col.rgb, max(vein * 0.3, smoothstep(0.30, 0.75, coal)) * beat * calm);
		float rim = smoothstep(-1.0, 3.0, d) * (1.0 - smoothstep(4.0, 12.0, d + (bit - 0.5) * 14.0)) * mix(0.15, 1.0, smoothstep(0.40, 0.58, slow));  // 타는 선은 군데군데 끊긴다: 이어진 테는 윤곽선으로 읽혔다 (34)
		c = mix(c, mix(body_col.rgb, core_col.rgb, smoothstep(0.4, 0.7, big(vec2(wp.x, wp.y - t * 60.0) * 0.012))), rim * calm);
		o = over(o, c, cover * (0.78 + 0.14 * hair));
	}
	return o;
}

vec4 flames(vec2 uv) {
	float w = (1.0 - uv.y) * 1.08 - 0.08 - 0.36 * big(vec2(wp.x * 0.0068 + sd * 5.0, sd * 9.0));  // 0 = 밑동: 줄로 서지 않게 자리마다 오르내린다
	float ends = mix(1.0, smoothstep(0.0, 0.20, uv.x), open.x) * mix(1.0, smoothstep(0.0, 0.20, 1.0 - uv.x), open.y);
	float fuel = smoothstep(0.34, 0.62, big(vec2(wp.x * 0.0048 + sd * 7.0, sd * 11.0 + t * 0.10)));  // 잘 타는 데와 숨죽은 데
	float power = amount * (0.35 + 0.65 * ends) * mix(0.34, 1.0, max(fuel, open.z));
	power *= 1.0 - open.z * 0.62 * pow(abs(uv.x * 2.0 - 1.0), 1.6);  // 홀로 선 불은 가운데가 높다
	float up = max(w, 0.0);
	if (up > 1.32 * power) {  // 가장 높은 혀보다 위: 빈 곳
		return vec4(0.0);
	}
	float x = wp.x / (TONGUE * mix(1.0, 0.55, open.w)) + sd * 13.0;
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

// 둥근 불난 자리 (35): 붓이 가운데에서 바깥으로 번진다. 속은 마른 붓 결 사이로 바닥이 비치고, 가장자리는 혀처럼 갈라지고, 꺼질 때 가장자리부터.
vec4 pool_fire(vec2 p) {
	float r = length(p);
	if (r > cell + 12.0) {
		return vec4(0.0);
	}
	vec2 dir = p / max(r, 1.0);
	vec2 q = dir * cell;  // 둘레 위의 자리: 각도로 읽으면 생기는 이음매가 없다
	vec2 w = p + vec2(sd * 900.0, sd * 370.0);
	float wide = big(q * 0.009 + sd * 7.0);
	float lick = big(q * 0.019 + dir * t * -0.12 + sd * 3.0);  // 불 혀: 천천히 바뀐다
	float rim = cell - 26.0 + 36.0 * smoothstep(0.28, 0.72, lick * 0.7 + wide * 0.3);  // 맞는 원 안팎 (-26 ~ +10)
	float bit = big(w * 0.028);
	vec2 bend = p + (vec2(big(w * 0.008 + 0.1), big(w * 0.008 + 0.6)) - 0.5) * 150.0;  // 결이 바퀴살처럼 고르게 서지 않게 크게 비튼다
	float swirl = r * 0.006 + (big(w * 0.005) - 0.5) * 1.6;
	vec2 sdir = normalize(bend + vec2(0.01));
	sdir = vec2(sdir.x * cos(swirl) - sdir.y * sin(swirl), sdir.x * sin(swirl) + sdir.y * cos(swirl));
	float hair = big(w * 0.016 + 0.4) * 0.55 + mix(big(w * 0.03), big(sdir * 2.1 + r * 0.003 + sd), smoothstep(24.0, 80.0, r)) * 0.45;  // 휘어 번지는 굵은 붓 자국
	float front = rim * pool.x - (1.0 - pool.x) * 46.0 * (1.0 - hair);
	front = mix(front, -30.0, pool.y) + (bit + hair - 1.0) * 70.0 * pool.y * (1.0 - pool.y);
	float d = front - r;
	float left = 1.0 - pool.y;
	vec4 o = vec4(0.0);
	// 그을음: 결 사이로 바닥이 보인다. 꺼진 자리에는 이것만 남아 풀어진다
	float was = smoothstep(-2.0, 8.0, rim * pool.x - r);
	float dry = smoothstep(0.40, 0.62, hair * 0.7 + bit * 0.3);
	o = over(o, ink_col.rgb, was * (0.10 + 0.46 * dry) * left);
	float cover = smoothstep(-1.0, 5.0, d);
	if (cover > 0.0) {
		float slow = big(w * 0.006);
		float beat = 0.55 + 0.45 * sin(t * 2.6 + slow * 30.0);
		float vein = smoothstep(0.35, 1.0, 1.0 - abs(big(w * 0.013 + 0.3) - 0.5) * 11.0);
		float coal = smoothstep(0.54, 0.70, big(w * 0.015 + 0.7)) * (0.35 + 0.65 * bit);
		float hot = max(vein * 0.7, coal) * cover;
		o = over(o, mix(deep_col.rgb, body_col.rgb, clamp(hot * beat * 1.4, 0.0, 1.0)), hot * 0.8);
		// 가장자리의 불: 안쪽 끝이 혀 모양으로 풀리고 군데군데 끊긴다. 번지는 동안은 온통 이어진다
		float thick = 7.0 + 26.0 * smoothstep(0.35, 0.7, big(q * 0.021 + dir * (r * 0.004 - t * 0.16) + sd));
		float on = max(mix(0.25, 1.0, smoothstep(0.36, 0.52, wide)), 1.0 - smoothstep(0.7, 1.0, pool.x));
		float fire = smoothstep(-1.0, 3.0, d) * (1.0 - smoothstep(thick * 0.45, thick, d + (bit - 0.5) * 10.0)) * on;
		float heat = 0.26 + 0.52 * (1.0 - clamp(abs(d - thick * 0.3) / (thick * 0.5), 0.0, 1.0)) * (0.55 + 0.45 * hair);
		o = over(o, heat_col(heat), fire * 0.95);
	}
	return o;
}

void fragment() {
	if (kind > 0.87) {
		COLOR = wisp(UV);
	} else if (kind > 0.62) {
		COLOR = flames(UV);
	} else if (kind > 0.30) {
		COLOR = pool_fire(UV);
	} else {
		COLOR = ground();
	}
}
