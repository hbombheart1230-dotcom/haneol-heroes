shader_type canvas_item;
// 불칼이 벤 자리 (FireScar, 33 시마즈 십자 베기). 그림 없음, 잡음 하나.
// ground: 그을린 금 — COLOR = (칼끝이 닿는 때, 길의 몫, 너비 몫, 1), UV = (길이 px, 가로 -1..1).
// 아니면 MultiMesh: 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 불 혀 · 1~2 불티), y = 0 땅 → 1 끝. INSTANCE_CUSTOM = (붙는 때, 키 px, 씨, 씨) · COLOR = (칼이 간 쪽 각/한 바퀴, 씨, 씨, 옆으로 기움 0.5 = 곧게).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0, 0.9, 0.55, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.7, 0.25, 1.0);
uniform vec4 body : source_color = vec4(0.96, 0.5, 0.1, 1.0);
uniform vec4 deep : source_color = vec4(0.6, 0.27, 0.08, 1.0);
uniform vec4 ink : source_color = vec4(0.13, 0.07, 0.04, 1.0);
uniform bool ground = false;
uniform float t = 0.0;
uniform vec2 stay = vec2(1.5, 0.6);  // 금이 남는 초, 식는 초
uniform float seed = 0.0;

varying flat vec4 k;  // 부분, 씨, 붙은 뒤 초, 꺼진 몫
varying vec2 q;

void vertex() {
	if (ground) {
		k = vec4(0.0);
		q = UV;
	} else {
		float part = floor((VERTEX.x + 2.0) / 4.0);
		float v = VERTEX.x - part * 4.0;
		float u = VERTEX.y;
		float px = INSTANCE_CUSTOM.y;
		float s = INSTANCE_CUSTOM.z;
		float age = t - INSTANCE_CUSTOM.x;
		vec2 go = vec2(cos(COLOR.r * TAU), sin(COLOR.r * TAU));
		vec2 pos;
		float gone;
		if (part < 0.5) {  // 불 혀: 칼이 간 쪽으로 눕혀 확 일었다가 곧게 서서 날름거린다
			float life = 0.2 + 0.22 * COLOR.b;
			gone = age > 0.0 && age < life ? age / life : 1.0;
			float up = smoothstep(-0.03, 0.07, age) * (1.0 - 0.7 * gone) * (1.0 + 0.14 * sin(age * 23.0 + s * 20.0));
			float fat = pow(1.0 - u, 0.75) * (0.62 + 1.5 * u * (1.0 - u)) * (0.75 + 0.5 * COLOR.g) * mix(0.35, 1.0, sqrt(clamp(u / 0.14, 0.0, 1.0)));  // 밑동은 둥글다
			vec2 lay = go * px * 0.55 * exp(-max(age, 0.0) * 9.0) * vec2(1.0, 0.25);  // 세로로 눕히면 칼금을 가로지르는 마디로 보인다
			pos = vec2(v * px * 0.27 * fat, (0.1 - u) * px * up);
			pos += lay * u;
			pos.x += px * (COLOR.a - 0.5) * 1.3 * pow(u, 1.2);
			pos.x += px * 0.15 * u * sin(u * 4.2 - age * 12.0 + s * 40.0);
		} else {  // 불티: 튀어 오르며 흔들리다 사그라든다
			float r = fract(s * 17.3 + part * 0.37 + COLOR.g * 5.1);
			float r2 = fract(s * 31.7 + part * 0.61 + COLOR.b * 3.3);
			float life = 0.35 + 0.5 * r;
			gone = age > 0.0 && age < life && r2 < 0.55 ? age / life : 1.0;
			float slow = 1.0 - exp(-max(age, 0.0) * 4.5);
			pos = go * px * (0.3 + 0.7 * r) * slow + vec2(9.0 * sin(age * 8.0 + r * 20.0), -px * (0.5 + 1.1 * r2) * slow);
			pos += vec2(v, u * 2.0 - 1.0) * (1.8 + 2.6 * r) * (1.0 - 0.6 * gone);
		}
		k = vec4(part, s, age, gone);
		q = vec2(v, u);
		VERTEX = gone < 1.0 ? pos : vec2(0.0);
	}
}

float soft(vec2 p) {
	return smoothstep(0.26, 0.74, texture(noise_tex, p).r);
}

void fragment() {
	vec3 o;
	float a;
	if (ground) {
		float age = t - COLOR.r;
		float s = COLOR.g;
		float x = q.x;
		float v = q.y;
		float cool = clamp((age - stay.x) / stay.y, 0.0, 1.0);
		float rough = soft(vec2(x * 0.0042 + seed, v * 0.12 + seed));
		float grain = soft(vec2(x * 0.0125 + seed * 3.0, v * 0.42 + 0.3));
		float body_k = COLOR.b;
		float line = v + (rough - 0.5) * 0.34;  // 칼금은 조금 떨며 간다
		// 그을음: 금에서 옆으로 번진 붓 자국
		float soot = (1.0 - smoothstep(0.1, 0.95, abs(line) / max(body_k * (0.5 + 0.55 * grain), 0.01))) * smoothstep(0.02, 0.22, age);
		o = mix(ink.rgb, deep.rgb, 0.25 + 0.35 * grain);
		a = soot * 0.62;
		// 금 속의 잉걸: 숨 쉬듯 밝았다 식는다
		float crack = 1.0 - smoothstep(0.0, (0.09 + 0.13 * rough) * body_k + 0.001, abs(line));
		float breath = 0.72 + 0.28 * sin(x * 0.03 - t * 5.0 + rough * 6.0);
		float heat = crack * breath * (1.0 - 0.55 * smoothstep(0.1, stay.x, age));
		o = mix(o, body.rgb, smoothstep(0.12, 0.4, heat));
		o = mix(o, core.rgb, smoothstep(0.45, 0.8, heat));
		a = max(a, smoothstep(0.05, 0.3, heat) * 0.95);
		// 불의 바닥: 혀들이 한 덩이 불에서 솟게. 금세 삭는다
		float bed = (1.0 - smoothstep(0.35, 0.85, abs(line) / max(body_k, 0.01) + 0.4 * (grain - 0.5))) * smoothstep(0.02, 0.08, age) * (1.0 - smoothstep(0.12, 0.3, age + 0.1 * grain));
		o = mix(o, mix(body.rgb, core.rgb, smoothstep(0.4, 0.6, grain)), bed);
		a = max(a, bed * 0.92);
		// 칼이 지나가는 순간: 하얗게 단 날 한 줄
		float flash = 1.0 - smoothstep(0.09, 0.22, age);
		float blade = 1.0 - smoothstep(0.5, 1.0, abs(line) / max((0.86 + 0.2 * grain) * body_k * flash * smoothstep(-0.004, 0.045, age), 0.001));  // 앞끝은 뾰족하게 파고든다
		o = mix(o, mix(core.rgb, mix(hot.rgb, vec3(1.0), 0.45), smoothstep(0.35, 1.0, blade)), blade);
		a = max(a, blade);
		a *= step(0.0, age) * (1.0 - smoothstep(cool - 0.3, cool + 0.02, 1.0 - 0.6 * grain) * step(0.001, cool)) * (1.0 - cool);
	} else if (k.x < 0.5) {
		float v = q.x;
		float u = q.y;
		// 붓으로 뺀 획: 털결은 혀를 따라 길고, 끝과 가장자리는 털 사이로 갈라진다. 색은 겹쳐 바른 세 물감 (사진 같은 번짐 없이)
		float hair = soft(vec2(v * 0.34 + k.y * 7.0, u * 0.13 + k.y * 3.0 + k.z * 0.5));
		float fine = soft(vec2(v * 0.8 + k.y * 3.0, u * 0.2 + k.y * 5.0 + k.z * 0.8));
		float lim = 1.0 - 0.6 * hair * (0.25 + 0.75 * u);
		a = 1.0 - smoothstep(lim - 0.1, lim, abs(v));
		float heat = 1.0 - 0.78 * u - 0.2 * abs(v) + 0.5 * (hair - 0.5) + 0.22 * (fine - 0.5) - 0.95 * k.w;
		o = mix(deep.rgb, body.rgb, smoothstep(0.02, 0.12, heat));
		o = mix(o, core.rgb, smoothstep(0.42, 0.52, heat));
		o = mix(o, hot.rgb, smoothstep(0.74, 0.84, heat));
		o = mix(o, ink.rgb, smoothstep(lim - 0.2, lim - 0.06, abs(v)) * 0.24 * smoothstep(0.25, 0.5, u) * (1.0 - u));  // 가는 먹 테, 밑동에는 없음 (나뭇잎으로 읽혔다)
		float eat = k.w * 1.0 + 0.5 * u * u - 0.1;
		a *= smoothstep(eat - 0.08, eat + 0.04, hair * 0.6 + fine * 0.35 + 0.1);
		a *= smoothstep(0.02, 0.42, u + 0.15 * (hair - 0.5)) * 0.97;
	} else {
		a = (1.0 - smoothstep(0.5, 1.0, length(vec2(q.x, q.y * 2.0 - 1.0)))) * (1.0 - smoothstep(0.6, 1.0, k.w));
		o = mix(hot.rgb, body.rgb, k.w);
	}
	COLOR = vec4(o, a);
}
