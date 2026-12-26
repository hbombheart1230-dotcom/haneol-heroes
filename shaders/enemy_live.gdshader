shader_type canvas_item;
// 실시간 3D 적(보스) 그림: 3D 화면 텍스처에 수묵(ink_live.gdshader fragment와 같은 식, 그대로 옮김)을 입힌 뒤
// 그 위에 적 가독성 처리(enemy_rim.gdshader와 같은 식: 망령 빛 테두리·몸 밝기·군대 색·망령 발 사라짐·피격 번쩍임)를 얹는다.
// 테두리는 먹선 바깥에서 찾는다 (이웃 알파를 rim_width + line_px 거리에서). 한 칸짜리 텍스처라 칸 제한이 없다.
// TEXTURE는 함수에 넘기지 않는다 (gl_compatibility) → 모두 fragment 안에.
// 값은 Live3DHeroData.ink와 EnemyData(테두리·망령)에서 온다 (EnemySprite3D가 넣는다).

uniform vec4 ink : source_color = vec4(0.07, 0.07, 0.09, 1.0);
uniform vec4 paper : source_color = vec4(0.93, 0.89, 0.80, 1.0);
uniform float line_px = 2.6;
uniform float inner_line = 0.9;
uniform float color_keep = 0.55;
uniform float grain = 0.35;
// 0이면 원래 색 그대로 (먹선만), 1이면 3단 농담 담채 전부. 영웅처럼 무늬가 세밀한 모델은 낮춘다.
uniform float wash_amount = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

varying vec4 v_mod;
varying vec2 hs_local;  // 맞은 데만 번쩍 (BossHitSpot): 스프라이트 안 자리
varying float strike_v;
varying float strike_on;
varying float flash_v;  // vertex()에서 쓰기 전에 선언 (뒤에 두면 'Unknown identifier' 컴파일 실패)

void vertex() {
	v_mod = COLOR;
	hs_local = VERTEX;
	float fl = step(1.5, COLOR.a);  // 번쩍임은 modulate 알파에 실어 온다 (2 + 양, EnemySprite.FLASH_BASE). 그 동안 알파는 1.
	flash_v = fl * (1.0 - step(3.5, COLOR.a)) * clamp(COLOR.a - 2.0, 0.0, 1.0);
	strike_on = step(3.5, COLOR.a);
	strike_v = clamp(COLOR.a - 4.0, 0.0, 1.0);  // 치기 직전 빛은 4 + 양 (EnemySprite.STRIKE_BASE)
	v_mod = vec4(COLOR.rgb, mix(COLOR.a, 1.0, fl));
}

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// 치기 직전 호박빛 (12-25, 세 난이도 같은 색): 처음엔 몸 전체가 튀고 (strike_v), 그 뒤엔 실루엣에 붙은 테만 남는다 (strike_on).
// 맞은 번쩍(몸 전체가 흰빛)과 색으로도, 모양으로도 갈린다. 테는 졸병 1.5배, 먹 테두리가 있는 큰 적은 그 테두리만 물든다 (번지지 않게).
uniform vec4 strike_color : source_color = vec4(1.0, 0.72, 0.2, 1.0);
uniform vec4 rim_color : source_color = vec4(0.4, 0.6, 1.0, 0.9);
uniform float rim_width = 2.0;
uniform float body_lift = 0.0;
uniform float body_contrast = 1.0;
uniform vec4 army_tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
uniform vec4 ghost_color : source_color = vec4(0.0);
uniform float ghost_body_alpha = 1.0;
uniform float ghost_fade = 0.1;
// 몸 비침 배율 (BossInk.see: 기본 0 = 불투명, 떠다니는 귀신형만 EnemyData.see_through). 셰이더 기본도 0 — 다른 길로 만든 재질도 불투명.
uniform float see_mult = 0.0;
uniform float ghost_rim_mix = 1.0;
uniform float halo_alpha = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 flash_rim : source_color = vec4(0.0, 0.0, 0.0, 0.0);
// 3D 화면을 몇 배 해상도로 그렸나 (Live3DHeroData.render_scale): 먹선·테두리·잡음 크기를 화면 기준으로 같게.
uniform float texel_scale = 1.0;
// 우두머리 먹 테두리 (BossInkData, enemy_rim.gdshader와 같은 값·같은 식): 바깥 먹선 바깥 두께(구운 칸 px)·진하기·먹색. 0이면 없음.
// 몸 채도 배율 (BossInk 대비색: 우두머리·중간 우두머리만 1보다 크다).
uniform float body_sat = 1.0;
uniform float ink_outline_px = 0.0;
uniform float ink_outline_alpha = 0.0;
uniform vec4 ink_outline_color : source_color = vec4(0.07, 0.06, 0.07, 1.0);
// 광폭 불빛 (12-22 사용자 '광폭 후에 원소색', FrenzyElementData.body_glow): 발치와 몸 가장자리에서 올라오는 원소 빛.
// 알파 = 세기 (0 = 없음, 이 갈래를 건너뜀), glow_from = 빛이 시작되는 높이 (UV.y, 0 머리 ~ 1 발). 얼굴·가슴 원래 색은 남는다.
uniform vec4 glow_color : source_color = vec4(0.0);
uniform float glow_from = 0.45;
// 광폭 몸빛 (FrenzyBodyLight): x = 윤곽 빛, y = 어두운 골의 불씨 (둘 다 0이면 건너뜀), z = 켜지는 순간의 번짐. fz_px = 빛이 드는 깊이 (구운 칸 px).
uniform vec3 fz_light = vec3(0.0);
uniform float fz_px = 5.0;
uniform vec4 fz_main : source_color = vec4(1.0);
uniform vec4 fz_core : source_color = vec4(1.0);
// 얼음에 빠짐 (PilsalIceSink, 모용희 기꺾 12-23): 이 높이(UV.y) 아래는 물속이라 안 그린다. 1보다 크면 없음.
uniform float water_uv = 2.0;
// 땅에 박힘 (DeepSealFx): 1이면 잘리는 선이 곧은 물 높이가 아니라 고르지 않은 흙 가장자리이고, 끝으로 갈수록 구덩이 어둠에 잠긴다. 0 = 물 그대로.
uniform float soil_cut = 0.0;
uniform vec4 soil_dark : source_color = vec4(0.045, 0.027, 0.017, 1.0);
#include "res://shaders/enemy_tone.gdshaderinc"

// 표본 자리 p가 화면(0~1) 안이면 알파 a, 밖이면 0. TEXTURE는 함수에 넘기지 않는다 (gl_compatibility).
float a_in(vec2 p, float a) {
	return a * step(0.0, p.x) * step(0.0, p.y) * step(p.x, 1.0) * step(p.y, 1.0);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * texel_scale;
	vec4 src = texture(TEXTURE, UV);
	// 꽉 찬 몸 안(알파 정확히 1)은 바깥 먹선·테두리·먼 테두리가 식으로 0이다 (outer = reach - 1 ≤ 0, 나머지는 모두 (1 - inked.a) = 0이 곱해진다):
	// 그 읽기를 건너뛴다. 결과는 같다 — S20에서 큰 대장은 몸 안 화소가 절반쯤이라 읽기 수가 반 가까이 준다 (12-26).
	bool solid = src.a >= 1.0;
	vec2 cell = UV / px;
	// 붓 굵기 흔들림
	float w = line_px * (0.7 + 0.6 * vnoise(cell * 0.15));
	float reach = 0.0;
	if (!solid) {
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * 0.5236;
			vec2 o = vec2(cos(ang), sin(ang)) * w * px;
			reach = max(reach, textureLod(TEXTURE, UV + o, 0.0).a);
		}
	}
	float outer = clamp(reach - src.a, 0.0, 1.0);
	// 안쪽 먹선: 밝기 소벨
	float edge = 0.0;
	if (src.a > 0.0) {  // 빈 화소는 edge가 src.a = 0을 곱해 0이다
		float tl = lum(textureLod(TEXTURE, UV + vec2(-px.x, -px.y), 0.0).rgb);
		float t = lum(textureLod(TEXTURE, UV + vec2(0.0, -px.y), 0.0).rgb);
		float tr = lum(textureLod(TEXTURE, UV + vec2(px.x, -px.y), 0.0).rgb);
		float l = lum(textureLod(TEXTURE, UV + vec2(-px.x, 0.0), 0.0).rgb);
		float r = lum(textureLod(TEXTURE, UV + vec2(px.x, 0.0), 0.0).rgb);
		float bl = lum(textureLod(TEXTURE, UV + vec2(-px.x, px.y), 0.0).rgb);
		float b = lum(textureLod(TEXTURE, UV + vec2(0.0, px.y), 0.0).rgb);
		float br = lum(textureLod(TEXTURE, UV + vec2(px.x, px.y), 0.0).rgb);
		float gx = (tr + 2.0 * r + br) - (tl + 2.0 * l + bl);
		float gy = (bl + 2.0 * b + br) - (tl + 2.0 * t + tr);
		edge = smoothstep(0.25, 0.6, length(vec2(gx, gy))) * inner_line * src.a;
	}
	// 담채: 3단 농담, 경계는 잡음으로 번지게 (먹이 종이에 스민 느낌)
	float n = vnoise(cell * 0.07) - 0.5;
	float L = lum(src.rgb) + n * grain * 0.3;
	float band = mix(0.22, 0.55, smoothstep(0.30, 0.40, L));
	band = mix(band, 0.9, smoothstep(0.58, 0.70, L));
	vec3 wash = mix(ink.rgb, paper.rgb, band);
	vec3 tint = mix(vec3(lum(src.rgb)), src.rgb, 0.75);
	vec3 body = mix(wash, wash * (tint / max(lum(tint), 0.05)), color_keep);
	body = clamp(body, 0.0, 1.0);
	body = mix(src.rgb, body, wash_amount);
	if (tone_on) {  // 무대 색 맞추기 (EnemyToneData)
		body = enemy_tone(body, src.rgb, src.a);
	}
	vec3 col = mix(body, ink.rgb, max(edge, 0.0));
	// 바깥 먹선은 마른 붓처럼 끝이 갈라진다
	float dry = step(0.25, vnoise(cell * 0.35 + 7.0));
	float line_a = outer * mix(0.55, 1.0, dry);
	vec3 out_col = mix(ink.rgb, col, src.a / max(src.a + line_a, 0.001));
	vec4 inked = vec4(out_col, clamp(src.a + line_a, 0.0, 1.0));
	// --- 적 테두리·망령 (enemy_rim.gdshader와 같은 식) ---
	// 테두리 표본은 3D 화면(0~1) 밖이면 0 (가장자리 픽셀을 늘려 읽어 몸이 칸 끝에 닿을 때 테두리가 잘못 서지 않게, Codex 34411b53).
	// 먹 테두리 폭은 폭·진하기 둘 다 0보다 클 때만 (끄면 망령 테두리 자리가 예전 그대로).
	float ink_px = (ink_outline_alpha > 0.0 && ink_outline_px > 0.0) ? ink_outline_px : 0.0;
	float ink_band = 0.0;
	if (ink_px > 0.0 && !solid) {  // 우두머리 먹 테두리 (몸 안은 (1 - inked.a) = 0): 바깥 먹선 바로 바깥
		vec2 k = px * (ink_px + line_px);
		vec2 k5 = k * 0.7071;
		vec2 k7 = vec2(k.x, -k.y) * 0.7071;
		float kn = a_in(UV + vec2(k.x, 0.0), texture(TEXTURE, UV + vec2(k.x, 0.0)).a)
			+ a_in(UV - vec2(k.x, 0.0), texture(TEXTURE, UV - vec2(k.x, 0.0)).a)
			+ a_in(UV + vec2(0.0, k.y), texture(TEXTURE, UV + vec2(0.0, k.y)).a)
			+ a_in(UV - vec2(0.0, k.y), texture(TEXTURE, UV - vec2(0.0, k.y)).a)
			+ a_in(UV + k5, texture(TEXTURE, UV + k5).a) + a_in(UV - k5, texture(TEXTURE, UV - k5).a)
			+ a_in(UV + k7, texture(TEXTURE, UV + k7).a) + a_in(UV - k7, texture(TEXTURE, UV - k7).a);
		ink_band = clamp(kn * 0.5, 0.0, 1.0) * (1.0 - inked.a) * ink_outline_alpha;
	}
	vec2 ro = px * (rim_width * mix(1.0, 1.5, strike_on) + line_px + ink_px);
	vec2 rx = vec2(ro.x, 0.0);
	vec2 ry = vec2(0.0, ro.y);
	vec2 rd = vec2(ro.x, -ro.y);
	float rn = 0.0;
	if (!solid || glow_color.a > 0.0) {  // 몸 안에서는 광폭 불빛(glow_color)만 rn을 쓴다
		rn = a_in(UV + rx, textureLod(TEXTURE, UV + rx, 0.0).a) + a_in(UV - rx, textureLod(TEXTURE, UV - rx, 0.0).a)
			+ a_in(UV + ry, textureLod(TEXTURE, UV + ry, 0.0).a) + a_in(UV - ry, textureLod(TEXTURE, UV - ry, 0.0).a)
			+ a_in(UV + ro, textureLod(TEXTURE, UV + ro, 0.0).a) + a_in(UV - ro, textureLod(TEXTURE, UV - ro, 0.0).a)
			+ a_in(UV + rd, textureLod(TEXTURE, UV + rd, 0.0).a) + a_in(UV - rd, textureLod(TEXTURE, UV - rd, 0.0).a);
	}
	float outside = (ink_px > 0.0 ? 1.0 - strike_on : 1.0) * clamp(rn * mix(0.25, 0.5, strike_on), 0.0, 1.0) * (1.0 - inked.a);
	vec2 fx = rx * 2.0;
	vec2 fy = ry * 2.0;
	float far = 0.0;
	if (!solid) {  // far는 halo·edge_ink에만 쓰이고 둘 다 (1 - inked.a)가 곱해진다
		far = a_in(UV + fx, textureLod(TEXTURE, UV + fx, 0.0).a) + a_in(UV - fx, textureLod(TEXTURE, UV - fx, 0.0).a)
			+ a_in(UV + fy, textureLod(TEXTURE, UV + fy, 0.0).a) + a_in(UV - fy, textureLod(TEXTURE, UV - fy, 0.0).a);
	}
	float halo = clamp(far * 0.5, 0.0, 1.0) * (1.0 - inked.a) * (1.0 - outside) * halo_alpha * (1.0 - strike_on);
	vec3 rbody = (inked.rgb - 0.5) * body_contrast + 0.5 + body_lift;
	if (body_sat != 1.0) {  // 우두머리 대비: 채도 (일반 적 1 → 건너뜀, 재질 값 갈래라 모든 화소가 같은 길)
		rbody = mix(vec3(dot(rbody, vec3(0.299, 0.587, 0.114))), rbody, body_sat);
	}
	// 붉은 갑옷은 군대색(정예 파랑)을 곱하지 않는다: 곱하면 빨강이 자홍으로 보인다 (12-09 사용자: 빨강은 빨강, 보라·다홍 안 됨).
	// 붉은 정도 = (R - 큰 G·B) / R: 붉은 갑옷 0.65~0.75, 살갗 ~0.25·가죽 ~0.33은 그대로 군대색을 받는다 (독립 검토 12-09).
	float red_keep = smoothstep(0.45, 0.6, (rbody.r - max(rbody.g, rbody.b)) / max(rbody.r, 0.02));
	rbody = mix(rbody, rbody * army_tint.rgb * 1.25, tint_mix * (1.0 - red_keep));
	if (glow_color.a > 0.0) {
		float low = smoothstep(glow_from, 0.95, UV.y);
		float side_in = clamp((1.0 - rn * 0.125) * 2.2, 0.0, 1.0) * mix(0.3, 1.0, smoothstep(0.1, 0.7, UV.y));
		float lick = 0.7 + 0.5 * vnoise(vec2(cell.x * 0.09, cell.y * 0.06 + TIME * 4.0));
		float amt = clamp((low * 0.6 + side_in * 0.9) * lick, 0.0, 1.0) * glow_color.a;
		rbody = mix(rbody, glow_color.rgb * (0.55 + 0.9 * lum(rbody)), amt);
	}
	float fz_edge = 0.0;  // 먹 테두리로 이어지는 혀
	if (fz_light.x + fz_light.y > 0.0) {
		vec2 fz = fz_light.xy * (1.0 - 0.75 * strike_on);  // 치기 직전 호박 테 동안은 물러난다 (꿀빛·주황 대장)
		float up = TIME * 5.0;
		float lick = vnoise(vec2(cell.x * 0.17, cell.y * 0.05 + up * 0.55)) * 0.65 + vnoise(vec2(cell.x * 0.41 + 9.0, cell.y * 0.11 + up)) * 0.35;
		lick = smoothstep(0.28, 0.72, lick);
		fz_edge = lick * min(fz.x, 1.0);
		if (src.a > 0.02) {
			float deep = fz_px * (0.45 + 1.25 * lick) * (1.0 + 1.2 * fz_light.z);  // 혀가 핥는 데만 깊이 든다
			float spin = vnoise(cell * 0.5) * 1.5708;  // 네 방향씩 두 겹 (읽기 8번): 방향을 붓결로 흩어 층계를 감춘다
			float near_in = 0.0;
			float far_in = 0.0;
			float around = 0.0;
			vec2 d = vec2(cos(spin), sin(spin)) * deep * px;
			for (int i = 0; i < 4; i++) {
				vec4 n1 = texture(TEXTURE, UV + d * 0.5);
				near_in += a_in(UV + d * 0.5, n1.a);
				around += lum(n1.rgb);
				vec2 o = (d + vec2(-d.y * px.x / px.y, d.x * px.y / px.x)) * 0.7071;  // 바깥 겹은 45도 엇갈려
				far_in += a_in(UV + o, texture(TEXTURE, UV + o).a);
				d = vec2(-d.y * px.x / px.y, d.x * px.y / px.x);  // 90도 (칸이 정사각이 아니어도)
			}
			// 윤곽에서만: 둘레가 다 몸이면 0 (면이 어느 쪽을 보든 가운데는 제 색)
			float line = clamp((1.0 - near_in * 0.25) * 2.0, 0.0, 1.0);
			float wash_in = clamp((1.0 - far_in * 0.25) * 2.0, 0.0, 1.0);
			float rim_l = (line * 0.75 + wash_in * wash_in * 0.45) * mix(0.35, 1.0, lick) * fz.x * (1.0 + 0.5 * fz_light.z);
			float dark = lum(src.rgb);
			float seam = smoothstep(0.03, 0.12, around * 0.25 - dark) * (1.0 - smoothstep(0.14, 0.32, dark)) * step(3.8, near_in);
			float gap_l = seam * lick * fz.y * (1.0 + 0.6 * fz_light.z);
			rim_l *= mix(0.32, 1.0, smoothstep(0.2, 0.5, far_in * 0.25));  // 칼·깃대·총 끝·발끝처럼 가는 데는 통째로 물들지 않게 옅게
			float a = clamp(max(rim_l, gap_l), 0.0, 0.88);
			vec3 hot = mix(fz_main.rgb, fz_core.rgb, smoothstep(0.7, 1.0, line) * lick * 0.75);  // 몸은 원소색, 밝은 속은 맨 가장자리만
			hot *= 0.9 + 0.4 * dark;  // 원래 명암이 비친다 (빛판이 되지 않게)
			rbody = rbody * (1.0 - 0.6 * a) + hot * a;
		}
	}
	rbody = mix(rbody, flash_color.rgb, clamp(flash_v, 0.0, 1.0));
	rbody = mix(rbody, strike_color.rgb * (0.75 + 0.9 * lum(rbody)), strike_v * 0.85);
	rbody = mix(rbody, hit_color.rgb, hit_spot_amount(hs_local));
	float g = ghost_color.a;
	float foot = smoothstep(1.0 - ghost_fade - 0.12, 1.0, UV.y) * g;
	rbody = mix(rbody, ghost_color.rgb * 1.2, foot * 0.6);
	float ra = inked.a * mix(1.0, ghost_body_alpha, g * see_mult) * (1.0 - foot * 0.5 * see_mult);  // 비침만 see_mult배 (물듦은 그대로)
	vec4 rcol = vec4(clamp(rbody, 0.0, 1.0), ra) * v_mod;
	float wave = 0.7 + 0.3 * sin(TIME * 5.0 + UV.y * 60.0 + UV.x * 25.0);
	vec3 rim_rgb = mix(rim_color.rgb, ghost_color.rgb, g * ghost_rim_mix);
	float rim_a = rim_color.a * mix(1.0, wave, g);
	float fr = clamp(flash_v, 0.0, 1.0) * flash_rim.a;
	rim_rgb = mix(mix(rim_rgb, flash_rim.rgb, fr), min(strike_color.rgb * 1.12, vec3(1.0)), strike_on);
	fr = max(fr, strike_on);
	rim_a = max(rim_a, fr);
	vec4 rim = vec4(rim_rgb, max(rim_a * outside, rim_color.a * halo) * v_mod.a);
	vec3 ink_rgb = mix(ink_outline_color.rgb, mix(flash_rim.rgb, strike_color.rgb, strike_on), fr);
	ink_rgb = mix(ink_rgb, fz_main.rgb * 0.7, fz_edge * 0.45 * (1.0 - fr));  // 광폭: 먹 테두리도 혀 자리만 달아오른다
	float ib = ink_band * v_mod.a;
	rim = vec4(mix(rim.rgb, ink_rgb, ib / max(max(rim.a, ib), 1e-4)), max(rim.a, ib));
	// 호박 테 바깥에 먹선 한 겹: 밝은 종이·모래 바닥에서도 테가 묻히지 않게 (먹 테두리가 있는 큰 적은 이미 또렷하다).
	float edge_ink = (ink_px > 0.0 ? 0.0 : strike_on) * clamp(far * 1.5, 0.0, 1.0) * (1.0 - inked.a) * (1.0 - outside) * 0.85;
	rim = vec4(mix(rim.rgb, vec3(0.1, 0.06, 0.03), edge_ink / max(max(rim.a, edge_ink), 1e-4)), max(rim.a, edge_ink));
	COLOR = mix(rim, rcol, ra);
	float whole = max(rcol.a, rim.a);
	if (soil_cut > 0.0) {
		float lump = (vnoise(vec2(cell.x * 0.055, 3.7)) - 0.3) * 0.085 + (vnoise(vec2(cell.x * 0.21, 9.1)) - 0.5) * 0.022;
		float up = water_uv - UV.y - lump * soil_cut;
		float deep = (1.0 - smoothstep(0.004, 0.085, up)) * soil_cut;  // 박힌 만큼씩
		COLOR.rgb = mix(COLOR.rgb, vec3(0.62, 0.36, 0.2) * lum(COLOR.rgb), min(deep * 3.0, 1.0));  // 먼저 흙빛으로: 노란 옷을 그냥 어둡게 하면 풀빛이 된다
		COLOR.rgb = mix(COLOR.rgb, soil_dark.rgb, deep);
		COLOR.a = whole * smoothstep(0.0, 0.012, up);
	} else {
		COLOR.a = whole * step(UV.y + (vnoise(cell * 0.12) - 0.5) * 0.02, water_uv);
	}
}
