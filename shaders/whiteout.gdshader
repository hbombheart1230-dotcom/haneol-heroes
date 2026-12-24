shader_type canvas_item;
// 앞이 좁아지는 눈보라 (Whiteout, 27 모용희): 화면 가장자리부터 하얘지고, 영웅·대장 둘레와 지금 떠 있는 예고 자리는 뚫려 있다. 어둡게 하지 않는다.
// UV = 화면 가운데에서의 px (바닥 자리는 mid + UV). 네모 하나, 그리기 한 번, 잡음 읽기 두 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float smoke = 0.0;         // 1 = 화약 연기: 바람결 대신 뭉게뭉게, 눈발 없음
uniform vec2 mid = vec2(0.0);      // 화면 가운데 (바닥 자리)
uniform vec2 wind = vec2(0.0, 1.0);
uniform float open_k = 0.0;        // 0 아직 없음 → 1 다 덮음
uniform vec3 hero = vec3(0.0, 0.0, 230.0);  // 자리, 또렷한 반지름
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
	float hair = tile(vec2(q.x / 900.0 - t * 1.15, q.y / 95.0) + seed * 2.3);
	if (smoke > 0.5) { // 둥글게 말려 오르는 연기: 큰 결이 작은 결을 비튼다
		big = tile(w / 640.0 + vec2(t * 0.018, t * 0.05) + seed);
		vec2 curl = (vec2(big, tile(w.yx / 700.0 - vec2(t * 0.03, 0.0) + seed * 3.1)) - 0.5) * 0.42;
		hair = tile(w / 330.0 + curl + vec2(-t * 0.03, t * 0.09));
	}
	float rough = (big - 0.5) * 150.0;
	float v = veil(w, hero, 150.0, rough * 0.7);
	v *= veil(w, boss, 90.0, rough * 0.4);
	v *= veil(w, tell_a, 50.0, 0.0) * veil(w, tell_b, 50.0, 0.0) * veil(w, tell_c, 50.0, 0.0);
	v *= smoothstep(1.0 - open_k * 1.3, 1.3 - open_k * 1.3, 0.35 + 0.65 * big);

	// 흰 장막: 붓결처럼 갈라지며 바람 쪽으로 흐른다
	float body_a = v * (0.74 + 0.20 * smoothstep(0.35, 0.65, big));
	vec4 o = vec4(mix(core_col.rgb, hot_col.rgb, smoothstep(0.35, 0.62, hair)), body_a);
	o = over(o, body_col.rgb, v * smoothstep(0.60, 0.74, 1.0 - hair) * 0.35);
	// 스치는 눈발: 또렷한 자리에도 몇 줄 지나가 바람 쪽이 읽힌다
	vec2 c = vec2((q.x - t * 1050.0) / 150.0, q.y / 34.0);
	vec2 id = floor(c);
	float h = hash(id);
	vec2 f = fract(c) - 0.5;
	float flake = (1.0 - smoothstep(0.04, 0.11, abs(f.y - (h - 0.5) * 0.6))) * smoothstep(0.42, 0.0, abs(f.x)) * step(0.80, h) * (1.0 - smoke);
	o = over(o, hot_col.rgb, flake * open_k * mix(0.35, 0.9, v));
	COLOR = o;
}
