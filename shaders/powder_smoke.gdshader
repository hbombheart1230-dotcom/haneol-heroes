shader_type canvas_item;
// 화약 연기 (PowderSmoke, 29 시마즈): 먼 겹은 작고 짙게 천천히, 가까운 겹은 크고 흐리게 빨리 흐른다. 가장자리가 뭉게뭉게 밀려든다.
// UV = 화면 가운데에서의 px. 네모 하나, 그리기 한 번. 또렷한 자리는 잡음을 안 읽고 끝낸다. 잡음 읽기 네 번.
#include "res://shaders/flow_common.gdshaderinc"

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
uniform vec3 fire_a = vec3(0.0);            // 불빛: 자리, 반지름 (0 = 없음)
uniform vec3 fire_b = vec3(0.0);

float hole(vec2 w, vec3 s) {
	return s.z <= 0.0 ? 9999.0 : length(w - s.xy) - s.z;
}

float lump(vec2 p, float lod) { // 0~1로 편 둥근 덩이. 거울처럼 접어 읽는다 (잡음 그림이 끝에서 안 이어져 줄로 번지던 것)
	return smoothstep(0.34, 0.66, textureLod(noise_tex, abs(fract(p * 0.9) * 2.0 - 1.0), lod).r);
}

float glow(vec2 w, vec3 f) {
	vec2 d = (w - f.xy) / max(f.z, 1.0);
	return f.z <= 0.0 ? 0.0 : exp(-dot(d, d) * 1.6);
}

void fragment() {
	vec2 w = mid + UV;
	// 또렷한 자리 밖으로 나간 px (예고는 넓게 남긴다)
	float s = min(hole(w, hero), hole(w, boss));
	s = min(s, min(hole(w, tell_a), min(hole(w, tell_b), hole(w, tell_c))) - 30.0);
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
		float curl = cut_k * exp(-pow((far_k - 115.0) / 95.0, 2.0));
		float turn = curl * 1.5 * sign(off);
		vec2 q = w + (dir * cos(turn) + nor * sin(turn)) * curl * 60.0;

		// 가까운 겹: 크고 흐리게
		vec2 pn = q / 880.0 - t * vec2(0.075, -0.052) + seed;
		float a1 = lump(pn, 4.0);
		float b1 = lump(pn + vec2(-0.030, -0.075), 4.0); // 빛 쪽으로 넉넉히 떨어진 자리와 견준다 (가까우면 잡음 그림의 한 눈금이 금처럼 드러남)
		// 먼 겹: 작고 짙게, 가까운 겹에 떠밀린다
		vec2 pf = q / 430.0 - t * vec2(-0.045, -0.085) + seed * 2.7 + (a1 - 0.5) * 0.16;
		float a2 = lump(pf, 3.2);
		float b2 = lump(pf + vec2(-0.034, -0.085), 3.2);
		float lit1 = clamp(0.5 + (a1 - b1) * 0.95, 0.0, 1.0);
		float lit2 = clamp(0.5 + (a2 - b2) * 0.85, 0.0, 1.0);

		float gap = cut_k * (1.0 - smoothstep(35.0, 125.0, far_k + (a2 - 0.5) * 60.0));
		float back = smoothstep(-30.0, 120.0, s + (a2 - 0.5) * 150.0) * (1.0 - gap);
		float front = smoothstep(0.0, 170.0, s + (a1 - 0.5) * 210.0) * smoothstep(0.12, 0.75, a1) * (1.0 - gap);

		vec3 far_c = mix(deep_col.rgb, body_col.rgb, smoothstep(0.15, 0.85, a2 * 0.55 + lit2 * 0.45));
		far_c = mix(far_c, core_col.rgb, smoothstep(0.50, 0.95, lit2) * 0.8);
		vec3 near_c = mix(body_col.rgb, core_col.rgb, smoothstep(0.2, 0.7, lit1));
		near_c = mix(near_c, hot_col.rgb, smoothstep(0.62, 0.95, lit1));

		// 불빛: 빛 쪽을 보는 덩이부터 주황으로
		float beat = 0.86 + 0.14 * sin(t * 11.0 + 2.0 * sin(t * 6.3));
		float f = clamp(glow(w, fire_a) + glow(w, fire_b), 0.0, 1.0) * beat;
		vec3 ember = vec3(1.0, 0.56, 0.20);
		far_c = mix(far_c, ember * (0.55 + 0.55 * a2), f * (0.45 + 0.40 * lit2));
		near_c = mix(near_c, ember * (0.70 + 0.45 * lit1), f * (0.35 + 0.45 * lit1));

		vec4 o = over(vec4(0.0), far_c, back * (0.80 + 0.16 * a2));
		o = over(o, near_c, front * 0.66);
		COLOR = o;
	}
}
