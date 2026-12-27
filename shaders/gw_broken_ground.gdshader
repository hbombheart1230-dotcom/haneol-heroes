shader_type canvas_item;
render_mode blend_premul_alpha;
// 짝패 '무너지는 땅' (BrokenGroundFx, 32): 무대 바닥이 그 그림 그대로 큰 판째 들려 솟았다가 제자리로 꽂힌다.
// 윗면 = 그 자리의 무대 바닥 그림 (floor_grade와 같은 색 보정), 옆면 = 드러난 흙: 위는 그 바닥의 밝은 흙, 아래로 갈수록 어두운 밤색 (rock_tex는 깨진 결의 밝기만).
// COLOR = (솟는 때, 높이 / TOP, 갈래 (0 떨어지는 흙덩이 · 1 옆면 · 2 윗면), 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (안쪽 · 옆면은 위에서 아래로, 판 번호 · 옆면은 기운 쪽).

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
uniform float own_hold = 0.0;  // 0보다 크면 함께 꽂히지 않고 판마다 제가 선 지 이만큼 뒤에 눕는다 (번지는 땅)
uniform float fresh_soil = 0.0;  // 1 = 들린 면이 어두운 바닥에서도 밝은 흙빛 (번지는 땅: 밤 무대에서 안 보였다)
uniform float glint = 1.0;  // 솟는 순간 깨진 가장자리를 스치는 빛의 몫
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform float stone = 0.0;  // 솟는 바위: 윗면을 옆면의 돌빛으로 (바닥 그림은 등불 빛을 안 받아, 밝은 데서 솟은 판만 퍼렇게 떴다), 떨어지며 함께 걷힌다
uniform sampler2D rock_tex : filter_linear;
uniform vec4 lip : source_color = vec4(0.8, 0.74, 0.69, 1.0);  // 솟는 바위의 돌빛
uniform vec4 ink : source_color = vec4(0.2, 0.165, 0.145, 1.0);  // 뇌진격 금의 먹빛: 밑동이 금과 이어진다
uniform vec4 soil : source_color = vec4(0.66, 0.45, 0.24, 1.0);  // 밝은 흙. 누런 바닥에서는 그 바닥의 빛깔을 따른다
uniform vec4 spark : source_color = vec4(1.0, 0.93, 0.68, 1.0);  // 두 기술이 만난 순간의 빛 (광개토의 옅은 노랑)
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
varying float full;  // 다 솟았을 때 들리는 높이 (px)
varying float wall;  // 드러난 흙벽의 높이 (px)

// 이 판이 떨어지기 시작한 뒤 흐른 시간 (아직이면 음수).
float fallen(float a) {
	return own_hold > 0.0 ? a - own_hold : t - fall_at;
}

float risen(float a) {
	if (a <= 0.0) {
		return 0.0;
	}
	float k = min(a / up_time, 1.0);
	float d = clamp(fallen(a) / down_time, 0.0, 1.0);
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

// 솟는 바위 (RisingRockMesh, 33): 꺾인 면마다 밝기(mark)가 갈리고, 결은 구덩이 벽의 먹결을 면마다 다른 쪽으로 옅게 (세로 결은 통나무로 읽혔다).
// mark 1.5 이상 = 깨진 변의 밝은 테, 0 아래 = 획의 먹금 (inner = 획의 가로).
vec4 shard(float n, vec3 here) {
	vec2 p = vec2(px.x, px.y - full);
	float turn = mark * 5.0;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	vec2 at = abs(fract(p / vec2(328.0, 286.0) + vec2(seed, seed * 3.0)) * 2.0 - 1.0);
	float v = dot(texture(rock_tex, vec2(0.34, 0.33) + vec2(0.32, 0.28) * at).rgb, LUMA);
	float cut = smoothstep(0.03, 0.22, v + 0.12 * (n - 0.5));
	vec3 c = mix(ink.rgb, lip.rgb * 0.86, 0.35 + 0.65 * cut) * mark;
	// 갈필: 면마다 다른 쪽으로 길게 쓸린 마른 붓 자국 (먹이 스친 줄, 붓이 비껴간 밝은 줄). 매끈한 면은 도형으로 읽혔다 (메인 12-27)
	float hair = texture(noise_tex, vec2(p.x / 210.0, p.y / 15.0) + seed).r;
	float load = texture(noise_tex, p / 70.0 - seed).r;
	c = mix(c, ink.rgb * 0.9, 0.7 * smoothstep(0.52, 0.66, hair + 0.35 * (load - 0.5)));
	c = mix(c, lip.rgb * max(mark, 0.6) * 1.08, 0.5 * smoothstep(0.5, 0.38, hair) * smoothstep(0.4, 0.6, load));
	float up = full * rise;
	float a = smoothstep(0.0, 0.3, rise);
	float grit = texture(noise_tex, vec2(px.x, up) / 26.0 + seed).r;
	if (mark > 1.5 || mark < 0.0) {  // 획: 가로 가장자리가 해지고 먹이 떨어진 데서 끊긴다
		c = mark > 1.5 ? lip.rgb * 1.2 : ink.rgb * 0.75;
		a *= smoothstep(0.0, 0.18, (mark > 1.5 ? 0.62 : 0.8) - abs(inner) * 0.6 - smoothstep(0.42, 0.68, grit) * 0.75);
	}
	// 밑동: 그 자리 바닥의 흙가루가 돌에 묻어 올라오고, 알갱이로 흩어지며 땅에 잠긴다
	float buried = min(46.0, wall * 0.34);
	vec3 earth = mix(soil.rgb * 0.55, here, 0.55) * (0.6 + 0.6 * load);
	c = mix(c, earth, smoothstep(0.35, 0.6, 1.0 - up / buried + 0.5 * (grit - 0.5)));
	a *= smoothstep(0.0, 0.16, up / buried * 1.5 - 0.1 - smoothstep(0.3, 0.72, grit));
	return vec4(c * a, a);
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
	full = COLOR.g * TOP * COLOR.a;
	VERTEX.y -= wall * COLOR.a;
	if (kind < 0.5) {  // 옆면에서 떨어지는 흙덩이: 제 무게로 떨어져 땅에 닿으면 멎는다
		float land = sqrt(full / 550.0);
		VERTEX = UV + vec2(mark * 70.0 * clamp(own, 0.0, land), -max(full - 550.0 * own * own, 0.0));
		wall = 18.0;
		rise = 1.0;
	}
}

void fragment() {
	float n = texture(noise_tex, px / 95.0 + seed).r;
	float after = max(fallen(own) - down_time, 0.0);
	vec3 here = ground(px);  // 이 자리 바닥 (한 번만 잰다)
	vec4 o = vec4(0.0);
	if (stone > 0.0 && own > 0.0) {
		o = shard(n, here) * (1.0 - smoothstep(0.02, 0.2, after));
	} else if (own > 0.0) {
		if (kind < 1.5) {  // 드러난 땅속: 흙빛 (잿빛 돌은 누런 바닥에서 떠 보였다, 메인 12-26), 검정은 맨 아래 가장자리만 (검은 옆면은 구덩이와 이어져 큰 덩어리가 됐다, 12-26).
			// 결은 구덩이 그림의 밝기만 받는다 (그 그림의 붉은 불씨는 예고 빛이라 뺀다)
			float deep = inner * wall;  // 윗면에서 내려온 깊이 (px)
			float along = abs(fract((px.x + 0.8 * px.y) / 260.0 + seed) * 2.0 - 1.0);
			float v = dot(texture(rock_tex, vec2(mix(0.35, 0.66, along), mix(0.31, 0.52, min((deep + 14.0 * n) / 130.0, 1.0)))).rgb, LUMA);
			vec3 near = (here + ground(px + vec2(37.0, 21.0)) + ground(px - vec2(29.0, 43.0))) / 3.0;  // 둘레 바닥의 빛깔 (무늬는 빼고)
			vec3 top = mix(soil.rgb, near * (dot(soil.rgb, LUMA) / max(dot(near, LUMA), 0.05)), 0.6 * smoothstep(0.35, 0.65, 1.0 - near.b / max(near.r, 0.004)) * smoothstep(0.02, 0.08, near.r));  // 흙빛 바닥만: 푸르거나 바랜 나무판을 섞으면 잿빛이다
			vec3 c = mix(top, chestnut.rgb, smoothstep(0.05, 0.75, inner + 0.25 * (n - 0.5)));
			float edge = 1.0 - smoothstep(2.0 + 3.0 * n, 4.0 + 5.0 * n, deep);
			c = mix(ink.rgb, c * 1.05, smoothstep(0.02, 0.2, v + 0.1 * (n - 0.5))) * (0.86 + 0.28 * mark);  // 틈은 둘레 금의 먹빛, 밝은 면만 흙빛: 온통 갈색이면 오려 붙인 종이로 읽혔다 (33)
			if (fresh_soil > 0.0) {  // 세로 결을 지우고 흙덩이가 얼룩지게: 결이 곧게 서면 나무토막으로 읽힌다
				float clod = texture(noise_tex, vec2(px.x + 0.6 * px.y, deep * 1.3) / 70.0 + seed).r;
				float grit = texture(noise_tex, vec2(px.x + 0.6 * px.y, deep * 1.1) / 23.0 - seed).r;
				vec3 dirt = mix(top, chestnut.rgb, 0.15 + 0.75 * smoothstep(0.1, 0.95, inner)) * (0.45 + 0.8 * clod + 0.35 * grit) * mix(1.0, 0.4, smoothstep(0.12, 0.4, dot(here, LUMA)));  // 밝은 바닥에서는 벽이 어두워야 들린 높이가 읽힌다
				c = mix(c, dirt, 0.85 * fresh_soil);
			}
			c = mix(c, top * 1.12, edge);
			float foot = fresh_soil > 0.0 ? texture(noise_tex, (px + vec2(0.0, deep)) / 52.0 - seed).r : n;
			c = mix(c, pit.rgb, smoothstep(0.7, 0.92, inner + (foot - 0.5) * 0.3) * 0.9);
			float a = step(2.0, wall) * (1.0 - smoothstep(0.9, 1.0, inner + (n - 0.5) * 0.2));
			if (fresh_soil > 0.0) {  // 밑동은 곧은 줄로 끊기지 않고 부스러진다
				float bit = texture(noise_tex, (px + vec2(0.35 * deep, deep)) / 37.0 + seed * 3.0).r;  // 깊이까지 넣어 알갱이로: 가로로만 바뀌면 빗살로 늘어졌다
				a *= 1.0 - smoothstep(0.78, 0.9, inner + (bit - 0.5) * 0.5 * smoothstep(0.4, 0.85, inner));
				a *= kind < 0.5 ? 1.0 - smoothstep(0.0, 0.14, after) : 1.0;
			}
			o = vec4(c * a, a);
		} else {  // 윗면: 들린 바닥 그대로. 어두운 바닥에서는 더 밝혀 둘레와 갈라진다
			vec3 c = here;
			float pale = fresh_soil * smoothstep(0.12, 0.35, dot(c, LUMA));  // 번지는 땅, 밝은 바닥: 들린 면이 둘레와 같은 색이라 녹아들었다. 더 밝히고 깨진 가장자리에 가는 밝은 붓 테 (메인 12-28)
			float worn = texture(noise_tex, px / 150.0 + seed * 2.0).r;  // 붓의 눌림: 테가 굵어졌다 가늘어진다
			float lit = mix(1.6, 1.22, smoothstep(0.12, 0.45, dot(c, LUMA)));
			lit = max(lit, mix(lit, 1.36, pale));
			c *= mix(1.0, lit * mix(0.85, 1.0, smoothstep(0.45, 0.9, high)), rise);
			c = mix(c, soil.rgb * (0.5 + 0.45 * n), 0.6 * fresh_soil * rise * (1.0 - smoothstep(0.1, 0.4, dot(here, LUMA))));
			float brim = 0.05 + 0.11 * smoothstep(0.3, 0.7, worn);
			c = mix(c, spark.rgb, 0.62 * pale * rise * (1.0 - smoothstep(brim * 0.45, brim, inner)));
			c = mix(pit.rgb, c, max(smoothstep(0.012, 0.03, inner), after * 8.0));
			float a = smoothstep(0.0, 0.2, max(rise, step(0.0, fallen(own)))) * (1.0 - smoothstep(0.02, mix(0.25, 0.1, fresh_soil), after));  // 꽂힌 뒤엔 제 바닥으로 스며든다
			o = vec4(c * a, a);
		}
	}
	float dim = smoothstep(0.04, 0.4, dot(here, LUMA));
	if (stone <= 0.0 && kind < 1.5) o.rgb *= mix(0.66, 1.0, max(dim, fresh_soil));  // 어두운 바닥에서 흙벽만 환하면 오려 붙인 것처럼 뜬다 (33)
	if (stone <= 0.0 && own > 0.0 && kind > 0.5) {  // 짝패: 솟는 순간 판의 깨진 가장자리마다 옅은 노란빛이 한 번 스치고 꺼진다 (혼자 솟는 완성과 갈린다, 33)
		float rim = kind < 1.5 ? 1.0 - smoothstep(4.0, 12.0 + 8.0 * n, inner * wall) : 1.0 - smoothstep(0.03, 0.12 + 0.06 * n, inner);
		float lit = rim * smoothstep(0.0, 0.03, own) * exp(-max(own - 0.08, 0.0) * 9.0) * smoothstep(0.1, 0.5, rise);
		lit *= 0.25 + 0.75 * smoothstep(0.36, 0.6, texture(noise_tex, px / 420.0 - seed).r);  // 마른 붓처럼 끊긴 빛: 고른 테두리는 단추 테로 보인다
		o.rgb = mix(o.rgb, spark.rgb * o.a, 0.9 * glint * lit);
	}
	if (stone > 0.0) {  // 솟는 바위도 그 자리 바닥의 어둠을 받는다 (안 받으면 떠 보인다). 치솟는 순간만 깨진 면이 환했다가 식는다 (33)
		float fresh = 1.0 - smoothstep(0.05, 0.2, own);
		o.rgb *= mix(0.85, 1.0, dim) * (1.0 + 0.4 * fresh);
		o.rgb += lip.rgb * o.a * 0.05 * fresh;
	}
	COLOR = o;
}
