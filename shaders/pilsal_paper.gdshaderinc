// 접히는 종이의 자리 셈 (PilsalPaper, S20 12-23: 폰에서 매 틀 셈하던 것을 꼭짓점 셰이더로 옮김). 면과 먹 그림이 같은 셈을 쓴다.
// 꼭짓점: VERTEX.x = 줄을 따라 -1~1 + 4 × 장 (0·1 골목 양옆, 2 영웅이 있던 쪽), VERTEX.y = 접힌 선 0 → 끝 1 + 4 × 폭.
// tests/test_pilsal_paper.gd의 rib이 같은 셈이다 — 바꾸면 함께 바꾼다.

const int CROSS = 5;
const int LAST = 3;  // 마지막 폭 (폭 넷)

uniform vec2 dir = vec2(0.0, 1.0);
uniform vec4 span = vec4(185.0, 110.0, 1800.0, 240.0);  // 어귀까지 · 골목 반 너비 · 줄 길이 · 폭 너비 (px)
uniform vec4 starts;
uniform vec4 lands;
uniform vec4 bend;
uniform vec2 flap = vec2(1.75, 0.16);  // 머리 위에 서는 각 · 내리치는 몫
uniform float lock_s = 0.0;  // 굳은 때부터 치는 때까지 (초). 0 = 안 그림 (예열)
uniform float now = 0.0;
uniform float spread = 0.05;
uniform float settled = 0.0;  // 쳤다: 앞 폭들은 번짐 없이
uniform vec2 ripple = vec2(0.0);  // 치고 난 물결 세기 · 때
uniform float pull = 0.0;  // 걷힘 (px)
uniform float lift = 0.8;

float turn(int i, float t) {
	float k = t / lock_s;
	if (i < LAST) {
		float u = clamp((k - starts[i]) / (lands[i] - starts[i]), 0.0, 1.0);
		return PI * u * u * (2.0 - u);
	}
	float hit = lands[i] - flap.y;
	if (k < hit) {
		return flap.x * (1.0 - pow(1.0 - clamp((k - starts[i]) / (hit - starts[i]), 0.0, 1.0), 2.2));
	}
	float s = clamp((k - hit) / flap.y, 0.0, 1.0);
	return mix(flap.x, PI, s * s);
}

vec2 out_of(int side) {
	return side == 2 ? -dir : vec2(dir.y, -dir.x) * (side == 0 ? 1.0 : -1.0);  // Vector2.orthogonal()과 같은 쪽
}

// 종이 위 자리. ang = 그 자리 면의 각.
vec2 fold_at(vec2 code, out float ang, out int side, out int i, out vec2 on) {
	side = int(floor((code.x + 2.0) / 4.0));
	i = int(floor((code.y + 1.0) / 4.0));
	on = code - vec2(float(side), float(i)) * 4.0;
	ang = 0.0;
	if (lock_s <= 0.0 || (i > 0 && now <= starts[i] * lock_s)) {
		return vec2(0.0);  // 아직 안 보이는 폭: 한 점으로
	}
	vec2 away = out_of(side);
	vec2 along = side == 2 ? vec2(dir.y, -dir.x) : dir;
	float far = side == 2 ? abs(on.x) : (on.x + 1.0) * 0.5;
	float th = turn(i, now - far * spread * lock_s * (i < LAST ? 1.0 - settled : 1.0));
	float curl = bend[i] + (i == LAST ? ripple.x * sin(far * 16.0 - ripple.y) : 0.0);
	float step_px = span.w / float(CROSS);
	float deep = span.w * float(LAST + 1 - i);
	float high = 0.0;
	for (int j = 1; j <= CROSS; j++) {
		float part = on.y * float(CROSS) - float(j - 1);
		part = j < CROSS ? clamp(part, 0.0, 1.0) : max(part, 0.0);
		float a = clamp(th + curl * (float(j) / float(CROSS) - 0.2) * 1.4, -0.1, PI + 0.3);
		deep += cos(a) * step_px * part;
		high = max(high + sin(a) * step_px * part, 0.0);
	}
	ang = clamp(th + curl * (on.y - 0.2) * 1.4, -0.1, PI + 0.3);
	vec2 root = side == 2 ? dir * span.x : dir * (span.x + span.z * 0.5) + away * span.y;
	vec2 p = root + away * (deep + pull) + vec2(0.0, -high * lift);
	p -= away * min(dot(p - root, away), 0.0);  // 골목 안으로는 넘어오지 않는다
	return p + along * on.x * span.z * 0.5;
}
