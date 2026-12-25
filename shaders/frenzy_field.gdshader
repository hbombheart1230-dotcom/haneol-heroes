shader_type canvas_item;
// 광폭 기운의 뿌리 지도 (FrenzyAuraFx의 작은 화면 96×144): 칸마다 '몸 윤곽에서 위로 얼마나 피어올랐나'를 낸다.
// R = 1(윤곽·몸 안) → 0(끝), G = 그 자리의 몸, B = 옆으로 부드럽게 스러지는 몫. 기운이 온 길을 거꾸로 짚는다: 위로 오른 만큼 아래로, 끌린 만큼(trail) 되돌아,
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
uniform float spread = 0.17;
// 옆윤곽을 부드럽게 하는 폭 (칸 너비의 몫).
uniform float soft = 0.025;

const int STEPS = 64;  // 한 걸음이 가는 깃대(~8px)보다 짧아야 한다: 24걸음(~10px)은 기운 깃대를 띄엄띄엄 놓쳐 빗살 층계가 보였다 (와키 12-25)

float body(vec2 p, sampler2D t) {
	vec2 q = o + p.x * mx + p.y * my;
	if (q.x <= 0.0 || q.y <= 0.0 || q.x >= 1.0 || q.y >= 1.0) {
		return 0.0;
	}
	return texture(t, region.xy + q * region.zw).a;
}

// 옆으로, 그리고 짚는 길을 따라 한 걸음만큼(v = 반 걸음) 번진 몸: 걸음 사이에 든 가는 칼날을 건너뛰면 옆이 빗살로 보인다.
float near(vec2 p, vec2 v, sampler2D t) {
	vec2 d = vec2(soft, 0.0);
	d *= 0.8;
	v *= 0.5;  // 세 줄(가운데·왼·오른)마다 반 걸음 간격 둘 중 큰 것: 가로로 누운 총도 어느 줄에서나 걸린다 (시마즈 12-25)
	return max(body(p + v, t), body(p - v, t)) * 0.36
			+ (max(body(p + d + v, t), body(p + d - v, t)) + max(body(p - d + v, t), body(p - d - v, t))) * 0.32;
}

// s에서 길의 반 걸음.
vec2 half_step(vec2 uv, float s) {
	float dx = axis - uv.x;
	return (vec2(abs(dx) > spread * s ? sign(dx) * spread : 0.0, reach) - trail * 2.0 * s) * 0.5 / float(STEPS);
}

// 이 자리의 기운이 s만큼 오르기 전에 있던 자리.
vec2 from(vec2 uv, float s) {
	float dx = axis - uv.x;
	return uv + vec2(sign(dx) * min(abs(dx), spread * s), reach * s) - trail * s * s;
}

void fragment() {
	float hit = 2.0;
	float before = 0.0;
	float side = 0.0;
	for (int i = 0; i <= STEPS; i++) {
		float s = float(i) / float(STEPS);
		float b = near(from(UV, s), half_step(UV, s), body_tex);
		side = max(side, b);
		if (hit > 1.0) {
			if (b > 0.12) {
				hit = s;  // 처음 몸에 닿는 데
			} else {
				before = s;
			}
		}
		if (side > 0.95) {
			break;  // 몸에 다 닿았다: 더 짚어도 달라지지 않는다
		}
	}
	if (hit > 0.0 && hit <= 1.0) {  // 층계가 지지 않게 윤곽을 좁혀 찾는다
		for (int i = 0; i < 4; i++) {
			float m = (before + hit) * 0.5;
			if (near(from(UV, m), half_step(UV, m), body_tex) > 0.12) {
				hit = m;
			} else {
				before = m;
			}
		}
	}
	COLOR = vec4(clamp(1.0 - hit, 0.0, 1.0), body(UV, body_tex), side, 1.0);
}
