shader_type canvas_item;
// 광폭 기운 '피어오름' (FrenzyAuraFx): 발밑에서 몸보다 크게, 몸 뒤로 거세게 솟는 원소 기운. 그림 없이 이어지는 잡음 하나로 붓결을 만든다.
// 원소색이 몸, 밝은 결이 속, 먹은 가장자리 가는 테만 (12-23 사용자 "다 너무 시커멓지 않니").
// 거인(jag)은 자리마다 솟는 높이가 다른 뾰족한 봉우리 — 몸이 커서 고른 결이면 털이나 흘러내리는 칠처럼 보인다 (메인 12-23).
// UV (0,0) 왼쪽 위 ~ (1,1) 오른쪽 아래, 가운데 아래가 발. 잡음 읽기 4번 (thin = 가벼운 길: 3번).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color;
uniform vec4 deep_color : source_color;
uniform vec4 main_color : source_color;
uniform vec4 light_color : source_color;
uniform float strength = 1.0;
uniform float sparks = 0.0;
uniform float flow = 1.0;
uniform float lean = 0.0;
uniform float streak = 1.6;
uniform float seconds = 0.0;
// 차오름 (0~1), 무적 껍질 (0~1: 두껍고 꽉 차게), 걷힘 (1 → 0: 무적이 풀리는 순간 위로 확 날아감).
uniform float level = 1.0;
uniform float shell = 0.0;
uniform float burst = 0.0;
// 결 크기를 몸 크기와 무관하게: 거인이면 칸이 커진 만큼 결을 촘촘히.
uniform float cells = 1.0;
uniform float jag = 0.0;
// 혀 (1 = 불꽃처럼 핥는 혀, 0에 가까우면 먹 테 없이 위로 스러지는 가는 기운 줄기 — 시마즈).
uniform float tongue = 1.0;
// 껍질이 풀린 뒤 남는 키 (껍질일 때를 1로).
uniform float rest = 0.8;
uniform bool thin = false;
// 몸 앞에 겹치는 껍질 한 장 (무적 동안만): 허리 아래로 성긴 결만 — 얼굴·가슴은 남긴다.
uniform bool front = false;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float h = (1.0 - UV.y) / mix(rest, 1.0, max(shell, burst * burst));
	float wisp = 1.0 - tongue;
	float fill = shell * (1.0 - 0.7 * jag);  // 거인은 껍질도 봉우리 사이가 트이게 (꽉 차면 화면이 색 벽이 된다)
	float x = (UV.x - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.88, abs(x)) * smoothstep(1.0, 0.8, h);  // 칸 끝에서 잘려 보이지 않게
	float t = seconds * flow;
	float sway = texture(noise_tex, vec2(UV.x * 0.16 * (1.0 + 0.6 * jag) + 0.3, h * 0.22 - t * 0.3)).r - 0.5;
	x += sway * (0.9 - 0.5 * shell) * (1.0 - 0.45 * jag) * smoothstep(0.15, 1.0, h) - lean * h * h;
	float hh = h / mix(0.4, 1.0, level);
	float w = hh < 0.24 ? 0.42 + 0.34 * sqrt(hh / 0.24) : 0.76 * (1.0 - pow(clamp((hh - 0.24) / 0.76, 0.0, 1.0), 1.7 + 1.6 * jag));
	w += 0.1 * jag * smoothstep(0.15, 0.4, h);
	w *= mix(0.9, 1.12, fill);
	float fine = texture(noise_tex, vec2(x * 0.85 * cells * streak + 0.2, h * 0.13 * cells - t * 0.95)).r;
	float hair = thin ? fine : texture(noise_tex, vec2(x * (0.3 - 0.1 * jag) * cells * streak + 0.7, h * 0.07 * cells - t * 0.6)).r;
	float lick = texture(noise_tex, vec2(x * 0.5 * cells + 0.1, h * 0.24 * cells - t * 0.8)).r;
	float br = mix(fine, hair, 0.5 + 0.12 * jag);
	float e = (w - abs(x)) / 0.36 + (lick - 0.5) * (2.2 + 2.2 * h) * tongue * (1.0 - 0.35 * shell) + (br - 0.5) * 0.9 + 0.35 * fill;  // 0 = 가장자리. lick이 위로 핥는 혀
	if (jag > 0.0) {
		float n1 = texture(noise_tex, vec2(x * 0.31 + 0.15, h * 0.05 - t * 0.16)).r;
		float n2 = texture(noise_tex, vec2(x * 0.83 + 0.55, h * 0.09 - t * 0.34)).r;
		float top = 0.40 + 0.42 * pow(clamp(1.0 - abs(n1 - 0.5) * 4.2, 0.0, 1.0), 1.3) + 0.24 * pow(clamp(1.0 - abs(n2 - 0.5) * 4.2, 0.0, 1.0), 1.5) + 0.10 * (1.0 - x * x);
		float k = (top * mix(0.4, 1.0, level) - h) * 4.6 + (fine - 0.5) * 3.4 * smoothstep(0.3, 0.9, h) + (lick - 0.5) * 1.4 + 0.5 * fill;
		e = mix(e, min(e + 0.25, k), jag);
	}
	float a = smoothstep(0.0, 0.22 + 0.9 * wisp, e) * smoothstep(0.0, 0.14, h - 0.13 * x * x + (br - 0.5) * 0.12) * edge;
	a *= mix(0.5 + 0.35 * fill, 1.0, smoothstep(0.33, 0.47, br + smoothstep(0.1, 0.9, e) * 0.09));  // 마른 붓 결
	a *= (1.0 - 0.75 * wisp * smoothstep(0.25, 0.95, h)) * (1.0 - 0.8 * wisp * (1.0 - smoothstep(0.40, 0.52, br)));
	float core = smoothstep(0.35, 1.7, e) * 0.62 + (br - 0.5) * (2.6 - 0.6 * jag) + 0.3 * burst;
	vec3 col = mix(deep_color.rgb, main_color.rgb, smoothstep(0.0, 0.35, core));
	col = mix(col, light_color.rgb, smoothstep(0.5, 0.95, core));
	col = mix(col, ink.rgb, (1.0 - smoothstep(0.14, 0.38, e)) * ink.a * tongue);
	if (front) {
		a *= smoothstep(0.5, 0.62, br) * smoothstep(0.62, 0.3, h) * 0.8 * max(shell, burst);
	}
	if (sparks > 0.0) {
		vec2 g = vec2(UV.x * 13.0, (h - t * 1.1) * 15.0);
		vec2 c = floor(g);
		vec2 q = fract(g) - 0.5 - (vec2(hash(c + 7.0), hash(c + 3.0)) - 0.5) * 0.6;
		float s = step(1.0 - 0.12 * sparks, hash(c)) * (1.0 - smoothstep(0.06, 0.18, length(q * vec2(1.0, 0.6)))) * edge * (1.0 - h * 0.6);
		col = mix(col, light_color.rgb, s);
		a = max(a, s);
	}
	COLOR = vec4(col, a * strength * level * (1.0 - 0.35 * burst));
}
