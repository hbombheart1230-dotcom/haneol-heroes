shader_type canvas_item;
render_mode blend_premul_alpha;
// 짝패 '무너지는 땅' (BrokenGroundFx, 32): 큰 땅판이 밀고 온 쪽부터 들려 솟았다가 제자리 구덩이로 무너진다.
// COLOR = (솟는 때, 높이 / 200, 갈래, 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (안쪽 · 옆면은 위에서 아래로, 판 번호 · 옆면은 기운 쪽).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float up_time = 0.08;
uniform float stand = 0.13;
uniform float down_time = 0.2;
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 soil : source_color = vec4(0.27, 0.17, 0.1, 1.0);
uniform vec4 earth : source_color = vec4(0.58, 0.4, 0.17, 1.0);
uniform vec4 light : source_color = vec4(0.82, 0.68, 0.45, 1.0);

varying flat float kind;
varying flat float own;
varying flat float mark;
varying float inner;
varying vec2 px;
varying float rise;

float risen(float a) {
	if (a <= 0.0) {
		return 0.0;
	}
	float k = min(a / up_time, 1.0);
	float d = clamp((a - up_time - stand) / down_time, 0.0, 1.0);
	return (1.0 - pow(1.0 - k, 3.0) + 0.08 * sin(PI * clamp((a - up_time * 0.6) / 0.1, 0.0, 1.0))) * (1.0 - d * d);
}

void vertex() {
	kind = floor(COLOR.b * 2.0 + 0.5);
	own = t - COLOR.r;
	mark = CUSTOM0.y;
	inner = CUSTOM0.x;
	px = UV;
	rise = risen(own);
	VERTEX.y -= COLOR.g * 200.0 * COLOR.a * rise;
}

void fragment() {
	float n = texture(noise_tex, px / 95.0 + seed).r;
	float dry = texture(noise_tex, vec2(px.x + px.y * 0.6, px.y - px.x * 0.4) / vec2(26.0, 170.0) + seed + mark * 0.13).r;  // 한쪽으로 쓸린 붓 자국
	float gone = clamp((own - up_time - stand) / down_time, 0.0, 1.0);  // 무너지는 몫
	float after = max(own - up_time - stand - down_time, 0.0);
	vec4 o = vec4(0.0);
	if (own > 0.0) {
		if (kind < 0.5) {  // 판이 빠져나간 구덩이: 가운데가 깊고, 무너진 뒤 천천히 메워진다
			float a = smoothstep(0.0, 0.22, inner + (n - 0.5) * 0.2) * (0.55 + 0.25 * n) * min(own / 0.05, 1.0) * (1.0 - smoothstep(0.1, 0.45, after));
			o = vec4(mix(soil.rgb * 0.6, pit.rgb, smoothstep(0.1, 0.5, inner)) * a, a);
		} else if (kind < 1.5) {  // 드러난 흙벽: 위 턱이 밝고 아래가 어둡다
			float v = inner;
			vec3 c = mix(earth.rgb * 0.8, soil.rgb, smoothstep(0.05, 0.4, v + (n - 0.5) * 0.4));
			c = mix(c, pit.rgb, smoothstep(0.45, 1.0, v + (dry - 0.5) * 0.5));
			c *= 0.88 + 0.2 * mark;
			float a = step(0.02, rise) * (1.0 - gone * gone);
			o = vec4(c * a, a);
		} else {  // 윗면: 들린 바닥. 가장자리에 고르지 않은 먹 선
			vec3 c = mix(earth.rgb * 0.72, earth.rgb, smoothstep(0.35, 0.6, dry));
			c = mix(c, light.rgb, smoothstep(0.62, 0.74, dry) * 0.6);
			c = mix(pit.rgb, c, smoothstep(0.03, 0.09, inner + (n - 0.5) * 0.06));
			c = mix(c, pit.rgb, gone * 0.65);  // 꺼지며 그늘진다
			float a = smoothstep(0.0, 0.25, rise) * (1.0 - smoothstep(0.45, 1.0, gone + (n - 0.5) * 0.4));
			o = vec4(c * a, a);
		}
	}
	COLOR = o;
}
