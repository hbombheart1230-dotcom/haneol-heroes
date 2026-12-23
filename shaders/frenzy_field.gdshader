shader_type canvas_item;
// 광폭 기운의 뿌리 지도 (FrenzyAuraFx의 작은 화면 96×128): 칸마다 '몸 윤곽에서 위로 얼마나 피어올랐나'를 낸다.
// R = 1(윤곽·몸 안) → 0(끝), G = 그 자리의 몸. 기운이 온 길을 거꾸로 짚는다: 위로 오른 만큼 아래로, 끌린 만큼(trail) 되돌아,
// 벌어진 만큼(flare) 몸 가운데로. 몸 그림이 곧 뿌리라 자세가 바뀌어도 틈이 없다 (12-23 사용자 "살짝 뜬다").

uniform sampler2D body_tex : filter_linear, repeat_disable;
// 이 칸 자리(UV) → 몸 그림 자리: o + UV.x*mx + UV.y*my, 그리고 그림 안 칸 (시트일 때).
uniform vec2 o = vec2(0.0);
uniform vec2 mx = vec2(1.0, 0.0);
uniform vec2 my = vec2(0.0, 1.0);
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float reach = 0.4;
uniform vec2 trail = vec2(0.0);
uniform float axis = 0.5;
uniform float flare = 0.4;
// 발밑 뿌리: 가운데 x, y, 반너비 (땅에서 시작하는 줄기).
uniform vec3 foot = vec3(0.5, 0.95, 0.15);

const int STEPS = 13;

float body(vec2 p, sampler2D t) {
	vec2 q = o + p.x * mx + p.y * my;
	if (q.x <= 0.0 || q.y <= 0.0 || q.x >= 1.0 || q.y >= 1.0) {
		return 0.0;
	}
	return texture(t, region.xy + q * region.zw).a;
}

void fragment() {
	float f = 0.0;
	float here = body(UV, body_tex);
	for (int i = 0; i <= STEPS; i++) {
		float s = float(i) / float(STEPS);
		vec2 p = UV + vec2((axis - UV.x) * flare * s * s, reach * s) - trail * s * s;
		float b = body(p, body_tex);
		float g = smoothstep(foot.z, foot.z * 0.55, abs(p.x - foot.x)) * smoothstep(0.022, 0.0, abs(p.y - foot.y)) * 0.8;
		f = max(f, clamp(max(b, g) * 1.4, 0.0, 1.0) * (1.0 - s));
	}
	COLOR = vec4(f, here, 0.0, 1.0);
}
