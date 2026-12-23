shader_type canvas_item;
// 광폭 기운의 뿌리 지도 (FrenzyAuraFx의 작은 화면 96×128): 칸마다 '몸 윤곽에서 위로 얼마나 피어올랐나'를 낸다.
// R = 1(윤곽·몸 안) → 0(끝), G = 그 자리의 몸. 기운이 온 길을 거꾸로 짚는다: 위로 오른 만큼 아래로, 끌린 만큼(trail) 되돌아,
// 벌어진 만큼(spread) 몸 가운데로. 몸 그림이 곧 뿌리라 자세가 바뀌어도 틈이 없다 (12-23 사용자 "살짝 뜬다").

uniform sampler2D body_tex : filter_linear, repeat_disable;
// 이 칸 자리(UV) → 몸 그림 자리: o + UV.x*mx + UV.y*my, 그리고 그림 안 칸 (시트일 때).
uniform vec2 o = vec2(0.0);
uniform vec2 mx = vec2(1.0, 0.0);
uniform vec2 my = vec2(0.0, 1.0);
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float reach = 0.4;
uniform vec2 trail = vec2(0.0);
uniform float axis = 0.5;
// 위로 갈수록 옆으로 벌어지는 폭 (칸 너비의 몫): 옆윤곽에서도 기운이 나온다.
uniform float spread = 0.13;
// 발밑 뿌리: 가운데 x, y, 반너비 (땅에서 시작하는 줄기).
uniform vec3 foot = vec3(0.5, 0.95, 0.15);

const int STEPS = 12;

float body(vec2 p, sampler2D t) {
	vec2 q = o + p.x * mx + p.y * my;
	if (q.x <= 0.0 || q.y <= 0.0 || q.x >= 1.0 || q.y >= 1.0) {
		return 0.0;
	}
	return texture(t, region.xy + q * region.zw).a;
}

// 이 자리의 기운이 s만큼 오르기 전에 있던 자리.
vec2 from(vec2 uv, float s) {
	float dx = axis - uv.x;
	return uv + vec2(sign(dx) * min(abs(dx), spread * s), reach * s) - trail * s * s;
}

void fragment() {
	float here = body(UV, body_tex);
	float hit = 2.0;
	float before = 0.0;
	for (int i = 0; i <= STEPS; i++) {  // 처음 몸에 닿는 데
		float s = float(i) / float(STEPS);
		if (body(from(UV, s), body_tex) > 0.5) {
			hit = s;
			break;
		}
		before = s;
	}
	if (hit > 0.0 && hit <= 1.0) {  // 층계가 지지 않게 윤곽을 좁혀 찾는다
		for (int i = 0; i < 4; i++) {
			float m = (before + hit) * 0.5;
			if (body(from(UV, m), body_tex) > 0.5) {
				hit = m;
			} else {
				before = m;
			}
		}
	}
	float f = clamp(1.0 - hit, 0.0, 1.0);
	float up = foot.y - UV.y;  // 발밑 땅에서 솟는 짧은 줄기 (고리·원이 아니라 가로로 스러지는 띠)
	float g = smoothstep(1.0, 0.25, abs(UV.x - foot.x) / foot.z) * smoothstep(-0.012, 0.012, up);
	f = max(f, g * clamp(0.93 - up / (reach * 0.5), 0.0, 1.0));
	COLOR = vec4(f, here, 0.0, 1.0);
}
