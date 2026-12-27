class_name EnemyLook
extends RefCounted
## 적 스프라이트 잘 보이게 재질 (테두리·밝기·군대 색). EnemyData마다 하나만 만들어 같은 종류가 공유한다.

const SHADER := preload("res://shaders/enemy_rim.gdshader")

static var _cache: Dictionary = {}


## 그 자리에서 만든 적 자료 (파일이 아닌 사본: 적장 사냥의 대장·중장)의 재질을 버린다. 쓰는 몸은 제 재질을 쥐고 있다.
static func drop_copies() -> void:
	for key: String in _cache.keys():
		if not key.begins_with("res://"):
			_cache.erase(key)


## 지금 전장의 적 또렷하게 값 (Arena.apply_theme가 넣는다, 없으면 그대로). 이 뒤에 만드는 적 재질·도깨비불에.
static var clarity: EnemyClarity
## 지금 전장의 등급 사다리 (StageTheme.tier_look, 없으면 그대로). 재질·도깨비불에.
static var tier_look: TierLookData


## 맞은 순간 몸 색·테두리 색 (HitReactionData.hit_flash_style, 모든 적이 같다 → 재질 하나에 고정값).
static func apply_flash_style(m: ShaderMaterial) -> void:
	var rd := Feedback.feel_data().reaction_data()
	m.set_shader_parameter("flash_color", rd.flash_body())
	m.set_shader_parameter("flash_rim", rd.flash_rim())


## rim_color 알파가 0이면 null (셰이더 없이 원래대로). 정예 변종이면 변종 색 테두리 (조금 더 크게).
static func material_for(d: EnemyData, affix: EliteAffixData = null) -> ShaderMaterial:
	if d == null or d.rim_color.a <= 0.0:
		return null
	var key := d.resource_path if d.resource_path != "" else str(d.get_instance_id())
	if affix:
		key += "+" + String(affix.id)
	if BossInk.tier(d) > 0:
		key += "@" + BossInk.stage_color.to_html()  # 우두머리 대비색은 전장마다 (같은 적이 다른 전장에도 나온다)
	var c := clarity
	if c:
		key += "~%d" % c.get_instance_id()  # 어두운 전장의 또렷하게 값도 전장마다
	if tier_look:
		key += "^%d" % tier_look.get_instance_id()
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("rim_color", affix.rim_color if affix else d.rim_color)
		m.set_shader_parameter("rim_width", d.rim_width + (affix.rim_width_add if affix else 0.0))
		var body := c if c and not d.is_boss else null  # 우두머리 몸 색은 그대로 (BossInk가 따로 또렷하게, 금빛이 번지지 않게)
		m.set_shader_parameter("body_lift", d.body_lift + (body.lift_add if body else 0.0))
		m.set_shader_parameter("body_contrast", d.body_contrast * (body.contrast_mult if body else 1.0))
		m.set_shader_parameter("army_tint", d.army_tint)
		m.set_shader_parameter("tint_mix", d.tint_mix)
		m.set_shader_parameter("cell_px", float(d.sprite_sheet.frame_size) if d.sprite_sheet else 0.0)
		m.set_shader_parameter("grid_cells", not (d.sprite_sheet and d.sprite_sheet.is_packed()))  # 담은 시트는 UV 격자가 없다
		m.set_shader_parameter("ghost_color", c.ghost(d.ghost_color) if c else d.ghost_color)
		m.set_shader_parameter("ghost_body_alpha", d.ghost_body_alpha)
		m.set_shader_parameter("ghost_fade", d.ghost_fade)
		m.set_shader_parameter("halo_alpha", d.rim_halo * (c.halo_scale if c else 1.0))
		m.set_shader_parameter("ghost_rim_mix", d.ghost_rim_mix)
		BossInk.apply(m, d)  # 우두머리·중간 우두머리 먹 테두리 (3D와 같은 값)
		if body:  # BossInk가 채도를 넣은 뒤에 (일반 적은 1로 되돌린다), 둘 중 큰 쪽
			m.set_shader_parameter("body_sat", maxf(float(m.get_shader_parameter("body_sat")), body.saturation))
		_override(m, d)
		if d.tone:  # 무대 색 맞추기 (덮어쓰기 뒤에)
			d.tone.apply(m)
		if d.color_fix:
			apply_color_fix(m, d, affix.rim_color if affix else d.rim_color)
		if tier_look:
			tier_look.apply(m, d, affix)
		BossInk.ink_only(m, d, affix)
		apply_flash_style(m)
		_cache[key] = m
	return _cache[key]


## 적 자료가 정한 값 (EnemyData.*_override, 음수면 그대로): 등급·전장 기본값 위에 마지막으로.
static func _override(m: ShaderMaterial, d: EnemyData) -> void:
	for pair in [["ink_outline_px", d.ink_px_override], ["ink_outline_alpha", d.ink_alpha_override],
			["halo_alpha", d.halo_override], ["body_sat", d.sat_override]]:
		if float(pair[1]) >= 0.0:
			m.set_shader_parameter(pair[0], pair[1])


## color_fix 적: 예전 보정 중 남기는 몫 — 밝힘·바깥 번짐 / 채도·대비 (Codex 12-09: 반만이면 4군·신라·묵포도 창백, 채도·대비 65~70%)
const FIX_KEEP := 0.5
const FIX_KEEP_COLOR := 0.7


## 칙칙함 고치기 (EnemyData.color_fix): 셰이더 color_fix. 정예 이상의 색 테두리(채도 0.25 넘음)는
## 화면 1.25px 깨끗한 띠, 채도 0.78·밝기 0.85 이상·진하기 0.85 (먹빛 어두운 테두리는 폭·색 그대로).
## 졸병 색 테두리는 전장 빛 그대로 (4군 청록 빛). 몸 보정은 예전 값의 FIX_KEEP·FIX_KEEP_COLOR만 (새 굽기가 이미 밝고 맑다).
static func apply_color_fix(m: ShaderMaterial, d: EnemyData, rim: Color) -> void:
	m.set_shader_parameter("color_fix", 1.0)
	# 예전 칙칙한 굽기를 메우던 값(몸 채도 1.6·대비 1.2·전장 밝힘 0.26·노량 금빛 번짐)은 새 굽기 위에서 겹쳐 지나치다 → 반만.
	# (상한 1.1·1.05·0.04·번짐 0은 노량·4군에서 색이 빠져 창백 — 12-09 전체 펴기 전후 그림)
	m.set_shader_parameter("halo_alpha", float(m.get_shader_parameter("halo_alpha")) * FIX_KEEP)
	var lift := float(m.get_shader_parameter("body_lift"))
	m.set_shader_parameter("body_lift", lift * FIX_KEEP if lift > 0.0 else lift)  # 어둡게 하는 전장(4군 -0.07)은 그대로
	for key: String in ["body_sat", "body_contrast"]:
		m.set_shader_parameter(key, 1.0 + (float(m.get_shader_parameter(key)) - 1.0) * FIX_KEEP_COLOR)
	if rim.s <= 0.25 or TierLookData.tier(d) == 0:
		return
	m.set_shader_parameter("rim_clean", 1.0)
	m.set_shader_parameter("rim_color", Color.from_hsv(rim.h, 0.78, maxf(rim.v, 0.85), 0.85))
	m.set_shader_parameter("rim_width", 1.25 / maxf(d.sprite_scale, 0.1))
