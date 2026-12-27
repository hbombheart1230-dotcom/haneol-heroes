shader_type canvas_item;
// 밀려가는 물마루 (WaveFront, 33): 그물 한 장을 등 → 마루 → 말린 입술 → 앞면으로 접는다. 자리·키·부서짐은 남은 시간(due)으로 셈한다. 그림 파일 없음.
// 꼭짓점 x = -1..1 (물마루를 따라) + 4 × 부분 (0 물결 · 1 물방울), y = 0 뒤 → 1 앞.
// INSTANCE_CUSTOM = (늦음, 키 px, 물방울이 기운 쪽, 씨) · COLOR = (1, 물방울 자리 0..1, 세기, 물결이면 1).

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
uniform float half_fan = 0.0;
uniform float half_len = 900.0;
uniform vec2 rough = vec2(80.0, 0.2);  // 앞뒤로 들쭉날쭉 px, 키가 혀로 갈라지는 몫

varying flat vec4 k;  // 부분, 지난 초, 삭은 몫, 주저앉은 몫
varying vec4 q;       // 물마루를 따라 px, 깊이 px, 그물 y, 물마루를 따라 -1..1

vec2 turn(vec2 a, float r) {
	return vec2(a.x * cos(r) - a.y * sin(r), a.x * sin(r) + a.y * cos(r));
}

float front(float age) {
	float room = max(travel.y - travel.x, 1.0);
	return travel.x + (age < 0.0 ? age * travel.z : room * (1.0 - exp(-age * travel.z / room)));
}

float wob(float s) {  // 0..1: 물마루가 들쭉날쭉한 몫
	return 0.5 + 0.30 * sin(s * 7.3 + 1.7) + 0.20 * sin(s * 15.1 + 4.1);
}

vec2 ground(float s, float r) {
	return half_fan > 0.0 ? turn(dir, s * half_fan) * r : dir * r + vec2(-dir.y, dir.x) * s * half_len;
}

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float s = VERTEX.x - part * 4.0;
	float p = VERTEX.y;
	float age = -(due.y + INSTANCE_CUSTOM.x);
	float gone = clamp((age - stay.y) / fade, 0.0, 1.0);
	vec2 pos = vec2(0.0);
	bool show = false;
	if (part < 0.5) {
		show = !air && COLOR.a > 0.5 && age > -lead && gone < 1.0;
		float ends = half_fan > 0.0 ? 1.0 - smoothstep(0.78, 1.0, abs(s)) : 1.0;
		float beat = s * (half_fan > 0.0 ? 1.0 : 2.2);
		float tongue = 0.5 + 0.5 * sin(beat * 13.0 + 0.9 + 1.2 * sin(beat * 4.1));  // 물이 혀처럼 솟는 데와 꺼진 데
		float w = wob(s);
		float up = (lead > 0.0 ? smoothstep(-lead, -lead * 0.45, age) : 1.0) * (1.0 - smoothstep(stay.y * 0.45, stay.y + fade * 0.5, age));
		float h = INSTANCE_CUSTOM.y * (0.55 + 0.45 * w) * (1.0 - rough.y + rough.y * 1.25 * tongue) * (0.25 + 0.75 * ends) * up;
		float r = front(age) - (1.0 - w) * rough.x - (1.0 - tongue) * rough.x * 0.35 - 80.0 * gone * gone - (1.0 - ends) * 40.0;
		vec2 o = half_fan > 0.0 ? turn(dir, s * half_fan) : dir;
		float lift = max(-o.y, 0.0);  // 화면 위쪽으로 갈 때는 솟은 키도 앞으로 나간 몫
		r = min(r, limit - h * max(lift, 0.35 * (half_fan > 0.0 ? abs(o.x) : 1.0) + 0.66 * lift));
		float x;
		float y;
		if (p < 0.55) {
			float a = p / 0.55;
			float back = half_fan > 0.0 ? min(trail, r * 0.8) : trail;
			x = mix(-back, -0.55 * h, a);
			y = 0.16 * a * a;
		} else if (p < 0.78) {
			float a = (p - 0.55) / 0.23;
			x = mix(-0.55 * h, 0.0, a);
			y = mix(0.16, 1.0, a * a * (3.0 - 2.0 * a));
		} else if (p < 0.9) {
			float a = (p - 0.78) / 0.12;
			x = 0.35 * h * sin(a * 1.5708);
			y = 1.0 - 0.34 * a * a;
		} else {
			float a = (p - 0.9) / 0.1;
			x = mix(0.35, 0.08, a) * h;
			y = 0.66 * (1.0 - a);
		}
		pos = ground(s, r + x) - vec2(0.0, y * h);
		float skin = p < 0.55 ? x : -0.55 * h + (p - 0.55) * 4.6 * INSTANCE_CUSTOM.y;  // 접힌 겉을 따라 잰 길이: 말린 데서도 결이 안 늘어난다
		q = vec4(half_fan > 0.0 ? s * half_fan * 300.0 : s * half_len, skin, p, s);
	} else {
		float t = age - 0.02;
		float life = 0.34 + 0.2 * COLOR.b;
		show = air && COLOR.a < 0.5 && t > 0.0 && t < life;
		gone = t / life;
		float at = (COLOR.g * 2.0 - 1.0) * (half_fan > 0.0 ? 0.8 : 1.0);
		float born = INSTANCE_CUSTOM.x;
		vec2 away = half_fan > 0.0 ? turn(dir, at * half_fan) : -dir * 0.25;  // 곧은 것은 살 곳 쪽으로 안 튄다
		vec2 vel = away * 260.0 * COLOR.b + vec2(INSTANCE_CUSTOM.z * 160.0, -330.0 - 260.0 * INSTANCE_CUSTOM.w);
		vec2 now = vel + vec2(0.0, 1500.0 * t);
		vec2 g = normalize(now);
		vec2 n = vec2(-g.y, g.x);
		float size = INSTANCE_CUSTOM.y * 0.16;
		pos = ground(at, min(front(0.02 + born * 0.5), travel.y) * (half_fan > 0.0 ? 0.65 + 0.35 * INSTANCE_CUSTOM.w : 1.0)) - vec2(0.0, INSTANCE_CUSTOM.y * 0.8) + vel * t + vec2(0.0, 750.0 * t * t);
		vec2 o = half_fan > 0.0 ? turn(dir, at * half_fan) : dir;
		pos -= o * max(dot(pos, o) + size * 1.4 - limit, 0.0);
		pos += g * size * (2.6 * p - 1.3) + n * s * size * 0.42 * (1.0 - 0.6 * gone);
		q = vec4(s, INSTANCE_CUSTOM.w, p, s);
	}
	k = vec4(part, age, gone, smoothstep(stay.y * 0.45, stay.y + fade * 0.5, age));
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
		float p = q.z;
		float run = q.y * 0.0011 - k.y * 0.10;
		float streak = hair(vec2(q.x * 0.0062, run));               // 나아가는 쪽으로 긴 물결
		float fine = hair(vec2(q.x * 0.017 + 0.3, run * 2.6 + 0.5));
		float lace = streak * 0.6 + fine * 0.4;
		float flow = q.y - k.y * 160.0;
		float foam = hair(vec2(q.x * 0.0068 + 0.7, flow * 0.0050)) * 0.65 + hair(vec2(q.x * 0.018, flow * 0.014 + 0.2)) * 0.35;  // 뭉글하게 부서지는 거품
		if (p < 0.55) {  // 끌리는 물거품: 뒤로 갈수록 갈라지고 성기다
			float u = p / 0.55;
			float th = mix(0.80, -0.20, smoothstep(0.0, 0.72, u));  // 마루 바로 뒤는 꽉 찬 물, 뒤로 가며 갈라진다
			a = smoothstep(th, th + 0.22, lace) * mix(0.5, 0.97, u);
			o = mix(deep.rgb, body.rgb, smoothstep(0.15, 0.6, streak));
			o = mix(o, core.rgb, smoothstep(0.5, 0.9, streak * 0.6 + fine * 0.5) * 0.8);
			o = mix(o, hot.rgb, smoothstep(0.70, 0.95, fine * 0.8 + 0.2 * streak) * 0.9);
		} else if (p < 0.78) {  // 등: 결이 마루로 빨려 올라간다
			float u = (p - 0.55) / 0.23;
			o = mix(body.rgb, core.rgb, smoothstep(0.25, 0.85, streak * 0.7 + u * 0.45));
			o = mix(o, deep.rgb, (1.0 - smoothstep(0.2, 0.55, fine)) * 0.5 * (1.0 - u));
			o = mix(o, hot.rgb, smoothstep(0.60, 0.78, foam * 0.75 + u * 0.42));  // 거품은 마루에서 뜯겨 뒤로 흘러내린다
			o = mix(o, deep.rgb, (1.0 - smoothstep(0.12, 0.34, foam)) * 0.55 * u);
		} else if (p < 0.9) {  // 말린 입술: 거품 사이로 물빛이 비치고 끝이 뜯긴다
			float u = (p - 0.78) / 0.12;
			o = mix(body.rgb, core.rgb, smoothstep(0.2, 0.55, streak));
			o = mix(o, hot.rgb, smoothstep(0.30, 0.52, foam + 0.12 * (1.0 - u)));
			a = smoothstep(u * 0.60 - 0.10, u * 0.60 + 0.04, foam * 0.7 + lace * 0.4 + 0.10);
		} else {  // 앞면: 짙은 그늘에 떨어지는 물줄, 발치는 거품
			float u = (p - 0.9) / 0.1;
			o = mix(deep.rgb, body.rgb, smoothstep(0.3, 0.8, streak));
			o = mix(o, core.rgb, smoothstep(0.62, 0.85, fine) * 0.8);
			o = mix(o, ink.rgb, (1.0 - smoothstep(0.0, 0.3, u)) * 0.45);
			o = mix(o, hot.rgb, smoothstep(0.62, 0.88, u * 0.7 + foam * 0.5));
			a = 1.0 - smoothstep(0.75, 1.0, u + (foam - 0.4) * 0.9);
		}
		if (half_fan > 0.0) {
			a *= 1.0 - smoothstep(0.72, 0.98, abs(q.w) + (0.5 - lace) * 0.25);
		}
		if (p > 0.55) {  // 주저앉으며 거품으로 흩어진다 (끈처럼 남지 않게)
			a *= smoothstep(k.w * 1.25 - 0.2, k.w * 1.25, foam * 0.6 + lace * 0.5);
		}
		a *= smoothstep(gone * 1.2 - 0.2, gone * 1.2, lace);
	} else {
		float lim = sin(clamp(q.z, 0.0, 1.0) * 3.14159) * (0.45 + 0.55 * q.z);
		a = (1.0 - smoothstep(lim - 0.25, lim, abs(q.x))) * (1.0 - smoothstep(0.6, 1.0, gone));
		o = mix(core.rgb, hot.rgb, 1.0 - smoothstep(-0.3, 0.4, q.x));
	}
	COLOR = vec4(o, a);
}
