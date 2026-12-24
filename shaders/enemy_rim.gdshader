shader_type canvas_item;
// 적 가독성: 몸 둘레 망령 빛 테두리 + 몸 밝기·대비 올리기 + 군대 색 물들이기.
// 테두리는 주변 8점의 알파로 찾는다 (반복문 없음 → 모바일에서 가볍다). 시트의 지금 칸 밖은 읽지 않는다.
// 수치는 EnemyData(rim_color·rim_width·body_lift·body_contrast·army_tint)에서 온다.
// 망령 (EnemyData 망령 묶음): ghost_color 알파가 0보다 크면 테두리가 그 색으로 일렁이고, 몸이 조금 비치며,
// 발쪽(칸 아래 ghost_fade 비율)이 그 색으로 물들며 사라진다. 사람 모습으로 구운 군대를 망령으로 보이게.

uniform vec4 rim_color : source_color = vec4(0.4, 0.6, 1.0, 0.9);
// 테두리 두께 (텍스처 픽셀).
uniform float rim_width = 2.0;
// 몸 밝기 더하기, 대비 배율, 군대 색 섞는 비율.
uniform float body_lift = 0.0;
uniform float body_contrast = 1.0;
uniform vec4 army_tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
// 구운 시트 한 칸 크기(px). 이웃 칸(다른 프레임)의 알파를 읽지 않도록 지금 칸 안에서만 본다. 0이면 제한 없음.
uniform float cell_px = 0.0;
// 격자 시트면 지금 칸 밖(이웃 프레임)을 읽지 않게 UV로 칸을 막는다. 빽빽하게 담은 시트(SpriteSheetSet.packed_regions)는 조각 둘레가
// 비어 있어(pack_sheets.gd 여유) 막을 필요가 없고 UV 격자도 없다 → false.
uniform bool grid_cells = true;
uniform vec4 ghost_color : source_color = vec4(0.0);
// 망령 몸 불투명도 (1 = 안 비침), 칸 아래에서 사라지는 비율.
uniform float ghost_body_alpha = 1.0;
uniform float ghost_fade = 0.1;
// 몸 비침 배율 (BossInk.see: 기본 0 = 불투명, 떠다니는 귀신형만 EnemyData.see_through). 셰이더 기본도 0 — 다른 길로 만든 재질도 불투명.
uniform float see_mult = 0.0;
// 망령 테두리에 망령 색을 섞는 비율 (1이면 예전처럼 망령 색만).
uniform float ghost_rim_mix = 1.0;
// 테두리 바깥 옅은 번짐 진하기 (0이면 없음).
uniform float halo_alpha = 0.0;
// 우두머리·중간 우두머리 먹 테두리 (BossInkData, 3D enemy_live와 같은 값): 몸 바로 바깥 두께(텍스처 px)·진하기·먹색.
// 0이면 없음 (일반 적). 망령 빛 테두리는 이 먹 테두리 바깥으로 밀린다.
// 몸 채도 배율 (BossInk 대비색: 우두머리·중간 우두머리만 1보다 크다).
uniform float body_sat = 1.0;
uniform float ink_outline_px = 0.0;
uniform float ink_outline_alpha = 0.0;
uniform vec4 ink_outline_color : source_color = vec4(0.07, 0.06, 0.07, 1.0);
#include "res://shaders/enemy_tone.gdshaderinc"
// 피격 번쩍임 (적마다 다름 → 적마다 재질 복제에 EnemySprite가 매 프레임 넣는다). 0이면 원래 색, 1이면 번쩍임 색.
// 적마다 다른 값은 인스턴스별 shader 변수로 넘기지 않는다: S20(Adreno 650, GLES 3.2)에서 일부 적이 flash_color를
// 엉뚱하게(순파랑) 읽었다. 재질을 적마다 복제하면 그리기 묶음이 깨진다 (22명에서 호출 +30). 그래서 modulate 알파에 실어 vertex가 푼다.
varying float flash_v;
varying float strike_v;
varying float strike_on;
// 치기 직전 호박빛 (12-25, 세 난이도 같은 색): 처음엔 몸 전체가 튀고 (strike_v), 그 뒤엔 실루엣에 붙은 테만 남는다 (strike_on).
// 맞은 번쩍(몸 전체가 흰빛)과 색으로도, 모양으로도 갈린다. 테는 졸병 1.5배, 먹 테두리가 있는 큰 적은 그 테두리만 물든다 (번지지 않게).
uniform vec4 strike_color : source_color = vec4(1.0, 0.72, 0.2, 1.0);
// 맞은 순간 몸을 덮는 색 (기본 흰색)과 테두리 색 (알파 0이면 테두리는 그대로). HitReactionData.hit_flash_style.
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 flash_rim : source_color = vec4(0.0, 0.0, 0.0, 0.0);
// 칙칙함 고치기 (12-09 Codex 검토 2·5번, EnemyData.color_fix): 0이면 예전 그대로.
// color_fix 1: 군대 색을 곱한 뒤 원래 밝기로 되돌린다 (곱하기로 어두워지지 않게), 섞는 양은 반 (밝기 지킨 파랑이 신라 따뜻한 몸을 잿빛으로, Codex 12-09)
// + 그림자 쪽 따뜻한 채움 (Codex 2차 3%).
uniform float color_fix = 0.0;
uniform float warm_fill = 0.03;
// 1이면 테두리가 일렁이지 않고 망령 색도 섞지 않는 깨끗한 띠 (정예 색 테두리).
uniform float rim_clean = 0.0;
// 1이면 바깥 옅은 빛이 숨 쉬듯 일렁인다 (우두머리 등급, TierLookData).
uniform float halo_pulse = 0.0;

// 노드 modulate (피격 번쩍임 등). fragment의 COLOR는 텍스처가 이미 곱해져 있을 수 있어 vertex에서 따로 받는다.
varying vec4 node_color;
// 칸 안 자리 (스프라이트 로컬 px, 칸 가운데가 0: AnimatedSprite2D centered, 자리 옮김은 노드 position으로 한다).
// 시트 안 칸 위치와 상관없이 같은 값이라 빈 여백을 빼고 빽빽하게 담은 시트에서도 같다 (끊김 12-04).
varying vec2 cell_v;

void vertex() {
	cell_v = VERTEX;
	node_color = COLOR;
	float fl = step(1.5, COLOR.a);  // 번쩍임은 modulate 알파에 실어 온다 (2 + 양, EnemySprite.FLASH_BASE). 그 동안 알파는 1.
	flash_v = fl * (1.0 - step(3.5, COLOR.a)) * clamp(COLOR.a - 2.0, 0.0, 1.0);
	strike_on = step(3.5, COLOR.a);
	strike_v = clamp(COLOR.a - 4.0, 0.0, 1.0);  // 치기 직전 빛은 4 + 양 (EnemySprite.STRIKE_BASE)
	node_color = vec4(COLOR.rgb, mix(COLOR.a, 1.0, fl));
}

// lo~hi 칸 안이면 1, 밖이면 0 (이웃 프레임을 읽지 않음). TEXTURE는 함수에 넘기지 않는다 (gl_compatibility).
float in_cell(vec2 uv, vec2 lo, vec2 hi) {
	return step(lo.x, uv.x) * step(lo.y, uv.y) * (1.0 - step(hi.x, uv.x)) * (1.0 - step(hi.y, uv.y));
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 lo = vec2(0.0);
	vec2 hi = vec2(1.0);
	if (cell_px > 0.0 && grid_cells) {
		// 큰 칸 동작(쓰러짐·죽음)은 시트 높이 / 8방향이 칸 크기 (SpriteSheetSet.cell_size와 같게)
		vec2 cell = TEXTURE_PIXEL_SIZE * max(cell_px, 1.0 / (TEXTURE_PIXEL_SIZE.y * 8.0));
		lo = floor(UV / cell) * cell;
		hi = lo + cell;
	}
	// 우두머리 먹 테두리: 몸 바깥 ink_outline_px 안 (8점). 일반 적은 0이라 건너뛴다 (재질 값이라 모두 같은 갈래).
	// 폭은 폭·진하기 둘 다 0보다 클 때만 (끄면 망령 테두리 자리가 예전 그대로, Codex 34411b53).
	float ink_px = (ink_outline_alpha > 0.0 && ink_outline_px > 0.0) ? ink_outline_px : 0.0;
	float ink_band = 0.0;
	if (ink_px > 0.0) {
		vec2 k = TEXTURE_PIXEL_SIZE * ink_px;
		vec2 k1 = UV + vec2(k.x, 0.0);
		vec2 k2 = UV - vec2(k.x, 0.0);
		vec2 k3 = UV + vec2(0.0, k.y);
		vec2 k4 = UV - vec2(0.0, k.y);
		vec2 k5 = UV + k * 0.7071;
		vec2 k6 = UV - k * 0.7071;
		vec2 k7 = UV + vec2(k.x, -k.y) * 0.7071;
		vec2 k8 = UV + vec2(-k.x, k.y) * 0.7071;
		float kn = texture(TEXTURE, k1).a * in_cell(k1, lo, hi) + texture(TEXTURE, k2).a * in_cell(k2, lo, hi)
			+ texture(TEXTURE, k3).a * in_cell(k3, lo, hi) + texture(TEXTURE, k4).a * in_cell(k4, lo, hi)
			+ texture(TEXTURE, k5).a * in_cell(k5, lo, hi) + texture(TEXTURE, k6).a * in_cell(k6, lo, hi)
			+ texture(TEXTURE, k7).a * in_cell(k7, lo, hi) + texture(TEXTURE, k8).a * in_cell(k8, lo, hi);
		ink_band = clamp(kn * 0.5, 0.0, 1.0) * (1.0 - tex.a) * ink_outline_alpha;
	}
	vec2 o = TEXTURE_PIXEL_SIZE * (rim_width * mix(1.0, 1.5, strike_on) + ink_px);  // 망령 빛 테두리는 먹 테두리 바깥
	vec2 p1 = UV + vec2(o.x, 0.0);
	vec2 p2 = UV - vec2(o.x, 0.0);
	vec2 p3 = UV + vec2(0.0, o.y);
	vec2 p4 = UV - vec2(0.0, o.y);
	vec2 p5 = UV + o;
	vec2 p6 = UV - o;
	vec2 p7 = UV + vec2(o.x, -o.y);
	vec2 p8 = UV + vec2(-o.x, o.y);
	float n = texture(TEXTURE, p1).a * in_cell(p1, lo, hi) + texture(TEXTURE, p2).a * in_cell(p2, lo, hi)
		+ texture(TEXTURE, p3).a * in_cell(p3, lo, hi) + texture(TEXTURE, p4).a * in_cell(p4, lo, hi)
		+ texture(TEXTURE, p5).a * in_cell(p5, lo, hi) + texture(TEXTURE, p6).a * in_cell(p6, lo, hi)
		+ texture(TEXTURE, p7).a * in_cell(p7, lo, hi) + texture(TEXTURE, p8).a * in_cell(p8, lo, hi);
	float outside = (ink_px > 0.0 ? 1.0 - strike_on : 1.0) * clamp(n * mix(0.25, 0.5, strike_on), 0.0, 1.0) * (1.0 - tex.a);
	// 바깥 번짐 (두 배 거리 네 점): 어두운 바닥에서 몸이 떠 보이게 테두리 밖으로 옅은 빛.
	vec2 q1 = UV + vec2(o.x * 2.0, 0.0);
	vec2 q2 = UV - vec2(o.x * 2.0, 0.0);
	vec2 q3 = UV + vec2(0.0, o.y * 2.0);
	vec2 q4 = UV - vec2(0.0, o.y * 2.0);
	float far = texture(TEXTURE, q1).a * in_cell(q1, lo, hi) + texture(TEXTURE, q2).a * in_cell(q2, lo, hi)
		+ texture(TEXTURE, q3).a * in_cell(q3, lo, hi) + texture(TEXTURE, q4).a * in_cell(q4, lo, hi);
	float halo = clamp(far * 0.5, 0.0, 1.0) * (1.0 - tex.a) * (1.0 - outside) * halo_alpha * (1.0 - strike_on)
		* mix(1.0, 0.55 + 0.45 * sin(TIME * 3.0), halo_pulse);
	vec3 body = tone_on ? enemy_tone(tex.rgb, tex.rgb, tex.a) : tex.rgb;  // 무대 색 맞추기 (EnemyToneData)
	body = (body - 0.5) * body_contrast + 0.5 + body_lift;
	if (body_sat != 1.0) {  // 우두머리 대비: 채도 (일반 적 1 → 건너뜀, 재질 값 갈래라 모든 화소가 같은 길)
		body = mix(vec3(dot(body, vec3(0.299, 0.587, 0.114))), body, body_sat);
	}
	// 붉은 갑옷은 군대색(정예 파랑)을 곱하지 않는다: 곱하면 빨강이 자홍으로 보인다 (12-09 사용자: 빨강은 빨강, 보라·다홍 안 됨).
	// 붉은 정도 = (R - 큰 G·B) / R: 붉은 갑옷 0.65~0.75, 살갗 ~0.25·가죽 ~0.33은 그대로 군대색을 받는다 (독립 검토 12-09).
	float red_keep = smoothstep(0.45, 0.6, (body.r - max(body.g, body.b)) / max(body.r, 0.02));
	vec3 tinted = body * army_tint.rgb * 1.25;
	float lb = dot(body, vec3(0.299, 0.587, 0.114));
	vec3 kept = tinted * (lb / max(dot(tinted, vec3(0.299, 0.587, 0.114)), 0.02));  // 색만 바꾸고 밝기는 그대로
	body = mix(body, mix(tinted, kept, color_fix), tint_mix * (1.0 - red_keep) * (1.0 - 0.5 * color_fix));
	body += vec3(1.0, 0.82, 0.6) * warm_fill * color_fix * (1.0 - smoothstep(0.08, 0.45, lb));  // 그림자 검은 구멍 없게
	body = mix(body, flash_color.rgb, clamp(flash_v, 0.0, 1.0));
	body = mix(body, strike_color.rgb * (0.75 + 0.9 * dot(body, vec3(0.299, 0.587, 0.114))), strike_v * 0.85);
	body = mix(body, hit_color.rgb, hit_spot_amount(cell_v));  // 맞은 데만 번쩍 (BossHitSpot)
	float g = ghost_color.a;
	// 칸 안 세로 위치 (0 위, 1 아래): 칸 크기(cell_px)가 있으면 칸 안 자리로 바로 (칸 가운데가 0; 큰 칸 동작도 몸은 가운데 cell_px), 없으면 그림 전체 기준.
	float y = clamp(cell_px > 0.0 ? (cell_v.y + cell_px * 0.5) / cell_px : (UV.y - lo.y) / max(hi.y - lo.y, 1e-5), 0.0, 1.0);
	float foot = smoothstep(1.0 - ghost_fade - 0.12, 1.0, y) * g;  // 발쪽일수록 1
	body = mix(body, ghost_color.rgb * 1.2, foot * 0.6);
	float a = tex.a * mix(1.0, ghost_body_alpha, g * see_mult) * (1.0 - foot * 0.5 * see_mult);  // 비침만 see_mult배 (물듦은 그대로)
	vec4 col = vec4(clamp(body, 0.0, 1.0), a) * node_color;
	float wave = 0.7 + 0.3 * sin(TIME * 5.0 + cell_v.y * 0.0469 + cell_v.x * 0.026);  // 일렁이는 테두리: 칸 기준 (시트 1280×960일 때 UV 곱과 같은 간격, 프레임이 바뀌어도 무늬가 튀지 않게)
	// 망령이면 테두리 색을 망령 색 쪽으로 반쯤 섞고 일렁이게 (진하기는 rim_color 그대로 → 어두운 바닥에서도 보인다)
	vec3 rim_rgb = mix(rim_color.rgb, ghost_color.rgb, g * ghost_rim_mix * (1.0 - rim_clean));
	float rim_a = rim_color.a * mix(1.0, wave, g * (1.0 - rim_clean));
	float fr = clamp(flash_v, 0.0, 1.0) * flash_rim.a;  // 맞은 순간 테두리 (먹 실루엣 + 인주색 테두리 안)
	rim_rgb = mix(mix(rim_rgb, flash_rim.rgb, fr), min(strike_color.rgb * 1.12, vec3(1.0)), strike_on);
	fr = max(fr, strike_on);
	rim_a = max(rim_a, fr);
	vec4 rim = vec4(rim_rgb, max(rim_a * outside, rim_color.a * halo) * node_color.a);
	// 먹 테두리가 망령 빛 위 (몸에 붙은 쪽), 맞은 순간엔 번쩍임 테두리 색을 따른다.
	vec3 ink_rgb = mix(ink_outline_color.rgb, mix(flash_rim.rgb, strike_color.rgb, strike_on), fr);
	float ib = ink_band * node_color.a;
	rim = vec4(mix(rim.rgb, ink_rgb, ib / max(max(rim.a, ib), 1e-4)), max(rim.a, ib));
	// 호박 테 바깥에 먹선 한 겹: 밝은 종이·모래 바닥에서도 테가 묻히지 않게 (먹 테두리가 있는 큰 적은 이미 또렷하다).
	float edge_ink = (ink_px > 0.0 ? 0.0 : strike_on) * clamp(far * 1.5, 0.0, 1.0) * (1.0 - tex.a) * (1.0 - outside * 0.6) * 0.9;
	rim = vec4(mix(rim.rgb, vec3(0.1, 0.06, 0.03), edge_ink / max(max(rim.a, edge_ink), 1e-4)), max(rim.a, edge_ink));
	// 몸 위에 테두리를 깔고 (몸이 있는 곳은 몸이 이긴다)
	COLOR = mix(rim, col, a);
	COLOR.a = max(col.a, rim.a);
}
