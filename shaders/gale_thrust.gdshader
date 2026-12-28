shader_type canvas_item;
// 모였다가 한 번에 치는 바람 (GaleThrust, 34 와키자카 광폭 돌진). +x = 겨눈 쪽. 그림 없음, 잡음 하나와 바람 색 띠.
// MultiMesh: 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 바람 줄 · 1~2 찢긴 바람 조각), y = 줄의 길이 0..1. INSTANCE_CUSTOM = (벗어난 몫 -1..1, 늦음, 씨, 굵기 몫).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D tone_tex : filter_linear;
uniform bool pull = false;
uniform float t = 0.0;  // 친 뒤 초 (당기는 동안은 음수)
uniform float lead = 0.4;
uniform float reach = 230.0;
uniform float fade = 0.0;  // 예고가 끊겨 제자리에서 옅어진 몫
uniform vec2 size = vec2(460.0, 55.0);  // 띠 길이, 반 너비

varying flat vec4 k;  // 부분, 씨, 벗어난 몫, 마른 몫
varying vec2 q;
varying float push;  // 뭉친 몫 (밝은 결)

// 당겨지는 길: 앞 옆에서 (띠 밖) 돌아 몸 뒤로, 갈수록 빨리
vec2 drawn(float p, vec4 c) {
	float e = p < 0.0 ? 0.35 * p : p * (0.35 + 0.65 * min(p, 1.0));  // 0에서 꺾이지 않게 (꺾이면 ㄱ자 조각으로 보였다)
	float ang = mix(0.8 + 0.7 * c.z, 3.0 - 0.7 * c.y, e);
	float r = reach * mix(0.6 + 0.5 * abs(c.x), 0.33 + 0.3 * abs(c.x), e) + reach * 0.6 * min(p, 0.0) * min(p, 0.0);  // 아직 안 들어온 꼬리는 밖에서 휘어 온다. 안팎 차례를 지켜 나란히 감긴다 (한 점에서 벌어지면 날개로 읽힌다)
	return vec2(cos(ang), sin(ang) * (c.x < 0.0 ? -1.0 : 1.0)) * r;
}

// 휘감기는 각: 앞(+x)으로 돌아 나간다
float coil(float p, vec4 c) {
	float i = abs(c.x) * 8.0 + 0.5;
	return p * 7.0 - t * 15.0 + c.x * 1.1 + (i > 3.0 && mod(i, 3.0) > 1.0 ? 2.3 : 0.0);  // 넷은 한 다발로 나란히 휘고 둘만 가로지른다 (고르게 어긋나면 바구니처럼 엮인다)
}

// 꿰뚫는 길: 몸 뒤에서 띠 끝 한 점으로
vec2 loosed(float p, vec4 c) {
	float env = sqrt(clamp(0.2 + p / 0.25, 0.0, 1.0)) * pow(1.0 - clamp((p - 0.55) / 0.45, 0.0, 1.0), 0.8);
	float y = c.x * 0.64 * env + 0.12 * sin(p * 9.0 - t * 20.0 + c.z * 25.0) * (1.0 - p);
	y = mix(y, 0.62 * env * (1.0 - 0.3 * abs(c.x)) * sin(coil(p, c)), smoothstep(0.03, 0.11, t));  // 뻗은 뒤에는 앞으로 휘감긴다 (곧은 줄이 나란하면 돌기둥·나무껍질)
	return vec2(mix(-70.0, size.x, p), y * size.y);
}

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float v = VERTEX.x - part * 4.0;
	float u = VERTEX.y;
	vec4 c = INSTANCE_CUSTOM;
	vec2 pos = vec2(0.0);
	float gone = 0.0;
	push = 0.0;
	if (pull) {
		float run = clamp((t + lead) / lead, 0.0, 1.0);
		float late = c.y * 0.4;
		float head = (run - late) / (1.0 - late);
		float p = head - u * 0.78 * (1.0 - 0.2 * run);
		vec2 a = drawn(p, c);
		vec2 way = drawn(p - 0.02, c) - drawn(p + 0.02, c);
		vec2 n = normalize(vec2(-way.y, way.x) + vec2(0.0001, 0.0));
		float body = pow(1.0 - u, 0.8) * smoothstep(0.0, 0.4, u) * smoothstep(0.0, 0.3, run - late * 0.6);
		push = clamp(p, 0.0, 1.0);
		gone = clamp(t / 0.14, 0.0, 1.0);
		float fly = 1.0 - pow(1.0 - gone, 2.0);
		a = vec2(a.x + reach * 1.5 * fly * (1.0 - 0.75 * u), mix(a.y, clamp(a.y, -size.y, size.y), fly));  // 활시위가 놓이듯
		n = normalize(mix(n, vec2(0.0, 1.0), fly) + vec2(0.0, 0.0001));
		pos = a + n * v * mix(8.0, 30.0 + 10.0 * c.w, smoothstep(0.2, 0.9, sin(3.14159 * abs(c.x)))) * (0.45 + 1.0 * push) * body * (1.0 - gone);
	} else if (part < 0.5) {
		float head = 1.0 - pow(1.0 - clamp((t - 0.02 * c.y * abs(c.x)) / 0.12, 0.0, 1.0), 3.0);
		float tail = pow(clamp((t - 0.08 - 0.17 * c.y) / 0.36, 0.0, 1.0), 1.3) * 0.96;
		float p = mix(tail, head, u);
		vec2 way = loosed(p + 0.01, c) - loosed(p - 0.01, c);
		vec2 at = loosed(p, c) * vec2(1.0, 1.0 - 0.85 * u * u * u);  // 뻗는 동안에도 앞끝은 한 점
		vec2 n = normalize(vec2(-way.y, way.x) + vec2(0.0001, 0.0));
		float wide = mix(0.8, 0.24, sqrt(abs(c.x))) * (0.8 + 0.4 * c.w) * size.y;
		float body = pow(1.0 - u, 0.55) * smoothstep(0.0, 0.5, u);  // 꼬리는 줄마다 엇갈려 가늘게 빠진다
		push = 1.0 - smoothstep(0.08, 0.35, t);
		gone = smoothstep(0.22, 0.52, t);
		float wrap = smoothstep(0.03, 0.11, t);
		wide *= mix(1.0, 0.5 + 1.0 * abs(cos(coil(p, c))), wrap);  // 앞을 지날 때 넓고 돌아설 때 가늘다
		wide *= mix(1.0, mod(abs(c.x) * 8.0 + 0.5, 3.0) > 2.0 ? 0.0 : 1.2, smoothstep(0.05, 0.13, t));  // 줄을 덜어 사이로 바닥이 비친다
		pos = at + n * v * wide * body * (1.0 - 0.35 * gone);
		pos.y = clamp(pos.y, -size.y, size.y);  // 판정 띠 밖으로 나가지 않는다
	} else {
		float r = fract(c.z * 17.3 + part * 0.37);
		float r2 = fract(c.y * 31.7 + part * 0.61);
		float slow = 1.0 - exp(-max(t, 0.0) * (6.0 + 5.0 * r));
		gone = clamp(t / (0.25 + 0.25 * r2), 0.0, 1.0);
		vec2 at = vec2(size.x * (0.15 + 0.95 * r) * slow, (r2 * 2.0 - 1.0) * size.y * (0.3 + 0.65 * slow));
		pos = at + vec2((u - 0.5) * (16.0 + 26.0 * r2), v * (1.4 + 2.0 * r)) * (1.0 - gone);
		push = 0.8;
	}
	k = vec4(part, c.z, c.x, gone);
	q = vec2(v, u);
	VERTEX = gone < 1.0 ? pos : vec2(0.0);
}

float soft(vec2 p) {
	return smoothstep(0.26, 0.74, texture(noise_tex, p).r);
}

void fragment() {
	float v = q.x;
	float u = q.y;
	float hair = soft(vec2(u * 0.34 + k.y * 7.0 - t * 0.5, v * 0.17 + k.y * 3.0));
	float fine = soft(vec2(u * 0.5 + k.y * 3.0 - t * 0.9, v * 0.42 + k.y * 5.0));
	float loose = pull ? 0.0 : smoothstep(0.04, 0.16, t);
	float lim = 1.0 - (0.45 + 0.3 * loose) * fine * (0.3 + 0.7 * mix(u, 1.0, 0.6 * loose));  // 앞은 꽉 차고 꼬리로 갈수록 비백
	float a = 1.0 - smoothstep(lim - 0.12, lim, abs(v));
	float g = 0.42 + 0.75 * (hair - 0.4) + 0.4 * (fine - 0.5) + 0.3 * push - 0.2 * abs(v);
	g = mix(g, 0.04, smoothstep(lim - 0.24, lim - 0.08, abs(v)) * (pull ? 0.6 : 0.75 * smoothstep(0.3, 0.8, k.z * sign(v))));  // 가는 먹 테: 창은 바깥 줄의 바깥쪽에만 (줄마다 두르면 빗살이 된다)
	if (k.x > 0.5) {
		a = 1.0 - smoothstep(0.5, 1.0, max(abs(v), abs(u * 2.0 - 1.0)));
		g = 0.9;
	}
	a *= smoothstep(k.w * 1.15 - 0.25, k.w * 1.15 + 0.02, hair * 0.55 + fine * 0.4 + 0.1);
	COLOR = vec4(texture(tone_tex, vec2(clamp(g, 0.01, 0.99), 0.5)).rgb, a * 0.96 * (1.0 - fade));
}
