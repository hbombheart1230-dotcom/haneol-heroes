shader_type canvas_item;
// 밀려가는 물마루 (WaveFront, 33): 위에서 내려다본 물 한 장 — 짙은 물몸 → 말려 넘어가는 흰 마루 → 발치 그늘. 자리·말림·빠짐은 남은 시간(due)으로 셈한다. 그림 파일 없음.
// 물몸의 붓결은 물마루와 나란하다 (나아가는 쪽으로 그으면 속도선으로 읽힌다). 흰 결은 마루에서만 넘어가는 쪽으로 감긴다.
// 꼭짓점 x = -1..1 (물마루를 따라) + 4 × 부분 (0 물 · 1 물방울), y = 0 뒤 → 1 앞.
// INSTANCE_CUSTOM = (늦음, 키 px, 물방울이 기운 쪽, 씨) · COLOR = (1, 물방울 자리 0..1, 세기, 물이면 1).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.45, 0.76, 0.62, 1.0);
uniform vec4 body : source_color = vec4(0.09, 0.42, 0.32, 1.0);
uniform vec4 deep : source_color = vec4(0.04, 0.22, 0.17, 1.0);
uniform vec4 ink : source_color = vec4(0.02, 0.08, 0.06, 1.0);
uniform bool air = false;
uniform vec2 due = vec2(-99.0);
uniform vec2 stay = vec2(0.3, 0.3);
uniform float fade = 0.4;
uniform vec2 dir = vec2(1.0, 0.0);
uniform vec3 travel = vec3(0.0, 120.0, 2400.0);  // 처음, 끝, 빠르기
uniform float limit = 178.0;  // 그림이 닿아도 되는 가장 먼 px (나아가는 쪽)
uniform float lead = 0.26;
uniform float trail = 300.0;
uniform float half_len = 900.0;
uniform vec2 rough = vec2(40.0, 26.0);  // 물마루 줄의 느린 굽이 px, 둥근 마루 하나하나의 깊이 px
uniform float swell = 130.0;  // 물몸의 너울 사이 px

const float RISE = 0.12;  // 솟은 키 (화면 위로): 작게 — 크면 곁으로 갈 때 마루가 접혀 바위로 보인다

varying flat vec4 k;  // 부분, 지난 초, 빠진 몫, 키
varying vec4 q;       // 물마루를 따라 px, 깊이 px (마루 = 0, 뒤 = 음수), 그물 y, 물마루를 따라 -1..1

float front(float age) {
	float room = max(travel.y - travel.x, 1.0);
	return travel.x + (age < 0.0 ? age * travel.z : room * (1.0 - exp(-age * travel.z / room)));
}

vec2 ground(float s, float r) {
	return dir * r + vec2(-dir.y, dir.x) * s * half_len;
}

float lobe(float u) {  // 0..1: 둥근 마루가 이어진 줄 (안쪽 골도 둥글다)
	float a = abs(sin(u * 0.0135 + 0.7 * sin(u * 0.0047 + 1.0)));
	return a * (2.0 - a);
}

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float s = VERTEX.x - part * 4.0;
	float p = VERTEX.y;
	float age = -(due.y + INSTANCE_CUSTOM.x);
	float gone = clamp((age - stay.y) / fade, 0.0, 1.0);
	float h = INSTANCE_CUSTOM.y;
	vec2 pos = vec2(0.0);
	bool show = false;
	if (part < 0.5) {
		show = !air && COLOR.a > 0.5 && age > -lead && gone < 1.0;
		float u = s * half_len;
		float bow = 0.5 + 0.5 * sin(u * 0.0052 + 2.1);
		float r = front(age) - (1.0 - bow) * rough.x - 55.0 * gone * gone;
		r = min(r, limit - h * (0.5 + RISE * max(-dir.y, 0.0)));
		float near = smoothstep(0.30, 0.62, p);  // 둥근 마루의 굴곡은 마루에만: 물몸까지 따라 접히면 커튼 주름으로 읽힌다
		float x = p < 0.55 ? mix(-trail, -0.55 * h, p / 0.55) : (p < 0.9 ? mix(-0.55, 0.35, (p - 0.55) / 0.35) : mix(0.35, 0.5, (p - 0.9) / 0.1)) * h;
		r -= (1.0 - lobe(u)) * rough.y * near;
		float y = p > 0.55 && p < 0.9 ? sin((p - 0.55) / 0.35 * 3.14159) : 0.0;
		pos = ground(s, r + x) - vec2(0.0, y * h * RISE * (1.0 - gone));
		q = vec4(u, x, p, s);
	} else {
		float t = age - 0.02;
		float life = 0.34 + 0.2 * COLOR.b;
		show = air && COLOR.a < 0.5 && t > 0.0 && t < life;
		gone = t / life;
		float at = COLOR.g * 2.0 - 1.0;
		vec2 away = -dir * 0.25;  // 곧은 것은 살 곳 쪽으로 안 튄다
		vec2 vel = away * 260.0 * COLOR.b + vec2(INSTANCE_CUSTOM.z * 160.0, -250.0 - 220.0 * INSTANCE_CUSTOM.w);
		vec2 g = normalize(vel + vec2(0.0, 1500.0 * t));
		float size = h * 0.16;
		pos = ground(at, min(front(0.02 + INSTANCE_CUSTOM.x * 0.5), travel.y)) + vel * t + vec2(0.0, 750.0 * t * t);
		pos -= dir * max(dot(pos, dir) + size * 1.4 - limit, 0.0);
		pos += g * size * (2.6 * p - 1.3) + vec2(-g.y, g.x) * s * size * 0.42 * (1.0 - 0.6 * gone);
		q = vec4(s, INSTANCE_CUSTOM.w, p, s);
	}
	k = vec4(part, age, gone, h);
	VERTEX = show ? pos : vec2(0.0);
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.36) / 0.28, 0.0, 1.0);
}

void fragment() {
	vec3 o;
	float a = 1.0;
	float gone = k.z;
	if (k.x < 0.5) {
		float u = q.x - 150.0 * gone * gone * dir.x;  // 빠질 때 결이 화면 아래로 흘러내린다
		float p = q.z;
		float v = q.y + 26.0 * sin(u * 0.0072 + 0.6 + q.y * 0.006) + 9.0 * sin(u * 0.0125 + 2.0 - q.y * 0.011) + k.y * 46.0;  // 너울: 붓결이 같이 굽이친다
		float brush = hair(vec2(u * 0.00042, v * 0.0056));             // 물마루와 나란한 긴 붓결
		float fine = hair(vec2(u * 0.0008 + 0.3, v * 0.021 + 0.5));
		float grain = brush * 0.6 + fine * 0.4;
		float white = mix(0.25, 1.0, smoothstep(-0.10, -0.01, k.y));  // 밀려오는 동안은 청록이 먼저, 닿을 때 희게 부서진다
		float wash = clamp((k.y + lead) / max(lead * 0.45, 0.001), 0.0, 1.0);  // 처음 나올 때 물빛 그대로 옅게 들어온다
		if (p < 0.55) {  // 물몸: 꽉 찬 짙은 물, 뒤끝만 붓이 마른다
			float b = 1.0 - p / 0.55;
			float wave = v / swell;
			float ridge = 0.5 + 0.5 * cos(wave * 6.28318);
			o = mix(deep.rgb, body.rgb, clamp(0.20 + 0.40 * ridge * (0.55 + 0.6 * hair(vec2(u * 0.0009 + 0.6, v * 0.0021))) + 0.6 * (grain - 0.35), 0.0, 1.0));
			o = mix(o, core.rgb, 0.45 * smoothstep(0.72, 1.0, ridge) * smoothstep(0.35, 0.9, fine));
			float some = hair(vec2(u * 0.0011 + 0.2, floor(wave + 0.5) * 0.37));  // 너울 등에만 드문 흰 결 한 줄
			float thin = 0.05 * smoothstep(0.5, 1.0, some);
			o = mix(o, hot.rgb, 0.75 * white * smoothstep(0.0, 0.03, thin - abs(fract(wave + 0.5) - 0.5)) * smoothstep(0.12, 0.45, fine + 0.15) * (1.0 - smoothstep(0.55, 0.9, b)));
			float th = mix(-0.35, 0.95, smoothstep(0.55, 1.0, b));
			a = 0.96 * smoothstep(th - 0.12, th + 0.12, grain);
		} else if (p < 0.9) {  // 마루: 물이 빨려 올라가 앞으로 둥글게 말린다
			float t = (p - 0.55) / 0.35;
			float curl = u + 34.0 * sin(u * 0.0135) * t * t;  // 둥근 마루마다 결이 부채처럼 벌어진다
			float strand = hair(vec2(curl * 0.0068, t * 0.13 - k.y * 0.25));
			float thread = hair(vec2(curl * 0.021 + 0.4, t * 0.20 - k.y * 0.4));
			o = mix(deep.rgb, body.rgb, smoothstep(0.0, 0.35, t + 0.3 * (grain - 0.5)));
			o = mix(o, core.rgb, smoothstep(0.30, 0.75, t + 0.25 * (strand - 0.5)) * mix(0.45, 0.85, white));
			o = mix(o, hot.rgb, white * smoothstep(0.70, 0.98, t * 0.72 + strand * 0.30 + thread * 0.16));
			float tip = 0.90 + 0.07 * lobe(u) + 0.05 * (strand - 0.5);
			o = mix(o, body.rgb, 0.55 * smoothstep(tip - 0.07, tip, t));  // 넘어가는 끝은 다시 그늘지며 둥글다
			o = mix(o, deep.rgb, smoothstep(tip, tip + 0.03, t));
			a = 0.97;
		} else {  // 발치: 말린 마루가 떨어뜨리는 짙은 그늘
			float t = (p - 0.9) / 0.1;
			o = mix(deep.rgb, ink.rgb, 0.35);
			a = 0.9 * (1.0 - smoothstep(0.1, 0.95, t + 0.35 * (fine - 0.5)));
		}
		o = mix(o, mix(deep.rgb, body.rgb, grain), smoothstep(0.0, 0.45, gone));  // 빠질 때: 흰 것이 먼저 가라앉고
		float left = brush * 0.75 + fine * 0.25;  // 긴 붓결만 남아 마른다 (점으로 흩어지지 않게)
		a *= smoothstep(gone * 1.25 - 0.25, gone * 1.25, left) * (1.0 - smoothstep(0.75, 1.0, gone)) * wash;
	} else {
		float lim = sin(clamp(q.z, 0.0, 1.0) * 3.14159) * (0.45 + 0.55 * q.z);
		a = (1.0 - smoothstep(lim - 0.25, lim, abs(q.x))) * (1.0 - smoothstep(0.6, 1.0, gone));
		o = mix(core.rgb, hot.rgb, 1.0 - smoothstep(-0.3, 0.4, q.x));
	}
	COLOR = vec4(o, a);
}
