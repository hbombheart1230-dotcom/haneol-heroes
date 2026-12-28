shader_type canvas_item;
// 앞이 좁아지는 눈보라 (Whiteout, 27 모용희): 화면 가장자리부터 하얘지고, 영웅·대장 둘레와 지금 떠 있는 예고 자리는 뚫려 있다. 어둡게 하지 않는다.
// UV = 화면 가운데에서의 px (바닥 자리는 mid + UV). 네모 하나, 그리기 한 번, 잡음 읽기 세 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform vec2 mid = vec2(0.0);      // 화면 가운데 (바닥 자리)
uniform vec2 wind = vec2(0.0, 1.0);
uniform float open_k = 0.0;        // 0 아직 없음 → 1 다 덮음
uniform vec3 hero = vec3(0.0, 0.0, 230.0);  // 자리, 또렷한 반지름
uniform float lane = 0.0;          // 영웅에게서 바람 가는 쪽으로 걷힌 길 (px, 0 = 없음)
uniform vec3 boss = vec3(0.0, 0.0, 150.0);
uniform vec3 tell_a = vec3(0.0);   // 예고 자리 (반지름 0 = 없음)
uniform vec3 tell_b = vec3(0.0);
uniform vec3 tell_c = vec3(0.0);

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(12.71, 78.23))) * 4375.85);
}

float tile(vec2 p) {
	return textureLod(noise_tex, fract(p * 1.8), 0.0).r;
}

// 이 자리가 얼마나 가려지나: 또렷한 원 밖으로 갈수록 1
float veil(vec2 w, vec3 s, float soft, float rough) {
	return s.z <= 0.0 ? 1.0 : smoothstep(s.z, s.z + soft, length(w - s.xy) + rough);
}

// 눈송이 한 켜 (칸마다 하나): 흰 송이와 그 아래 그늘
vec4 flakes(vec4 o, vec2 c, vec2 cell, float r0, float r1, float rare, float v, float salt) {
	float h = hash(floor(c) + vec2(salt, 0.0));
	vec2 f = (fract(c) - 0.5 - vec2(fract(h * 7.3) - 0.5, fract(h * 13.7) - 0.5) * 0.4) * cell;
	float r_px = r0 + r1 * fract(h * 31.0);
	float there = step(rare, h) * open_k;
	float white = (1.0 - smoothstep(r_px * 0.55, r_px, length(f))) * there;
	o = over(o, body_col.rgb * 0.86, (1.0 - smoothstep(r_px * 0.6, r_px * 1.25, length(f - vec2(1.2, 2.6)))) * there * (1.0 - white) * (0.25 + 0.5 * v));
	return over(o, hot_col.rgb, white * (0.6 + 0.35 * v));
}

void fragment() {
	vec2 w = mid + UV;
	vec2 q = vec2(dot(w, wind), dot(w, vec2(-wind.y, wind.x)));  // x = 바람 따라
	float big = tile(vec2(q.x / 1500.0 - t * 0.26, q.y / 1100.0) + seed);  // 결을 길게 늘이면 폭포로 읽힌다 (12-28): 뭉게뭉게
	float sway = q.y + 26.0 * sin(q.x / 210.0 - t * 2.6);
	vec2 pa = vec2(q.x / 760.0 - t * 0.62, sway / 640.0) + seed * 2.3;
	float puff = tile(pa);
	float lit = clamp((puff - tile(pa + vec2(0.020, 0.016))) * 2.6 + 0.5, 0.0, 1.0);  // 눈구름의 볕과 그늘
	float rough = (big - 0.5) * 150.0;
	float v = veil(w, hero, 150.0, rough * 0.7);
	// 걷힌 길: 영웅 발치에서 바람 가는 쪽으로 벌어지는 부채꼴. 끝은 안개로 스민다
	if (lane > 0.0) {
		vec2 r = w - hero.xy;
		vec2 l = vec2(dot(r, wind), dot(r, vec2(-wind.y, wind.x)));
		float along = l.x / lane;
		float half_w = 54.0 + 40.0 * clamp(along, 0.0, 1.0) + rough * 0.42;
		float inside = smoothstep(-0.05, 0.12, along) * (1.0 - smoothstep(0.86, 1.08, along + (big - 0.5) * 0.2));
		v *= 1.0 - inside * (1.0 - smoothstep(half_w, half_w + 40.0, abs(l.y)));
	}
	v *= veil(w, boss, 90.0, rough * 0.4);
	v *= veil(w, tell_a, 50.0, 0.0) * veil(w, tell_b, 50.0, 0.0) * veil(w, tell_c, 50.0, 0.0);
	v *= smoothstep(1.0 - open_k * 1.3, 1.3 - open_k * 1.3, 0.35 + 0.65 * big);

	// 눈구름: 볕 든 데는 희고 그늘은 옅은 푸른 잿빛
	vec3 snow = mix(mix(body_col.rgb, core_col.rgb, smoothstep(0.1, 0.55, lit)), hot_col.rgb, smoothstep(0.5, 1.0, lit));
	vec4 o = vec4(snow, v * (0.70 + 0.26 * smoothstep(0.3, 0.65, puff * 0.6 + big * 0.4)));
	// 날리는 눈송이 두 켜: 바람 쪽으로 길쭉하다. 또렷한 자리에는 작은 것만 드문드문
	o = flakes(o, vec2((q.x - t * 820.0) / 46.0, sway / 30.0), vec2(46.0 / 2.6, 30.0), 2.2, 3.6, mix(0.82, 0.45, v), v, 0.0);
	o = flakes(o, vec2((q.x - t * 1150.0) / 110.0, sway / 52.0 + 0.37), vec2(110.0 / 4.2, 52.0), 3.2, 3.0, mix(1.0, 0.5, v), v, 17.0);
	COLOR = o;
}
