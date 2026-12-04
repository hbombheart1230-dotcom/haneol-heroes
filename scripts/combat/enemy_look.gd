class_name EnemyLook
extends RefCounted
## 적 스프라이트 잘 보이게 재질 (테두리·밝기·군대 색). EnemyData마다 하나만 만들어 같은 종류가 공유한다.

const SHADER := preload("res://shaders/enemy_rim.gdshader")

static var _cache: Dictionary = {}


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
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("rim_color", affix.rim_color if affix else d.rim_color)
		m.set_shader_parameter("rim_width", d.rim_width + (affix.rim_width_add if affix else 0.0))
		m.set_shader_parameter("body_lift", d.body_lift)
		m.set_shader_parameter("body_contrast", d.body_contrast)
		m.set_shader_parameter("army_tint", d.army_tint)
		m.set_shader_parameter("tint_mix", d.tint_mix)
		m.set_shader_parameter("cell_px", float(d.sprite_sheet.frame_size) if d.sprite_sheet else 0.0)
		m.set_shader_parameter("grid_cells", not (d.sprite_sheet and d.sprite_sheet.is_packed()))  # 담은 시트는 UV 격자가 없다
		m.set_shader_parameter("ghost_color", d.ghost_color)
		m.set_shader_parameter("ghost_body_alpha", d.ghost_body_alpha)
		m.set_shader_parameter("ghost_fade", d.ghost_fade)
		m.set_shader_parameter("halo_alpha", d.rim_halo)
		m.set_shader_parameter("ghost_rim_mix", d.ghost_rim_mix)
		BossInk.apply(m, d)  # 우두머리·중간 우두머리 먹 테두리 (3D와 같은 값)
		apply_flash_style(m)
		_cache[key] = m
	return _cache[key]
