shader_type canvas_item;
render_mode unshaded;
// 큰 쇠 방패 (29 오시와케 방패 우리): 그림 없이 네모마다 방패 하나. UV = 방패 안 자리 (y 0 위 → 1 아래),
// COLOR.r = 방패마다 다른 값, g = 상한 몫 0~1, b = 맞은 번쩍 0~1, a = 짙기. 세로 쇠판 셋 + 가로 띠 둘, 가장자리만 가는 먹.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 steel : source_color = vec4(0.33, 0.35, 0.37, 1.0);
uniform vec4 pale : source_color = vec4(0.84, 0.86, 0.86, 1.0);
uniform vec4 deep : source_color = vec4(0.14, 0.15, 0.17, 1.0);
uniform vec4 ink : source_color = vec4(0.06, 0.07, 0.09, 1.0);

varying vec4 v;

void vertex() {
	v = COLOR;
}

void fragment() {
	if (UV.x < -1.0) { // 땅 그림자 (g = 0) · 흙먼지 (g = 1): UV.x = -2 - 가로
		vec2 q = vec2(-UV.x - 2.0, UV.y);
		float r = length(q - 0.5) * 2.0;
		float n = texture(noise_tex, q * 0.35 + v.r).r - 0.5;
		COLOR = vec4(mix(vec3(0.03, 0.03, 0.05), vec3(0.90, 0.82, 0.66), v.g), v.a * smoothstep(1.0, 0.25, r + n * mix(0.3, 1.3, v.g)));
	} else {
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y);
	float big = texture(noise_tex, vec2(UV.x * 0.35 + v.r * 3.1, UV.y * 0.6 + v.r)).r - 0.5;
	float hair = texture(noise_tex, vec2(UV.x * 1.7 + v.r * 5.0, UV.y * 0.16 + v.r)).r - 0.5; // 세로 붓결
	// 겉모습: 위가 둥근 긴 방패, 아래로 조금 좁음
	float side = abs(p.x) - (0.93 - 0.10 * p.y);
	float top = (0.13 * p.x * p.x + 0.03) - p.y;
	float foot = p.y - (0.97 - 0.03 * p.x * p.x);
	float d = max(max(side * 0.45, top), foot) + big * 0.022;
	float shape = 1.0 - smoothstep(-0.006, 0.006, d);
	float rim = smoothstep(-0.075, -0.055, d);
	float edge = smoothstep(-0.022, -0.012, d);
	// 쇠판 셋: 판마다 왼쪽이 밝고 오른쪽이 어둡다
	float lane = fract((p.x * 0.5 + 0.5) * 3.0);
	float round_k = 0.5 + 0.5 * cos((lane - 0.32) * 3.4);
	float seam = smoothstep(0.075, 0.03, min(lane, 1.0 - lane));
	vec3 c = mix(deep.rgb, steel.rgb, clamp(0.25 + round_k * 0.85 + hair * 0.9, 0.0, 1.0));
	c = mix(c, pale.rgb, smoothstep(0.72, 1.0, round_k + hair * 0.8) * (0.34 - 0.24 * p.y)); // 몸은 어둡게, 은빛은 가장자리에만
	c = mix(c, deep.rgb * 0.7, seam * 0.8);
	// 가로 띠 둘
	float band = min(abs(p.y - 0.30 - 0.04 * p.x * p.x), abs(p.y - 0.74 + 0.03 * p.x * p.x));
	float strap = 1.0 - smoothstep(0.040, 0.050, band + big * 0.01);
	c = mix(c, mix(steel.rgb, pale.rgb, 0.16 + hair * 0.8), strap);
	c = mix(c, ink.rgb, (smoothstep(0.050, 0.043, band) - smoothstep(0.043, 0.034, band)) * 0.6);
	// 테: 밝은 쇠, 맨 끝은 가는 먹
	c = mix(c, mix(steel.rgb, pale.rgb, clamp(0.72 + hair * 1.1, 0.0, 1.0)), rim);
	c = mix(c, ink.rgb, edge * 0.9);
	c *= 1.0 - 0.28 * smoothstep(0.55, 1.0, p.y);
	// 금: 상할수록 벌어진다
	float vein = abs(texture(noise_tex, vec2(UV.x * 0.28 + v.r * 7.0, UV.y * 0.33 - v.r * 2.0)).r - 0.5);
	float crack = (1.0 - smoothstep(0.0, 0.035 * v.g + 0.0001, vein)) * step(0.01, v.g);
	c = mix(c, ink.rgb, crack * 0.85);
	c = mix(c, vec3(1.0), v.b * 0.75);
	COLOR = vec4(c, shape * v.a);
	}
}
