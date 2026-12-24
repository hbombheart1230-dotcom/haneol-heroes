shader_type canvas_item;
// 화약 연기 (PowderSmoke, 29 시마즈): 먼 겹은 작고 짙게 천천히, 가까운 겹은 크고 흐리게 빨리 흐른다. 가장자리가 뭉게뭉게 밀려든다.
// UV = 화면 가운데에서의 px. 네모 하나, 그리기 한 번. 또렷한 자리는 잡음을 안 읽고 끝낸다. 무늬 읽기 두 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform sampler2D puff_tex : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform vec2 mid = vec2(0.0);
uniform float open_k = 0.0;                 // 0 아직 없음 → 1 다 덮음
uniform vec3 hero = vec3(0.0, 0.0, 230.0);  // 자리, 또렷한 반지름
uniform vec3 boss = vec3(0.0, 0.0, 150.0);
uniform vec3 tell_a = vec3(0.0);            // 예고 자리 (반지름 0 = 없음)
uniform vec3 tell_b = vec3(0.0);
uniform vec3 tell_c = vec3(0.0);
uniform vec4 cut = vec4(0.0);               // 내달은 길: 처음 자리, 끝 자리
uniform float cut_k = 0.0;                  // 1 막 갈라짐 → 0 메워짐
uniform vec3 burst = vec3(0.0);              // 터진 데와 지금까지 퍼진 반지름 (0 = 다 퍼졌음)
uniform float wash = 0.0;                   // 1 터진 연기가 영웅·대장을 스치는 중 → 0 둘레가 열림
uniform vec3 fire_a = vec3(0.0);            // 불빛: 자리, 반지름 (0 = 없음)
uniform vec3 fire_b = vec3(0.0);

float hole(vec2 w, vec3 s) {
	return s.z <= 0.0 ? 9999.0 : length(w - s.xy) - s.z;
}

vec2 puff(vec2 p) { // 뭉게구름 무늬 (PowderSmoke): r = 덩이 높이, g = 빛을 보는 정도 (미리 셈해 담음)
	return textureLod(puff_tex, p, 0.0).rg;
}

float glow(vec2 w, vec3 f) {
	vec2 d = (w - f.xy) / max(f.z, 1.0);
	return f.z <= 0.0 ? 0.0 : exp(-dot(d, d) * 1.6);
}

void fragment() {
	vec2 w = mid + UV;
	// 또렷한 자리 밖으로 나간 px (예고는 넓게 남긴다)
	float s = min(hole(w, hero), hole(w, boss)) + wash * 260.0;
	s = min(s, min(hole(w, tell_a), min(hole(w, tell_b), hole(w, tell_c))) - 30.0);
	if (burst.z > 0.0) {
		s = min(s, burst.z - length((w - burst.xy) * vec2(1.0, 1.12)));
	}
	s -= (1.0 - open_k) * 620.0; // 화면 밖에서 밀려 들어왔다 밀려 나간다
	if (s < -95.0) {
		COLOR = vec4(0.0);
	} else {
		// 내달은 길: 가운데는 비고, 두 옆은 길 쪽으로 말려 돈다
		vec2 ab = cut.zw - cut.xy;
		float len = max(length(ab), 1.0);
		vec2 dir = ab / len;
		vec2 nor = vec2(-dir.y, dir.x);
		vec2 rel = w - cut.xy;
		float off = dot(rel, nor);
		float far_k = length(rel - dir * clamp(dot(rel, dir), 0.0, len));
		float ck = (far_k - 150.0) / 95.0;
		float curl = cut_k * exp(-ck * ck);
		float turn = curl * 1.5 * sign(off);
		vec2 q = w + (dir * cos(turn) + nor * sin(turn)) * curl * 60.0;

		// 먼 겹: 작고 짙게, 위로 피어오른다
		vec2 pf = q / 300.0 + vec2(t * 14.0, t * 32.0) / 300.0 + seed;
		vec2 far_p = puff(pf);
		float a2 = far_p.x;
		float lit2 = far_p.y;
		// 가까운 겹: 크고 흐리게, 옆으로 빨리 흐른다
		vec2 pn = q / 620.0 + vec2(-t * 52.0, t * 26.0) / 620.0 + seed * 2.7 + (a2 - 0.5) * 0.02;
		vec2 near_p = puff(pn);
		float a1 = near_p.x;
		float lit1 = near_p.y;

		float gap = cut_k * (1.0 - smoothstep(70.0, 165.0, far_k + (a2 - 0.6) * 90.0));
		float back = smoothstep(-20.0, 70.0, s + (a2 - 0.6) * 110.0) * (1.0 - gap);
		float front = smoothstep(10.0, 130.0, s + (a1 - 0.55) * 150.0) * smoothstep(0.25, 0.75, a1) * (1.0 - gap);

		vec3 far_c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.12, 0.55, lit2 * 0.6 + a2 * 0.4));
		far_c = mix(far_c, core_col.rgb, smoothstep(0.50, 0.90, lit2) * 0.85);
		vec3 near_c = mix(body_col.rgb, core_col.rgb, smoothstep(0.25, 0.60, lit1));
		near_c = mix(near_c, hot_col.rgb, smoothstep(0.55, 0.95, lit1));

		// 불빛: 빛 쪽을 보는 덩이부터 주황으로
		float beat = 0.86 + 0.14 * sin(t * 11.0 + 2.0 * sin(t * 6.3));
		float f = clamp(glow(w, fire_a) + glow(w, fire_b), 0.0, 1.0) * beat;
		const vec3 EMBER = vec3(1.0, 0.56, 0.20);
		far_c = mix(far_c, EMBER * (0.5 + 0.5 * a2), f * (0.35 + 0.45 * lit2));
		near_c = mix(near_c, EMBER, f * (0.25 + 0.45 * lit1));

		vec4 o = over(vec4(0.0), far_c, back * (0.78 + 0.18 * a2));
		o = over(o, near_c, front * 0.62);
		COLOR = o;
	}
}
