shader_type canvas_item;
render_mode blend_premul_alpha;
// 띠를 가로질러 한 번 밀고 가는 물 (TideBandFx, 다치바나 물마루 30): 앞머리는 흰 거품 물마루, 그 뒤로 물 면이 끌리다가 거품 줄을 남기고 빠진다.
// 네모 하나. UV.x = 띠 길이, UV.y = 폭 (0 = 들어오는 쪽, 1 = 나가는 쪽 판정 끝, 그 너머는 물결의 여유). size_px = 네모 크기 (잡음이 늘어나지 않게).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform float run = 0.34;   // 앞머리가 띠를 다 건너는 초
uniform float life = 0.8;
uniform vec2 size_px = vec2(1500.0, 160.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.6, 0.8, 0.82, 1.0);
uniform vec4 body : source_color = vec4(0.1, 0.35, 0.4, 1.0);
uniform vec4 deep : source_color = vec4(0.03, 0.16, 0.2, 1.0);
uniform vec4 ink : source_color = vec4(0.02, 0.07, 0.09, 1.0);

float nz(vec2 q) {
	return texture(noise_tex, q).r;
}

void fragment() {
	vec2 p = UV * size_px / 260.0;
	float x = p.x;
	float bend = (nz(vec2(x * 0.5 + 0.7, p.y * 0.6)) - 0.5) * 0.9 + (nz(vec2(x * 1.7, p.y * 1.1 + 0.3)) - 0.5) * 0.3;  // 잡음 그림의 이음매가 곧은 가로줄로 보이지 않게 비틀어 읽는다
	vec2 q = vec2(x + bend * 0.8, p.y + bend * 0.55);
	float wob = (nz(vec2(x * 0.22, 0.13)) - 0.5) * 0.7 + (nz(vec2(x * 0.9, 0.61 + age * 0.3)) - 0.5) * 0.45 + (nz(vec2(x * 2.6, 0.2 + age * 0.5)) - 0.5) * 0.14;
	float go = 1.0 - pow(1.0 - clamp(age / run, 0.0, 1.0), 1.7);
	float front = mix(0.12, 0.96, go) + wob * 0.55;          // 앞머리
	float ripple = (nz(vec2(x * 0.35, 0.37)) - 0.5) * 0.5 + (nz(vec2(x * 1.2, 0.81 + age * 0.2)) - 0.5) * 0.34;
	float back = max(mix(0.1, 0.86, smoothstep(run * 0.55, life, age)) + ripple, 0.0);  // 빠지는 꼬리: 처음부터 띠 안에서 물결 (네모의 곧은 변이 안 보이게)
	float d = front - UV.y;                                // 앞머리 뒤로 얼마
	float h = 0.2 * (1.0 - 0.55 * smoothstep(run, life, age));  // 물마루 두께
	float in_water = smoothstep(0.0, 0.02, d) * smoothstep(0.0, 0.14, UV.y - back + (nz(q * vec2(0.9, 1.1) + q.yx * vec2(0.4, 0.35)) - 0.5) * 0.35);
	// 물 면: 띠를 따라 길게 끌린 결
	float drag = nz(vec2(q.x * 1.15 + q.y * 0.5, q.y * 0.8 - q.x * 0.22 - age * 0.9));
	float fine = nz(vec2(q.x * 2.6 - q.y * 0.7, q.y * 1.7 + q.x * 0.3 - age * 1.4));
	vec3 c = mix(deep.rgb, body.rgb, smoothstep(0.24, 0.5, drag));
	c = mix(c, core.rgb, smoothstep(0.43, 0.55, drag * 0.5 + fine * 0.5) * 0.75);
	// 물마루: 솟은 앞면은 짙고, 꼭대기는 희다
	float crest = clamp(d / h, 0.0, 1.0);
	float foam = nz(q * 1.5 + q.yx * vec2(0.5, 0.45) + vec2(0.0, -age * 1.1));
	c = mix(mix(body.rgb, deep.rgb, 0.4), c, smoothstep(0.7, 1.0, crest));
	c = mix(c, hot.rgb, smoothstep(0.42, 0.54, foam + 0.26 * (1.0 - abs(crest - 0.3) * 2.3)) * (1.0 - smoothstep(0.9, 1.0, crest)));
	c = mix(ink.rgb, c, smoothstep(0.0, 0.035, d));        // 앞 가장자리 먹 한 올
	// 남는 거품 줄
	float lace = smoothstep(0.52, 0.6, nz(q * vec2(1.3, 1.6) + q.yx * vec2(0.6, 0.5) + 0.3)) * smoothstep(run * 0.6, run * 1.4, age);
	c = mix(c, hot.rgb, lace * 0.75);
	float a = in_water * mix(0.95, 0.8, smoothstep(0.0, 1.0, crest)) * (1.0 - smoothstep(0.78, 1.0, age / life));
	a *= smoothstep(0.0, 0.03, UV.x) * (1.0 - smoothstep(0.97, 1.0, UV.x));
	COLOR = vec4(c * a, a);
}
