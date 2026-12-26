shader_type canvas_item;
render_mode blend_premul_alpha;
// 짝패 '무너지는 땅' (BrokenGroundFx, 32): 무대 바닥이 그 그림 그대로 큰 판째 들려 솟았다가 제자리로 꽂힌다.
// 윗면 = 그 자리의 무대 바닥 그림 (floor_grade와 같은 색 보정), 옆면 = 드러난 흙: 위는 그 바닥의 밝은 흙, 아래로 갈수록 어두운 밤색 (rock_tex는 깨진 결의 밝기만).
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
uniform float fall_at = 0.42;
uniform float down_time = 0.09;
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform float stone = 0.0;  // 솟는 바위: 윗면을 옆면의 돌빛으로 (바닥 그림은 등불 빛을 안 받아, 밝은 데서 솟은 판만 퍼렇게 떴다), 떨어지며 함께 걷힌다
uniform sampler2D rock_tex : filter_linear;
uniform vec4 lip : source_color = vec4(0.8, 0.74, 0.69, 1.0);  // 솟는 바위의 돌빛
uniform vec4 soil : source_color = vec4(0.66, 0.45, 0.24, 1.0);  // 밝은 흙. 누런 바닥에서는 그 바닥의 빛깔을 따른다
uniform vec4 chestnut : source_color = vec4(0.23, 0.125, 0.06, 1.0);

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
	float d = clamp((t - fall_at) / down_time, 0.0, 1.0);
	return (1.0 - pow(1.0 - k, 3.0)) * (1.0 - d * d);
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
	VERTEX.x += sign(VERTEX.x) * wall * COLOR.a * 0.3 * stone;  // 솟는 바위는 바깥으로 비스듬히 (곧게 서면 잘린 상자로 읽힌다)
	VERTEX.y -= wall * COLOR.a;
}

void fragment() {
	float n = texture(noise_tex, px / 95.0 + seed).r;
	float after = max(t - fall_at - down_time, 0.0);
	vec4 o = vec4(0.0);
	if (own > 0.0) {
		if (kind < 1.5) {  // 드러난 땅속: 흙빛 (잿빛 돌은 누런 바닥에서 떠 보였다, 메인 12-26), 검정은 맨 아래 가장자리만 (검은 옆면은 구덩이와 이어져 큰 덩어리가 됐다, 12-26).
			// 결은 구덩이 그림의 밝기만 받는다 (그 그림의 붉은 불씨는 예고 빛이라 뺀다)
			float deep = inner * wall;  // 윗면에서 내려온 깊이 (px)
			float along = abs(fract((px.x + 0.8 * px.y) / 260.0 + seed) * 2.0 - 1.0);
			float v = dot(texture(rock_tex, vec2(mix(0.35, 0.66, along), mix(0.31, 0.52, min((deep + 14.0 * n) / mix(130.0, 260.0, stone), 1.0)))).rgb, LUMA);
			vec3 near = (ground(px) + ground(px + vec2(37.0, 21.0)) + ground(px - vec2(29.0, 43.0))) / 3.0;  // 둘레 바닥의 빛깔 (무늬는 빼고)
			vec3 top = mix(soil.rgb, near * (dot(soil.rgb, LUMA) / max(dot(near, LUMA), 0.05)), 0.6 * smoothstep(0.35, 0.65, 1.0 - near.b / max(near.r, 0.004)) * smoothstep(0.02, 0.08, near.r));  // 흙빛 바닥만: 푸르거나 바랜 나무판을 섞으면 잿빛이다
			vec3 c = mix(top, chestnut.rgb, smoothstep(0.05, 0.75, inner + 0.25 * (n - 0.5)));
			float face = smoothstep(0.04, 0.24, v + 0.1 * (n - 0.5));
			float edge = 1.0 - smoothstep(2.0 + 3.0 * n, 4.0 + 5.0 * n, deep);
			c *= mix(0.5, 1.1, face) * (0.92 + 0.22 * mark);  // 밝은 면과 어두운 면이 갈리는 깨진 결
			c = mix(c, top * 1.12, edge);
			vec3 rock = mix(lip.rgb * mix(0.2, 0.95, face) * (0.92 + 0.22 * mark), lip.rgb * 1.2, edge);  // 어두운 틈과 밝은 모서리: 잿빛 한 장이면 널빤지로 읽힌다 (12-27)
			c = mix(c, rock, min(stone * 1.25, 1.0));  // 솟는 바위의 옆면은 돌
			c = mix(c, pit.rgb, smoothstep(0.7, 0.92, inner + (n - 0.5) * 0.3) * 0.9);
			float a = step(2.0, wall) * (1.0 - smoothstep(0.9, 1.0, inner + (n - 0.5) * 0.2));
			o = vec4(c * a, a);
		} else {  // 윗면: 들린 바닥 그대로. 어두운 바닥에서는 더 밝혀 둘레와 갈라진다
			vec3 c = ground(px);
			float lit = mix(1.6, 1.22, smoothstep(0.12, 0.45, dot(c, LUMA)));
			c *= mix(1.0, lit * mix(0.85, 1.0, smoothstep(0.45, 0.9, high)), rise);
			c = mix(c, lip.rgb * (0.5 + 0.35 * n + 0.25 * dot(c, LUMA)), stone);
			c = mix(pit.rgb, c, max(smoothstep(0.012, 0.03, inner), after * 8.0));
			float a = smoothstep(0.0, 0.2, max(rise, step(fall_at, t))) * (1.0 - smoothstep(0.02, 0.25, after));  // 꽂힌 뒤엔 제 바닥으로 스며든다
			a *= mix(1.0, smoothstep(0.0, 0.3, rise), stone);
			o = vec4(c * a, a);
		}
	}
	if (stone > 0.0) o.rgb *= mix(1.0, 0.5 + 0.5 * smoothstep(0.04, 0.4, dot(ground(px), LUMA)), min(stone * 1.25, 1.0));  // 솟는 바위도 그 자리 바닥의 어둠을 받는다 (안 받으면 떠 보인다)
	COLOR = o;
}
