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
varying float flash_v;  // vertex()에서 쓰기 전에 선언 (뒤에 두면 'Unknown identifier' 컴파일 실패)

void vertex() {
	v_mod = COLOR;
	float fl = step(1.5, COLOR.a);  // 번쩍임은 modulate 알파에 실어 온다 (2 + 양, EnemySprite.FLASH_BASE). 그 동안 알파는 1.
	flash_v = fl * clamp(COLOR.a - 2.0, 0.0, 1.0);
	v_mod = vec4(COLOR.rgb, mix(COLOR.a, 1.0, fl));
}

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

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
// 무대 색 맞추기 (12-14 묵포공: 원래 Meshy 색이 먹 그림 무대와 따로 놀아서). tone_on이 꺼져 있으면 예전 그대로.
// 채도 배율 → 붉은 천(붉은 정도로 가림)·따뜻한 털 색 바꾸기 → 어두운 곳을 먹(그림자색)으로 → 밝기 더하기. 텍스처 원본은 그대로.
uniform bool tone_on = false;
uniform float tone_sat = 1.0;
uniform vec4 tone_cloth : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform float tone_cloth_mix = 0.0;
uniform vec4 tone_warm : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform float tone_warm_mix = 0.0;
uniform vec4 tone_shadow_color : source_color = vec4(0.07, 0.07, 0.09, 1.0);
uniform float tone_shadow = 0.0;
uniform float tone_lift = 0.0;

// 표본 자리 p가 화면(0~1) 안이면 알파 a, 밖이면 0. TEXTURE는 함수에 넘기지 않는다 (gl_compatibility).
float a_in(vec2 p, float a) {
	return a * step(0.0, p.x) * step(0.0, p.y) * step(p.x, 1.0) * step(p.y, 1.0);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * texel_scale;
	vec4 src = texture(TEXTURE, UV);
	vec2 cell = UV / px;
	// 붓 굵기 흔들림
	float w = line_px * (0.7 + 0.6 * vnoise(cell * 0.15));
	float reach = 0.0;
	for (int i = 0; i < 12; i++) {
		float ang = float(i) * 0.5236;
		vec2 o = vec2(cos(ang), sin(ang)) * w * px;
		reach = max(reach, texture(TEXTURE, UV + o).a);
	}
	float outer = clamp(reach - src.a, 0.0, 1.0);
	// 안쪽 먹선: 밝기 소벨
	float tl = lum(texture(TEXTURE, UV + vec2(-px.x, -px.y)).rgb);
	float t = lum(texture(TEXTURE, UV + vec2(0.0, -px.y)).rgb);
	float tr = lum(texture(TEXTURE, UV + vec2(px.x, -px.y)).rgb);
	float l = lum(texture(TEXTURE, UV + vec2(-px.x, 0.0)).rgb);
	float r = lum(texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb);
	float bl = lum(texture(TEXTURE, UV + vec2(-px.x, px.y)).rgb);
	float b = lum(texture(TEXTURE, UV + vec2(0.0, px.y)).rgb);
	float br = lum(texture(TEXTURE, UV + vec2(px.x, px.y)).rgb);
	float gx = (tr + 2.0 * r + br) - (tl + 2.0 * l + bl);
	float gy = (bl + 2.0 * b + br) - (tl + 2.0 * t + tr);
	float edge = smoothstep(0.25, 0.6, length(vec2(gx, gy))) * inner_line * src.a;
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
	if (tone_on) {  // 무대 색 맞추기 (재질 값 갈래라 모든 화소가 같은 길)
		float cloth = smoothstep(0.45, 0.6, (src.r - max(src.g, src.b)) / max(src.r, 0.02)) * src.a;
		float warm = clamp((src.r - src.b) * 2.5, 0.0, 1.0) * (1.0 - cloth);
		float bl = lum(body);
		body = mix(vec3(bl), body, tone_sat);
		body = mix(body, tone_warm.rgb * (bl / max(lum(tone_warm.rgb), 0.05)), warm * tone_warm_mix);
		body = mix(body, tone_cloth.rgb * (0.55 + bl * 0.9), cloth * tone_cloth_mix);
		body = mix(body, tone_shadow_color.rgb, tone_shadow * (1.0 - smoothstep(0.18, 0.55, bl)));
		body = clamp(body + tone_lift, 0.0, 1.0);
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
	if (ink_px > 0.0) {  // 우두머리 먹 테두리: 바깥 먹선 바로 바깥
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
	vec2 ro = px * (rim_width + line_px + ink_px);
	vec2 rx = vec2(ro.x, 0.0);
	vec2 ry = vec2(0.0, ro.y);
	vec2 rd = vec2(ro.x, -ro.y);
	float rn = a_in(UV + rx, texture(TEXTURE, UV + rx).a) + a_in(UV - rx, texture(TEXTURE, UV - rx).a)
		+ a_in(UV + ry, texture(TEXTURE, UV + ry).a) + a_in(UV - ry, texture(TEXTURE, UV - ry).a)
		+ a_in(UV + ro, texture(TEXTURE, UV + ro).a) + a_in(UV - ro, texture(TEXTURE, UV - ro).a)
		+ a_in(UV + rd, texture(TEXTURE, UV + rd).a) + a_in(UV - rd, texture(TEXTURE, UV - rd).a);
	float outside = clamp(rn * 0.25, 0.0, 1.0) * (1.0 - inked.a);
	vec2 fx = rx * 2.0;
	vec2 fy = ry * 2.0;
	float far = a_in(UV + fx, texture(TEXTURE, UV + fx).a) + a_in(UV - fx, texture(TEXTURE, UV - fx).a)
		+ a_in(UV + fy, texture(TEXTURE, UV + fy).a) + a_in(UV - fy, texture(TEXTURE, UV - fy).a);
	float halo = clamp(far * 0.5, 0.0, 1.0) * (1.0 - inked.a) * (1.0 - outside) * halo_alpha;
	vec3 rbody = (inked.rgb - 0.5) * body_contrast + 0.5 + body_lift;
	if (body_sat != 1.0) {  // 우두머리 대비: 채도 (일반 적 1 → 건너뜀, 재질 값 갈래라 모든 화소가 같은 길)
		rbody = mix(vec3(dot(rbody, vec3(0.299, 0.587, 0.114))), rbody, body_sat);
	}
	// 붉은 갑옷은 군대색(정예 파랑)을 곱하지 않는다: 곱하면 빨강이 자홍으로 보인다 (12-09 사용자: 빨강은 빨강, 보라·다홍 안 됨).
	// 붉은 정도 = (R - 큰 G·B) / R: 붉은 갑옷 0.65~0.75, 살갗 ~0.25·가죽 ~0.33은 그대로 군대색을 받는다 (독립 검토 12-09).
	float red_keep = smoothstep(0.45, 0.6, (rbody.r - max(rbody.g, rbody.b)) / max(rbody.r, 0.02));
	rbody = mix(rbody, rbody * army_tint.rgb * 1.25, tint_mix * (1.0 - red_keep));
	rbody = mix(rbody, flash_color.rgb, clamp(flash_v, 0.0, 1.0));
	float g = ghost_color.a;
	float foot = smoothstep(1.0 - ghost_fade - 0.12, 1.0, UV.y) * g;
	rbody = mix(rbody, ghost_color.rgb * 1.2, foot * 0.6);
	float ra = inked.a * mix(1.0, ghost_body_alpha, g * see_mult) * (1.0 - foot * 0.5 * see_mult);  // 비침만 see_mult배 (물듦은 그대로)
	vec4 rcol = vec4(clamp(rbody, 0.0, 1.0), ra) * v_mod;
	float wave = 0.7 + 0.3 * sin(TIME * 5.0 + UV.y * 60.0 + UV.x * 25.0);
	vec3 rim_rgb = mix(rim_color.rgb, ghost_color.rgb, g * ghost_rim_mix);
	float rim_a = rim_color.a * mix(1.0, wave, g);
	float fr = clamp(flash_v, 0.0, 1.0) * flash_rim.a;
	rim_rgb = mix(rim_rgb, flash_rim.rgb, fr);
	rim_a = max(rim_a, fr);
	vec4 rim = vec4(rim_rgb, max(rim_a * outside, rim_color.a * halo) * v_mod.a);
	vec3 ink_rgb = mix(ink_outline_color.rgb, flash_rim.rgb, fr);
	float ib = ink_band * v_mod.a;
	rim = vec4(mix(rim.rgb, ink_rgb, ib / max(max(rim.a, ib), 1e-4)), max(rim.a, ib));
	COLOR = mix(rim, rcol, ra);
	COLOR.a = max(rcol.a, rim.a);
}
