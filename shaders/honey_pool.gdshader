shader_type canvas_item;
// 끈끈한 꿀 웅덩이 (HoneyPool, 29 묵포공): 두껍고 투명하고 반짝이는 물. 가장자리는 얇아 바닥이 비치고 가운데는 깊은 호박빛,
// 빛 쪽 가장자리에 둥근 윤기 한 줄, 테는 표면 장력으로 매끈하다. 잡음은 색의 아주 큰 얼룩에만 한 번 읽는다 (테·결에는 안 쓴다).
// UV = 떨어진 자리에서의 px. 네모 하나, 그리기 한 번.
#include "res://shaders/flow_common.gdshaderinc"

uniform float t = 0.0;
uniform float hit = 130.0;
uniform float reach = 260.0;
uniform float grow = 0.7;
uniform float dry_k = 0.0;
uniform vec2 foot = vec2(9999.0);   // 영웅 발 (이 노드 자리): 밟은 데가 오목하게 눌린다
uniform float pour = 0.0;           // 줄기가 붙고 있는 몫 1 → 0

const vec2 SUN = vec2(-0.55, -0.835); // 빛이 오는 쪽

float smax(float a, float b, float k) { // 두 방울이 닿으면 목이 이어져 하나로
	float h = clamp(0.5 + 0.5 * (a - b) / k, 0.0, 1.0);
	return mix(b, a, h) + k * h * (1.0 - h);
}

// 테 안쪽으로 몇 px 들어왔나: 가운데 웅덩이에서 혀 다섯이 차례로 흘러나와 붙는다. HoneyPool.depth와 같은 셈 (밟는 자리 = 보이는 자리).
float inside(vec2 p) {
	float k = 1.0 - clamp(t / grow, 0.0, 1.0);
	float open = 1.0 - k * k * k;
	float best = mix(hit * 0.4, reach * 0.68, open) - length(p);
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		float h = fract(seed * 7.13 + f * 0.618);
		float late = clamp((t - 0.10 * f) / (grow * 1.25), 0.0, 1.0);
		late = 1.0 - (1.0 - late) * (1.0 - late);
		float a = 6.28318 * (f + 0.85 * h) / 5.0 + seed * 6.28318;
		vec2 c = vec2(cos(a), sin(a)) * reach * mix(0.25, 0.44 + 0.24 * h, late);
		best = smax(best, reach * (0.17 + 0.25 * fract(h * 5.7)) * late - length(p - c), 30.0);
	}
	return best - dry_k * dry_k * 130.0;
}

void fragment() {
	vec2 p = UV;
	float w = inside(p);
	if (w < -26.0) {
		COLOR = vec4(0.0);
	} else {
		vec2 e = vec2(3.0, 0.0);
		vec2 grad = vec2(inside(p + e.xy) - inside(p - e.xy), inside(p + e.yx) - inside(p - e.yx)) / 6.0; // 안쪽을 가리킴
		float left_k = 1.0 - smoothstep(0.45, 1.0, dry_k);
		float on = smoothstep(-0.8, 1.2, w) * left_k;
		// 두께: 테에서 둥글게 솟아 평평해진다. 밟은 데는 눌리고 둘레가 도톰하다.
		float edge = clamp(w / 34.0, 0.0, 1.0);
		float high = sqrt(1.0 - (1.0 - edge) * (1.0 - edge));
		float slope = (1.0 - edge) / max(high, 0.22);
		vec2 lean = -grad * slope;             // 바깥으로 기운 표면
		vec2 fd = p - foot;
		float fr = length(fd * vec2(1.0, 1.55));
		float dent = exp(-pow(fr / 34.0, 2.0));
		float ring = exp(-pow((fr - 52.0) / 15.0, 2.0));
		lean += normalize(fd + vec2(0.001)) * ring * sign(fr - 52.0) * 0.45;
		// 줄기가 붙는 동안 가운데서 퍼지는 물결, 그 뒤엔 아주 느린 숨
		float r = length(p);
		lean += normalize(p + vec2(0.001)) * pour * 0.35 * sin(r / 13.0 - t * 15.0) * exp(-r / 95.0);
		lean += vec2(sin(p.y / 71.0 + t * 0.8 + seed * 9.0), sin(p.x / 87.0 - t * 0.6)) * 0.055 * edge;

		// 바닥 그림자 (빛 반대쪽으로 조금)
		float shade = smoothstep(-22.0, 6.0, inside(p + SUN * 9.0)) * left_k;
		vec4 o = over(vec4(0.0), ink_col.rgb, shade * 0.42);

		float thick = clamp(high * (0.42 + 0.58 * smoothstep(0.0, 190.0, w)) - dent * 0.34 + ring * 0.12, 0.0, 1.0);
		thick = clamp(thick + (textureLod(noise_tex, p / 900.0 + seed, 5.0).r - 0.5) * 0.35, 0.0, 1.0);
		// 얇은 데는 밝고 비침 → 두꺼운 데는 짙고 깊음
		vec3 c = mix(core_col.rgb, body_col.rgb, smoothstep(0.10, 0.50, thick));
		c = mix(c, deep_col.rgb, smoothstep(0.42, 1.0, thick) * 0.85);
		o = over(o, c, on * mix(0.42, 0.86, smoothstep(0.05, 0.85, thick)));
		// 빛이 지나가 모이는 곳: 빛 반대쪽 테 안이 안에서부터 밝다
		float away = clamp(dot(-grad, -SUN), 0.0, 1.0);
		o = over(o, core_col.rgb, on * away * smoothstep(3.0, 14.0, w) * (1.0 - smoothstep(20.0, 62.0, w)) * 0.62);
		// 테: 가는 짙은 선 (물방울 끝)
		o = over(o, deep_col.rgb * 0.62, on * (1.0 - smoothstep(0.8, 4.2, w)) * 0.75);
		// 윤기: 표면 기울기가 빛과 맞는 자리만 — 빛 쪽 테를 따라 둥근 한 줄
		vec3 nrm = normalize(vec3(lean, 1.0));
		float sheen = dot(nrm, normalize(vec3(SUN * 0.92, 1.0)));
		o = over(o, hot_col.rgb, on * smoothstep(0.972, 0.994, sheen) * 0.95);
		o = over(o, hot_col.rgb, on * smoothstep(0.86, 0.985, sheen) * 0.24);
		// 테를 따라 도는 둘째 빛: 끊기며 느리게 미끄러진다 (곧은 줄은 유리처럼 굳어 보인다)
		float turn = atan(p.y, p.x);
		float arc = exp(-pow((w - 33.0 - 5.0 * sin(turn * 3.0 + t * 0.7)) / 4.6, 2.0));
		arc *= smoothstep(0.35, 0.85, dot(-grad, SUN)) * smoothstep(-0.25, 0.35, sin(turn * 5.0 + t * 0.45 + seed * 9.0));
		o = over(o, hot_col.rgb, on * arc * 0.62);
		// 속에서 일렁이는 빛 그물
		float net = sin(p.x / 41.0 + 1.3 * sin(p.y / 57.0 + t * 0.7)) * sin(p.y / 37.0 + 1.1 * sin(p.x / 63.0 - t * 0.55));
		o = over(o, core_col.rgb, on * smoothstep(18.0, 60.0, w) * pow(1.0 - abs(net), 7.0) * 0.30);
		COLOR = o;
	}
}
