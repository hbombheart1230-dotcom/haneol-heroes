shader_type canvas_item;
render_mode blend_premul_alpha;
// 짝패 '무너지는 땅' (BrokenGroundFx, 32): 무대 바닥이 그 그림 그대로 큰 판째 들려 솟았다가 제자리 구덩이로 무너진다.
// 윗면 = 그 자리의 무대 바닥 그림 (floor_grade와 같은 색 보정), 옆면 = 같은 바닥이 어둡게 이어진 흙벽. 칠한 판은 나무 널빤지로 보였다 (12-26).
// COLOR = (솟는 때, 높이 / TOP, 갈래, 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (안쪽 · 옆면은 위에서 아래로, 판 번호 · 옆면은 기운 쪽).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform sampler2D floor_tex : repeat_enable, filter_linear;
uniform bool has_floor = false;
uniform bool graded = false;  // 무대에 색 보정 재질이 있다: floor_grade는 COLOR(이미 그림이 곱해진 값)에 그림을 또 곱하므로 여기서도 두 번
uniform vec2 floor_at = vec2(0.0);      // 땅 가운데의 UV
uniform vec2 floor_step = vec2(0.001);  // 1px의 UV
uniform vec4 floor_tint : source_color = vec4(1.0);
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform float detail_strength = 0.0;
uniform vec2 map_px = vec2(1.0);
uniform float detail_px = 512.0;
uniform float value_mult = 1.0;
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float pivot = 0.3;
uniform vec4 shadow_tint : source_color = vec4(1.0);
uniform vec4 light_tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
uniform float tint_split = 0.3;
uniform sampler2D over_tex : filter_linear;  // 무대가 바닥 위에 덮는 어둠 (StageLook.overlay_texture)
uniform float over = 0.0;
uniform vec2 over_at = vec2(0.0);
uniform vec2 over_step = vec2(0.001);
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float up_time = 0.09;  // 때는 BrokenGround가 싣는다
uniform float stand = 0.19;
uniform float down_time = 0.09;
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform vec4 soil : source_color = vec4(0.27, 0.17, 0.1, 1.0);

const float TOP = 240.0;
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

varying flat float kind;
varying flat float own;
varying flat float mark;
varying float inner;
varying vec2 px;
varying float rise;
varying float high;
varying float wall;  // 드러난 흙벽의 높이 (px)

float risen(float a) {
	if (a <= 0.0) {
		return 0.0;
	}
	float k = min(a / up_time, 1.0);
	float d = clamp((a - up_time - stand) / down_time, 0.0, 1.0);
	return (1.0 - pow(1.0 - k, 3.0)) * (1.0 - d * d);  // BrokenGround.risen과 같은 셈
}

vec3 ground(vec2 p) {
	vec3 c = has_floor ? texture(floor_tex, floor_at + p * floor_step).rgb * floor_tint.rgb : floor_tint.rgb * (0.85 + 0.3 * texture(noise_tex, p / 120.0).r);
	if (graded) {
		c *= texture(floor_tex, floor_at + p * floor_step).rgb;
	}
	if (detail_strength > 0.0) {  // 무대의 결: 빠지면 대비 때문에 판만 하얗게 뜬다
		c *= 1.0 + (texture(detail_tex, (floor_at + p * floor_step) * map_px / detail_px).r - 0.5) * 2.0 * detail_strength;
	}
	c = mix(vec3(dot(c, LUMA)), c, saturation) * value_mult;
	c = max((c - pivot) * contrast + pivot, vec3(0.0));
	float y = dot(c, LUMA);
	vec3 tint = mix(shadow_tint.rgb, light_tint.rgb, smoothstep(tint_split * 0.4, tint_split * 1.8, y));
	c = mix(c, tint * (y / max(dot(tint, LUMA), 0.02)), tint_mix);
	if (over > 0.0) {
		vec4 dark = texture(over_tex, over_at + p * over_step);
		c = mix(min(c, vec3(1.0)), dark.rgb, dark.a * over);
	}
	return c;
}

void vertex() {
	kind = floor(COLOR.b * 2.0 + 0.5);
	own = t - COLOR.r;
	mark = CUSTOM0.y;
	inner = CUSTOM0.x;
	px = UV;
	high = COLOR.a;
	rise = risen(own);
	wall = COLOR.g * TOP * rise;
	VERTEX.y -= wall * COLOR.a;
}

void fragment() {
	float n = texture(noise_tex, px / 95.0 + seed).r;
	float fine = texture(noise_tex, px / 34.0 - seed).r;
	float gone = clamp((own - up_time - stand) / down_time, 0.0, 1.0);  // 무너지는 몫
	float after = max(own - up_time - stand - down_time, 0.0);
	vec4 o = vec4(0.0);
	if (own > 0.0) {
		if (kind < 0.5) {  // 판이 빠져나간 구덩이: 가운데가 깊고, 무너진 뒤 메워진다
			float a = smoothstep(0.0, 0.16, inner + (n - 0.5) * 0.2) * (0.62 + 0.25 * n) * min(own / 0.05, 1.0) * mix(1.0, 0.5, gone) * (1.0 - smoothstep(0.03, 0.34, after + (fine - 0.5) * 0.1));
			o = vec4(mix(soil.rgb * 0.6, pit.rgb, smoothstep(0.05, 0.4, inner)) * a, a);
		} else if (kind < 1.5) {  // 드러난 땅속: 가로로 층진 흙 세 겹, 위 모서리에 밝은 가는 선. 아래는 먹으로 잠긴다
			float wave = (texture(noise_tex, vec2(px.x / 150.0, 0.3) + seed).r - 0.5) * 26.0;
			float deep = inner * wall + wave;  // 윗면에서 내려온 깊이 (px)
			float grain = texture(noise_tex, vec2(px.x / 90.0, deep / 9.0) + seed).r;  // 옆으로 누운 결
			float edge = 2.0 + 5.0 * (fine - 0.5);
			vec3 top = ground(px) * 0.8 + 0.03;
			vec3 c = mix(top, soil.rgb * 1.55, smoothstep(16.0 - edge, 16.0 + edge, deep));
			c = mix(c, soil.rgb * 0.8, smoothstep(50.0 - edge, 50.0 + edge, deep));
			c = mix(c, soil.rgb * 1.15, smoothstep(88.0 - edge, 88.0 + edge, deep));
			c *= 0.82 + 0.36 * grain + 0.16 * mark;
			c = mix(c, pit.rgb, smoothstep(0.55, 1.0, inner) * 0.8);
			c = mix(c, min(ground(px) * 1.5 + 0.16, vec3(1.0)), 1.0 - smoothstep(2.0, 4.0, inner * wall));
			float a = step(2.0, wall) * (1.0 - smoothstep(0.86, 1.0, inner + (grain - 0.5) * 0.3));
			o = vec4(c * a, a);
		} else {  // 윗면: 들린 바닥 그대로. 어두운 바닥에서는 더 밝혀 둘레와 갈라지고, 부서진 가장자리에 고르지 않은 먹 선
			vec3 c = ground(px);
			float lit = mix(1.6, 1.12, smoothstep(0.12, 0.45, dot(c, LUMA)));
			c *= mix(1.0, lit * mix(0.85, 1.0, smoothstep(0.45, 0.9, high)), rise);
			float rim = inner + (fine - 0.5) * 0.1;
			c = mix(pit.rgb, c, max(smoothstep(0.015, 0.05, rim), after * 6.0));
			float a = smoothstep(0.0, 0.2, rise + gone) * (1.0 - smoothstep(0.06, 0.34, after + (fine - 0.5) * 0.1));  // 꽂힌 뒤엔 제 바닥으로 스며든다
			o = vec4(c * a, a);
		}
	}
	COLOR = o;
}
