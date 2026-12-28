shader_type canvas_item;
render_mode blend_premul_alpha;
// 짝패 '무너지는 땅' (BrokenGroundFx, 32): 무대 바닥이 그 그림 그대로 큰 판째 들려 솟았다가 제자리로 꽂힌다.
// 윗면 = 그 자리의 무대 바닥 그림 (floor_grade와 같은 색 보정), 옆면 = 드러난 흙: 위는 그 바닥의 밝은 흙, 아래로 갈수록 어두운 밤색 (rock_tex는 깨진 결의 밝기만).
// COLOR = (솟는 때, 높이 / TOP, 갈래 (0 떨어지는 흙덩이 · 1 옆면 · 2 윗면), 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (안쪽 · 옆면은 위에서 아래로, 판 번호 · 옆면은 기운 쪽 · 들린 자리의 그늘은 -1).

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
uniform float own_late = 0.0;  // 늦게 솟은 판일수록 솟는 때 × 이만큼 더 서 있다 (own_hold가 0보다 작아도 된다)
uniform float rolling = 0.0;  // 1 = 정복자의 이어 솟는 땅: 옆면이 그 자리 바닥의 재질이고, 바깥 끝부터 기울어 무너진다
uniform vec4 timber : source_color = vec4(0.46, 0.31, 0.2, 1.0);
uniform float wood = 0.0;  // 그 바닥이 나무 갑판 (GroundHitFx.floor_kind): 옆면이 흙 대신 쪼개진 나뭇결
uniform vec4 pit : source_color = vec4(0.075, 0.045, 0.028, 1.0);
uniform float stone = 0.0;  // 솟는 바위: 윗면을 옆면의 돌빛으로 (바닥 그림은 등불 빛을 안 받아, 밝은 데서 솟은 판만 퍼렇게 떴다), 떨어지며 함께 걷힌다
uniform sampler2D rock_tex : filter_linear;
uniform vec4 lip : source_color = vec4(0.8, 0.74, 0.69, 1.0);  // 솟는 바위의 돌빛
uniform vec4 ink : source_color = vec4(0.2, 0.165, 0.145, 1.0);  // 뇌진격 금의 먹빛: 밑동이 금과 이어진다
uniform vec4 soil : source_color = vec4(0.66, 0.45, 0.24, 1.0);  // 밝은 흙. 누런 바닥에서는 그 바닥의 빛깔을 따른다
uniform vec4 spark : source_color = vec4(1.0, 0.93, 0.68, 1.0);  // 두 기술이 만난 순간의 빛 (광개토의 옅은 노랑)
uniform vec4 chestnut : source_color = vec4(0.23, 0.125, 0.06, 1.0);

const float TOP = 240.0;
const float TOPPLE = 0.07;  // RollingGround.TOPPLE: 가장 높이 들린 끝이 이만큼 늦게 내려앉는다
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
	return own_hold != 0.0 ? a - own_hold - own_late * (t - a) : t - fall_at;
}

float risen(float a, float lift) {
	if (a <= 0.0) {
		return 0.0;
	}
	float k = min(a / up_time, 1.0);
	float late = rolling * TOPPLE * clamp((lift - 0.45) / 0.55, 0.0, 1.0);  // 낮은 (바깥) 끝부터 앉는다
	float d = clamp((fallen(a) - late) / down_time, 0.0, 1.0);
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
	rise = risen(own, high);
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

// 들린 자리와 그 둘레에 떨어지는 그늘 (구멍은 벌집 금이 아니다)
vec4 hollow(float n) {
	float a = 0.86 * smoothstep(0.0, 0.5, rise) * smoothstep(0.0, 0.3, inner + 0.12 * (n - 0.5));
	return vec4(pit.rgb * a, a);
}

// 이어 솟는 땅의 옆면: 그 자리 바닥 빛깔을 짙게 한 붓결. 나무는 가로로 쪼개진 결과 가시, 흙과 돌은 덩이와 잔돌.
vec4 torn(float n, vec3 here) {
	float deep = inner * wall;
	vec3 near = (here + ground(px + vec2(37.0, 21.0)) + ground(px - vec2(29.0, 43.0)) + ground(px + vec2(-51.0, 34.0))) * 0.25;
	near = mix(vec3(dot(near, LUMA)), near, 1.15);
	near = mix(near, timber.rgb * (dot(near, LUMA) / dot(timber.rgb, LUMA)), 0.55 * wood);  // 쪼개진 속은 물들지 않은 나무
	float bright = dot(near, LUMA);
	float night = wood * (1.0 - smoothstep(0.06, 0.16, bright));  // 밤의 배: 바닥이 거의 검어 솟은 판이 묻힌다
	near = mix(near, timber.rgb * 0.8, 0.55 * night);
	bright = dot(near, LUMA);
	near *= max(1.0, 0.17 / max(bright, 0.03));  // 밤 무대에서도 뜯긴 결이 보일 만큼
	bright = max(bright, 0.17);
	float along = px.x + 0.7 * px.y;
	float load = texture(noise_tex, vec2(along, deep * 1.4) / 80.0 + seed).r;
	float hair = texture(noise_tex, vec2(along / 38.0, deep / 330.0) + seed * 2.0).r;  // 쪼개진 나뭇결: 뜯긴 쪽으로 길게 선다
	float clod = texture(noise_tex, vec2(along, deep * 1.2) / 170.0 - seed).r;
	float grain = mix(0.55 + 0.9 * (clod - 0.2) * (0.6 + 0.8 * load), 0.45 + 1.1 * smoothstep(0.3, 0.7, hair) * (0.7 + 0.6 * load), wood);
	vec3 c = near * mix(1.0, 0.42, smoothstep(0.0, 0.85, inner)) * grain * mix(1.35, 0.56, smoothstep(0.08, 0.36, bright)) * (0.9 + 0.22 * mark);
	c = mix(c, near * 1.5, (1.0 - wood) * 0.4 * smoothstep(0.62, 0.78, texture(noise_tex, vec2(along, deep) / 120.0 + seed * 5.0).r));  // 잔돌
	// 앞 가장자리의 밝은 결 한 줄: 붓의 눌림대로 굵어졌다 가늘어진다. 이 줄과 짙은 옆면이 판을 둘레와 가른다 (메인 12-28)
	float brim = min(2.0 + 7.0 * smoothstep(0.25, 0.75, load), wall * 0.16) + 0.01;  // 내려앉는 판에서는 함께 가늘어진다
	c = mix(c, mix(near * 2.0, spark.rgb * 0.95, max(0.6 * smoothstep(0.08, 0.36, bright), 0.5 * night)), 0.92 * smoothstep(8.0, 24.0, wall) * (1.0 - smoothstep(brim * 0.55, brim, deep)));
	c = mix(c, pit.rgb, 0.6 * smoothstep(0.65, 1.0, inner + (n - 0.5) * 0.4));
	// 밑동: 흙은 알갱이로 부스러지고, 나무는 세로 가시로 뜯긴다
	float bit = texture(noise_tex, vec2(along, deep) / 66.0 + seed * 3.0).r;
	float splint = texture(noise_tex, vec2(along / 46.0, deep / 400.0) - seed).r;
	float lobe = texture(noise_tex, vec2(along / 210.0, 0.37) + seed * 4.0).r;  // 두께가 자리마다 달라 상자가 아니라 뜯겨 나온 판이다
	float a = smoothstep(3.0, mix(12.0, 34.0, clamp(fallen(own) / 0.05, 0.0, 1.0)), wall) * (1.0 - smoothstep(0.72, 0.8, inner + 0.6 * (lobe - 0.35) * smoothstep(0.1, 0.5, inner) + (mix(bit, splint, wood) - 0.5) * mix(0.55, 0.9, wood) * smoothstep(0.2, 0.7, inner)));
	// 틈에서 새는 금빛: 확 솟는 순간만, 밑에서
	float leak = smoothstep(0.45, 0.95, inner) * smoothstep(0.0, 0.03, own) * exp(-max(own - 0.07, 0.0) * 14.0) * smoothstep(0.3, 0.6, load);
	c = mix(c, spark.rgb, 0.65 * leak);
	return vec4(c * a, a);
}

void fragment() {
	float n = texture(noise_tex, px / 95.0 + seed).r;
	float after = max(fallen(own) - down_time - rolling * TOPPLE, 0.0);
	vec3 here = ground(px);  // 이 자리 바닥 (한 번만 잰다)
	vec4 o = vec4(0.0);
	if (stone > 0.0 && own > 0.0) {
		o = shard(n, here) * (1.0 - smoothstep(0.02, 0.2, after));
	} else if (rolling > 0.0 && own > 0.0) {
		if (kind < 1.5) {
			o = torn(n, here) * (kind < 0.5 ? 1.0 - smoothstep(0.0, 0.14, after) : 1.0);
		} else if (mark < 0.0) {
			o = hollow(n) * (1.0 - smoothstep(0.0, 0.2, after));
		} else {  // 윗면: 그 자리 바닥 그림 그대로. 높이 들린 안쪽 끝은 빛을, 바깥으로 기운 끝은 그늘을 받는다
			float y = dot(here, LUMA);
			vec3 c = here * mix(1.0, mix(1.45, 1.12, smoothstep(0.06, 0.4, y)) * mix(0.72, 1.2, smoothstep(0.42, 0.95, high)), rise);
			c += timber.rgb * 0.3 * (0.5 + n) * wood * rise * (1.0 - smoothstep(0.04, 0.16, y)) * smoothstep(0.3, 0.9, high);  // 밤의 배: 들린 판이 빛을 받는다
			float chip = texture(noise_tex, px / 34.0 + seed * 2.0).r;
			c = mix(c, here * 0.35, 0.8 * rise * (1.0 - smoothstep(0.02, 0.05, inner)) * smoothstep(0.4, 0.55, chip));  // 이 빠진 가장자리
			float a = smoothstep(0.0, 0.2, max(rise, step(0.0, fallen(own)))) * (1.0 - smoothstep(0.02, 0.12, after));
			o = vec4(c * a, a);
		}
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
			c = mix(c, top * 1.12, edge);
			c = mix(c, pit.rgb, smoothstep(0.7, 0.92, inner + (n - 0.5) * 0.3) * 0.9);
			float a = step(2.0, wall) * (1.0 - smoothstep(0.9, 1.0, inner + (n - 0.5) * 0.2));
			o = vec4(c * a, a);
		} else {  // 윗면: 들린 바닥 그대로. 어두운 바닥에서는 더 밝혀 둘레와 갈라진다
			vec3 c = here;
			float lit = mix(1.6, 1.22, smoothstep(0.12, 0.45, dot(c, LUMA)));
			c *= mix(1.0, lit * mix(0.85, 1.0, smoothstep(0.45, 0.9, high)), rise);
			c = mix(pit.rgb, c, max(smoothstep(0.012, 0.03, inner), after * 8.0));
			float a = smoothstep(0.0, 0.2, max(rise, step(0.0, fallen(own)))) * (1.0 - smoothstep(0.02, 0.25, after));  // 꽂힌 뒤엔 제 바닥으로 스며든다
			o = vec4(c * a, a);
		}
	}
	float dim = smoothstep(0.04, 0.4, dot(here, LUMA));
	if (stone <= 0.0 && rolling <= 0.0 && kind < 1.5) o.rgb *= mix(0.66, 1.0, dim);  // 어두운 바닥에서 흙벽만 환하면 오려 붙인 것처럼 뜬다 (33)
	if (stone <= 0.0 && rolling <= 0.0 && own > 0.0 && kind > 0.5) {  // 짝패: 솟는 순간 판의 깨진 가장자리마다 옅은 노란빛이 한 번 스치고 꺼진다 (혼자 솟는 완성과 갈린다, 33)
		float rim = kind < 1.5 ? 1.0 - smoothstep(4.0, 12.0 + 8.0 * n, inner * wall) : 1.0 - smoothstep(0.03, 0.12 + 0.06 * n, inner);
		float lit = rim * smoothstep(0.0, 0.03, own) * exp(-max(own - 0.08, 0.0) * 9.0) * smoothstep(0.1, 0.5, rise);
		lit *= 0.25 + 0.75 * smoothstep(0.36, 0.6, texture(noise_tex, px / 420.0 - seed).r);  // 마른 붓처럼 끊긴 빛: 고른 테두리는 단추 테로 보인다
		o.rgb = mix(o.rgb, spark.rgb * o.a, 0.9 * lit);
	}
	if (stone > 0.0) {  // 솟는 바위도 그 자리 바닥의 어둠을 받는다 (안 받으면 떠 보인다). 치솟는 순간만 깨진 면이 환했다가 식는다 (33)
		float fresh = 1.0 - smoothstep(0.05, 0.2, own);
		o.rgb *= mix(0.85, 1.0, dim) * (1.0 + 0.4 * fresh);
		o.rgb += lip.rgb * o.a * 0.05 * fresh;
	}
	COLOR = o;
}
