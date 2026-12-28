shader_type canvas_item;
// 불칼이 벤 자리 (FireScar, 33 시마즈 십자 베기). 그림 없음, 잡음 하나.
// ground: 그을린 금 — COLOR = (칼끝이 닿는 때, 길의 몫, 너비 몫, 1), UV = (길이 px, 가로 -1..1).
// 아니면 MultiMesh: 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 불 혀 · 1~2 불티), y = 0 땅 → 1 끝. INSTANCE_CUSTOM = (붙는 때, 키 px, 씨, 칼금에서 떨어진 px) · COLOR = (칼이 간 쪽 각/한 바퀴, 씨, 씨, 옆으로 기움 0.5 = 곧게).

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
uniform float wide = 50.0;  // 칼금의 반 너비 px

varying flat vec4 k;  // 부분, 씨, 붙은 뒤 초, 꺼진 몫
varying vec2 q;
varying float far;  // 칼금에서 떨어진 몫: 색은 혀마다가 아니라 불 전체가 함께 (혀마다 칠하면 겹친 나뭇잎이 된다)
varying vec2 world;

void vertex() {
	if (ground) {
		k = vec4(0.0);
		q = UV;
		far = 0.0;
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
			float life = 0.2 + 0.2 * COLOR.b;
			gone = age > 0.0 && age < life ? age / life : 1.0;
			float up = smoothstep(-0.03, 0.07, age) * (1.0 - 0.8 * gone) * (1.0 + 0.14 * sin(age * 23.0 + s * 20.0));
			float fat = pow(1.0 - u, 1.15) * (0.75 + 0.5 * COLOR.g) * (1.0 - 0.75 * gone * gone);  // 밑동이 가장 굵고 끝은 한 올
			vec2 lay = go * px * 0.4 * exp(-max(age, 0.0) * 10.0) * vec2(1.0, 0.25);
			float out_k = COLOR.a * 2.0 - 1.0;
			pos = vec2(v * px * 0.24 * fat, (0.06 - pow(u, 1.2)) * px * up);
			pos += lay * u * up;
			pos.x += go.x * px * 0.5 * u * up;  // 옆으로 찌르면 칼이 간 쪽으로 쓸린다 (곧게 서면 들불로 읽힌다)
			pos.x += px * 0.34 * up * out_k * (1.0 - (1.0 - u) * (1.0 - u));  // 바깥으로 났다가 위로 휘어 선다
			pos.x += px * 0.13 * u * sin(u * 4.6 - age * 13.0 + s * 40.0);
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
		vec2 nor = vec2(-sin(COLOR.r * TAU), cos(COLOR.r * TAU));
		far = abs(dot(pos, nor) + INSTANCE_CUSTOM.w) / mix(wide, max(px * 0.85, 1.0), abs(nor.y));
		VERTEX = gone < 1.0 ? pos : vec2(0.0);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float soft(vec2 p) {
	return smoothstep(0.26, 0.74, texture(noise_tex, p).r);
}

// 불의 색: 칼금에서 떨어진 몫과 칼이 지난 초로만 정한다 — 바닥 불과 혀가 같은 셈이라 한 덩이로 보인다. 겹쳐 바른 물감, 결은 위로 흐른다
vec4 fire(float away, float up, vec2 at) {
	float hair = soft(vec2(at.x * 0.0115 + seed, at.y * 0.003 + t * 0.75));
	float fine = soft(vec2(at.x * 0.034 + seed * 3.0, at.y * 0.0055 + t * 1.1));
	float torn = smoothstep(0.25, 0.85, away + 0.3 * up);  // 속은 넓은 한 면, 결은 가장자리에서만 갈라진다 (속까지 결이면 사진 같은 불)
	float heat = 1.4 - 0.95 * away * away - 0.3 * up + (0.62 * (hair - 0.5) + 0.12 * (fine - 0.5)) * (0.18 + 0.82 * torn) - 1.05 * smoothstep(0.12, 0.48, t);
	vec3 c = mix(deep.rgb, body.rgb, smoothstep(0.02, 0.14, heat));
	c = mix(c, core.rgb, smoothstep(0.44, 0.54, heat));
	c = mix(c, hot.rgb, smoothstep(0.76, 0.84, heat));
	c = mix(c, vec3(1.0, 0.985, 0.94), 0.8 * smoothstep(1.0, 1.08, heat));
	return vec4(c, 0.8 * hair + 0.2 * fine);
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
		float line = v + (rough - 0.5) * 0.34 * body_k;  // 칼금은 조금 떨며 간다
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
		// 불의 바닥: 혀들이 한 덩이 불에서 솟게. 금세 삭는다. 가장자리는 칼이 간 쪽 결로 뜯긴다 (위로 흐르는 결로 뜯으면 옆으로 찌를 때 네모 톱니가 된다)
		vec4 f = fire(abs(line), 0.0, world);
		float bed = (1.0 - smoothstep(0.8, 0.95, abs(line) / max(body_k, 0.01) + 0.3 * (soft(vec2(x * 0.0055 + seed * 2.0, v * 0.55 + x * 0.004)) - 0.5) + 0.12 * (grain - 0.5))) * smoothstep(0.02, 0.05, age) * (1.0 - smoothstep(0.0, 0.12, age - 0.2 - 0.18 * f.a));
		o = mix(o, f.rgb, bed);
		a = max(a, bed * 0.92);
		// 칼이 지나가는 순간: 하얗게 단 날 한 줄
		float flash = 1.0 - smoothstep(0.12, 0.27, age);
		float dry = soft(vec2(x * 0.0035 + seed * 5.0, v * 1.7 + seed));  // 칼이 간 쪽으로 갈라진 붓결
		float blade = 1.0 - smoothstep(0.8, 0.96, abs(line) / max((0.86 + 0.18 * dry) * body_k * flash * smoothstep(-0.004, 0.03, age), 0.001));  // 앞끝은 뾰족하게 파고든다
		o = mix(o, mix(core.rgb, mix(hot.rgb, vec3(1.0), 0.45), smoothstep(0.1, 0.45, 1.0 - abs(line) / max(body_k * flash, 0.001))), blade);
		a = max(a, blade);
		a *= step(0.0, age) * (1.0 - smoothstep(cool - 0.3, cool + 0.02, 1.0 - 0.6 * grain) * step(0.001, cool)) * (1.0 - cool);
	} else if (k.x < 0.5) {
		float v = q.x;
		float u = q.y;
		vec4 f = fire(far, u, world);
		float lim = 1.0 - 0.5 * f.a * u;
		a = 1.0 - smoothstep(lim - 0.12, lim, abs(v));
		o = mix(f.rgb, ink.rgb, smoothstep(lim - 0.3, lim - 0.08, abs(v)) * 0.3 * smoothstep(0.5, 0.85, far));  // 가는 먹 테는 불의 바깥 끝에만
		a *= smoothstep(-0.02, 0.1, f.a + 0.35 - k.w - 0.2 * u);  // 꺼질 때만 결을 따라 조금 갉힌다 (토막 나지 않게)
		a *= smoothstep(0.0, 0.3, u) * 0.97;
	} else {
		a = (1.0 - smoothstep(0.5, 1.0, length(vec2(q.x, q.y * 2.0 - 1.0)))) * (1.0 - smoothstep(0.6, 1.0, k.w));
		o = mix(hot.rgb, body.rgb, k.w);
	}
	COLOR = vec4(o, a);
}
