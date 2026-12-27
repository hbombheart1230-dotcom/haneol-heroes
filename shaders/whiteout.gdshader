shader_type canvas_item;
// 앞이 좁아지는 눈보라 (Whiteout, 27 모용희): 화면 가장자리부터 하얘지고, 영웅·대장 둘레와 지금 떠 있는 예고 자리는 뚫려 있다. 어둡게 하지 않는다.
// UV = 화면 가운데에서의 px (바닥 자리는 mid + UV). 네모 하나, 그리기 한 번, 잡음 읽기 두 번.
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

void fragment() {
	vec2 w = mid + UV;
	vec2 q = vec2(dot(w, wind), dot(w, vec2(-wind.y, wind.x)));  // x = 바람 따라
	float big = tile(vec2(q.x / 1300.0 - t * 0.42, q.y / 420.0) + seed);
	float sway = q.y + 26.0 * sin(q.x / 210.0 - t * 2.6);  // 돌풍에 휘는 결: 곧고 긴 줄이면 폭포로 읽힌다 (12-28)
	float hair = tile(vec2(q.x / 420.0 - t * 2.3, sway / 190.0) + seed * 2.3);
	float rough = (big - 0.5) * 150.0;
	float v = veil(w, hero, 150.0, rough * 0.7);
	// 걷힌 길: 영웅 발치에서 바람 가는 쪽으로 벌어지는 부채꼴. 끝은 안개로 스민다
	float ridge = 0.0;
	if (lane > 0.0) {
		vec2 r = w - hero.xy;
		vec2 l = vec2(dot(r, wind), dot(r, vec2(-wind.y, wind.x)));
		float along = l.x / lane;
		float half_w = 62.0 + 46.0 * clamp(along, 0.0, 1.0) + rough * 0.32;
		float inside = smoothstep(-0.05, 0.12, along) * (1.0 - smoothstep(0.86, 1.08, along + (big - 0.5) * 0.2));
		v *= 1.0 - inside * (1.0 - smoothstep(half_w, half_w + 30.0, abs(l.y)));
		// 양옆으로 밀려 쌓인 눈둑
		float e = (abs(l.y) - half_w - 16.0) / 17.0;
		ridge = inside * exp(-e * e) * smoothstep(0.30, 0.62, big * 0.6 + hair * 0.4) * open_k;
	}
	v *= veil(w, boss, 90.0, rough * 0.4);
	v *= veil(w, tell_a, 50.0, 0.0) * veil(w, tell_b, 50.0, 0.0) * veil(w, tell_c, 50.0, 0.0);
	v *= smoothstep(1.0 - open_k * 1.3, 1.3 - open_k * 1.3, 0.35 + 0.65 * big);

	// 흰 장막: 붓결처럼 갈라지며 바람 쪽으로 흐른다
	float body_a = v * (0.74 + 0.20 * smoothstep(0.35, 0.65, big));
	vec4 o = vec4(mix(core_col.rgb, hot_col.rgb, smoothstep(0.35, 0.62, hair)), body_a);
	o = over(o, body_col.rgb, v * smoothstep(0.60, 0.74, 1.0 - hair) * 0.35);
	o = over(o, mix(core_col.rgb, hot_col.rgb, hair), ridge * 0.9);
	// 스치는 눈발: 또렷한 자리에도 몇 줄 지나가 바람 쪽이 읽힌다
	vec2 c = vec2((q.x - t * 820.0) / 46.0, sway / 38.0);
	vec2 id = floor(c);
	float h = hash(id);
	vec2 f = (fract(c) - 0.5 - vec2(fract(h * 7.3) - 0.5, fract(h * 13.7) - 0.5) * 0.5) * vec2(46.0 / 1.7, 38.0);  // 바람 쪽으로 조금 긴 눈송이
	float r_px = 2.2 + 4.6 * fract(h * 31.0);
	float flake = (1.0 - smoothstep(r_px * 0.55, r_px, length(f))) * step(mix(0.82, 0.45, v), h);
	o = over(o, hot_col.rgb, flake * open_k * mix(0.6, 0.95, v));
	o = over(o, body_col.rgb, (1.0 - smoothstep(r_px * 0.5, r_px, length(f - vec2(1.0, 3.0)))) * step(0.45, h) * (1.0 - flake) * v * open_k * 0.45);  // 흰 장막 위에서도 송이가 보이게 아래쪽 그늘
	COLOR = o;
}
