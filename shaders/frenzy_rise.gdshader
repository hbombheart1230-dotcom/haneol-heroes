shader_type canvas_item;
// 광폭 기운 '피어오름' (FrenzyAuraFx): 발밑에서 몸보다 크게 위로 일렁이며 오르는 원소 기운. 그림 없이 이어지는 잡음 하나로 붓결을 만든다.
// UV (0,0) 왼쪽 위 ~ (1,1) 오른쪽 아래, 가운데 아래가 발. 몸은 이 앞에 그려지니 색은 몸 밖 자리에서 가장 짙다.
// 잡음 읽기 3번 (thin = 가벼운 길: 2번).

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
uniform bool thin = false;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = seconds * flow;
	float sway = texture(noise_tex, vec2(UV.x * 0.22 + 0.3, h * 0.28 - t * 0.38)).r - 0.5;
	x += sway * 1.1 * smoothstep(0.05, 0.9, h) - lean * h * h;
	float top = mix(0.45, 1.0, level);
	float w = mix(0.55, 0.86, smoothstep(0.0, 0.3, h)) * (1.0 - 0.62 * smoothstep(0.35, top, h));
	float e = 1.0 - abs(x) / max(w, 0.02);
	float hair = texture(noise_tex, vec2(x * 0.32 * streak + 0.7, h * 0.13 - t * 0.55)).r;
	float lump = thin ? hair : texture(noise_tex, vec2(x * 0.17 + 0.1, h * 0.24 - t * 0.42)).r;
	float d = e + (lump - 0.5) * 1.5 - smoothstep(0.3, top, h) * 0.75;
	float a = smoothstep(0.02, 0.42, d);
	a *= mix(0.35, 1.0, smoothstep(0.34, 0.56, hair + d * 0.28));
	float hot = d + (hair - 0.5) * 1.3;
	vec3 col = mix(ink.rgb, main_color.rgb, smoothstep(0.12, 0.42, hot));
	col = mix(col, light_color.rgb, smoothstep(0.5, 0.95, hot) * 0.85);
	a *= mix(ink.a, 1.0, smoothstep(0.1, 0.4, hot)) * smoothstep(0.0, 0.06, h);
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
