shader_type canvas_item;
// 광폭 기운 '피어오름' (FrenzyAuraFx): 발밑에서 몸보다 크게 위로 일렁이며 오르는 원소 기운. 그림 없이 이어지는 잡음 하나로 붓결을 만든다.
// UV (0,0) 왼쪽 위 ~ (1,1) 오른쪽 아래, 가운데 아래가 발. 몸은 이 앞에 그려지니 색은 몸 밖 자리에서 가장 짙다.
// 잡음 읽기 4번 (thin = 가벼운 길: 3번).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color;
uniform vec4 main_color : source_color;
uniform vec4 light_color : source_color;
uniform float strength = 0.9;
uniform float sparks = 0.0;
uniform float flow = 0.7;
uniform float lean = 0.0;
uniform float streak = 1.6;
uniform float seconds = 0.0;
uniform float level = 1.0;
// 먹 몫 (0 = 원소색이 주, 0.4 = 먹 연기에 원소색 결), 결 사이 비침 (0 = 다 비침).
uniform float smoke = 0.0;
uniform float gap = 0.38;
// 결 크기를 몸 크기와 무관하게: 거인이면 칸이 커진 만큼 결을 촘촘히.
uniform float cells = 1.0;
uniform bool thin = false;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = seconds * flow;
	float sway = texture(noise_tex, vec2(UV.x * 0.16 + 0.3, h * 0.22 - t * 0.3)).r - 0.5;
	x += sway * smoothstep(0.15, 1.0, h) - lean * h * h;
	// 물방울 꼴: 발치에서 벌어졌다가 머리 위로 모인다 (차오르는 동안은 낮게)
	float hh = h / mix(0.4, 1.0, level);
	float w = hh < 0.24 ? 0.40 + 0.36 * sqrt(hh / 0.24) : 0.76 * (1.0 - pow(clamp((hh - 0.24) / 0.76, 0.0, 1.0), 1.5));
	COLOR = vec4(0.0);
	if ((w - abs(x)) / 0.38 + 1.4 + 0.8 * h > 0.0 || sparks > 0.0) {  // 기운이 닿을 수 없는 자리는 잡음을 안 읽는다 (칸의 3할쯤)
	float fine = texture(noise_tex, vec2(x * 0.85 * cells * streak + 0.2, h * 0.16 * cells - t * 0.75)).r;
	float hair = thin ? fine : texture(noise_tex, vec2(x * 0.3 * cells * streak + 0.7, h * 0.09 * cells - t * 0.5)).r;
	float lick = texture(noise_tex, vec2(x * 0.42 * cells + 0.1, h * 0.3 * cells - t * 0.62)).r;
	float br = (hair + fine) * 0.5;
	float e = (w - abs(x)) / 0.38 + (lick - 0.5) * (2.0 + 1.6 * h) + (br - 0.5) * 0.8;  // 0 = 가장자리, 안으로 커짐. lick이 위로 핥는 혀
	float a = smoothstep(0.0, 0.42, e) * smoothstep(0.0, 0.12, h - 0.09 * x * x) * (1.0 - smoothstep(0.86, 1.0, h));
	a *= mix(gap, 1.0, smoothstep(0.33, 0.5, br + smoothstep(0.2, 1.2, e) * 0.05));  // 마른 붓: 결 사이로 바닥이 비침
	a *= 1.0 - 0.35 * smoothstep(1.0, 1.9, e);
	float hot = smoothstep(0.1, 1.3, e) * 0.75 + (br - 0.5) * 2.4 - smoke;
	vec3 col = mix(ink.rgb, main_color.rgb, smoothstep(0.12, 0.42, hot));
	col = mix(col, light_color.rgb, smoothstep(0.72, 1.2, hot) * 0.9);
	a *= mix(ink.a, 1.0, smoothstep(0.1, 0.4, hot));
	if (sparks > 0.0) {
		vec2 g = vec2(UV.x * 13.0, (h - t * 1.3) * 15.0);
		vec2 c = floor(g);
		float n = hash(c);
		vec2 q = fract(g) - 0.5 - (vec2(hash(c + 7.0), hash(c + 3.0)) - 0.5) * 0.6;
		float s = step(1.0 - 0.13 * sparks, n) * (1.0 - smoothstep(0.05, 0.16, length(q * vec2(1.0, 0.7)))) * smoothstep(1.25, 0.6, abs(x)) * (1.0 - h * 0.8);
		col = mix(col, light_color.rgb, s);
		a = max(a, s);
	}
	COLOR = vec4(col, a * strength * level);
	}
}
