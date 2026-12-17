class_name HeroOcclusion
extends Node
## 영웅 가림 처리 (사용자 12-17 '영웅이 뒤로 들어가면 흐려지던 투명해지던 해야지'): 그리기 순서는 장면 나무 순서라
## 영웅(Player)이 늘 모든 적 위에 그려졌다 (y 정렬 없음). 큰 적(OcclusionData.min_look_size 이상·우두머리급)의 발이 영웅 발보다
## 화면 아래이고 그림이 겹치면 그 적 그림(스프라이트)만 z를 올려 영웅을 덮게 하고, 영웅이 어디 있는지는 고른 방법으로 보인다:
##   흐린 몸(FILL)·붓 윤곽(OUTLINE) = 적 스프라이트 아이로 영웅 실루엣 사본(hero_xray 셰이더)을 두고 적 칸 알파를 가면 삼아 가린 곳에만 비춤.
##   둘레 흐림(HOLE) = 그 적 재질만 복제해 영웅 둘레 타원을 붓결로 옅게 (occlusion_hole.gdshaderinc).
##   가림만(COVER) = 덮기만, 표시 없음. mode 0(NOW)이면 아무것도 바꾸지 않는다 (지금 그대로). 값은 OcclusionData, 스위치 '가림 처리'(data/feel/test_toggles.tres).

const XRAY_SHADER := preload("res://shaders/hero_xray.gdshader")
const GHOST := &"occl_ghost"
const OWN_MAT := &"occl_mat"
const BASE_MAT := &"occl_base_mat"

var player: Player
var data: OcclusionData
## 지금 영웅을 덮고 있는 적들 (다음 프레임에 풀어 줄 것).
var covering: Array[Enemy] = []


static func attach(m: Node, p: Player) -> HeroOcclusion:
	var had := m.get_node_or_null(^"HeroOcclusion") as HeroOcclusion
	if had:
		had.player = p
		return had
	var n := HeroOcclusion.new()
	n.name = "HeroOcclusion"
	n.player = p
	n.data = OcclusionData.get_default()
	n.process_priority = 100  # 적·영웅이 움직인 뒤
	m.add_child(n)
	return n


func _process(_delta: float) -> void:
	var now: Array[Enemy] = []
	var mode := data.mode if data else 0
	var hero := _hero_sprite()
	if mode > 0 and hero and player.is_inside_tree() and hero.is_visible_in_tree():
		var hr := _rect(hero)
		var feet := player.global_position.y
		var view := player.get_node_or_null("PlayerView") as Node2D
		var over := view != null and view.z_index > data.front_z  # 기술 그림 위로 그려지는 시전 동작: 영웅이 이긴다
		for n in get_tree().get_nodes_in_group(Enemy.GROUP):
			var e := n as Enemy
			if over or not _big(e) or e.sprite == null or not e.sprite.visible:
				continue
			if e.global_position.y > feet + data.front_margin and _rect(e.sprite).intersects(hr):
				now.append(e)
	for e in covering:
		if is_instance_valid(e) and not now.has(e):
			_release(e)
	for e in now:
		_cover(e, mode, hero)
	covering = now


## 큰 적인가 (크기 기준표·우두머리급).
func _big(e: Enemy) -> bool:
	return e != null and e.data != null and (e.data.look_size >= data.min_look_size or CritterSwat.is_boss_tier(e))


func _hero_sprite() -> AnimatedSprite2D:
	var v := player.get_node_or_null("PlayerView") if player else null
	return v.get("_sprite") as AnimatedSprite2D if v else null


## 스프라이트 지금 칸의 세계 사각형 (대략: 칸 전체, 투명 여백 포함).
static func _rect(s: AnimatedSprite2D) -> Rect2:
	var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame) if s.sprite_frames else null
	if tex == null:
		return Rect2(s.global_position, Vector2.ZERO)
	var sz := tex.get_size() * s.global_scale.abs()
	var c := s.global_position + s.offset * s.global_scale
	return Rect2(c - sz * 0.5 if s.centered else c, sz)


func _cover(e: Enemy, mode: int, hero: AnimatedSprite2D) -> void:
	if e.sprite.z_index != data.front_z:
		e.sprite.z_index = data.front_z
	if mode == OcclusionData.Mode.FILL or mode == OcclusionData.Mode.OUTLINE:
		_show_ghost(e, hero, mode)
		_set_hole(e, false)
	elif mode == OcclusionData.Mode.HOLE:
		_hide_ghost(e)
		_set_hole(e, true)
	else:  # 가림만: 표시 없음
		_hide_ghost(e)
		_set_hole(e, false)


func _release(e: Enemy) -> void:
	if e.sprite == null:
		return
	e.sprite.z_index = 0
	_hide_ghost(e)
	_set_hole(e, false)


## 가: 적 스프라이트 아이로 영웅 그림 사본을 두고, 셰이더가 적 지금 칸의 알파를 읽어 적 몸 안에만 그린다 (그리기 +1, 백버퍼 없음).
func _show_ghost(e: Enemy, hero: AnimatedSprite2D, mode: int) -> void:
	var g := e.sprite.get_meta(GHOST, null) as Sprite2D if e.sprite.has_meta(GHOST) else null
	if g == null or not is_instance_valid(g):
		g = Sprite2D.new()
		g.name = "OcclGhost"
		g.material = _xray()
		e.sprite.add_child(g)
		e.sprite.set_meta(GHOST, g)
	g.texture = hero.sprite_frames.get_frame_texture(hero.animation, hero.frame)
	g.centered = hero.centered
	g.offset = hero.offset
	g.flip_h = hero.flip_h
	g.flip_v = hero.flip_v
	g.global_transform = hero.global_transform
	g.visible = true
	var m := g.material as ShaderMaterial
	var outline := mode == OcclusionData.Mode.OUTLINE  # 붓 윤곽만: 채움 없이 테두리 띠
	m.set_shader_parameter("body_alpha", 0.0 if outline else data.xray_alpha)
	m.set_shader_parameter("edge_px", data.outline_px if outline else data.xray_edge_px)
	_set_mask(m, e.sprite, g)


## 적 칸 가면 값: 사본 로컬 → 적 로컬 변환, 적 로컬 칸 사각형, 아틀라스 안 UV 사각형.
static func _set_mask(m: ShaderMaterial, s: AnimatedSprite2D, g: Sprite2D) -> void:
	var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame) if s.sprite_frames else null
	if tex == null:
		return
	var atlas: Texture2D = tex
	var region := Rect2(Vector2.ZERO, tex.get_size())
	if tex is AtlasTexture:
		atlas = (tex as AtlasTexture).atlas
		region = (tex as AtlasTexture).region
	var asz := atlas.get_size()
	var sz := tex.get_size()
	var pos := s.offset - (sz * 0.5 if s.centered else Vector2.ZERO)
	var t := s.global_transform.affine_inverse() * g.global_transform
	m.set_shader_parameter("mask_tex", atlas)
	m.set_shader_parameter("mask_x", t.x)
	m.set_shader_parameter("mask_y", t.y)
	m.set_shader_parameter("mask_o", t.origin)
	m.set_shader_parameter("mask_rect", Vector4(pos.x, pos.y, sz.x, sz.y))
	m.set_shader_parameter("mask_uv", Vector4(region.position.x / asz.x, region.position.y / asz.y, region.size.x / asz.x, region.size.y / asz.y))
	m.set_shader_parameter("mask_flip", 1.0 if s.flip_h else 0.0)


func _hide_ghost(e: Enemy) -> void:
	var g := e.sprite.get_meta(GHOST, null) as Sprite2D if e.sprite.has_meta(GHOST) else null
	if g and is_instance_valid(g) and g.visible:
		g.visible = false


## 덮는 적마다 자기 재질 (가면 값이 적마다 다르다). 수치는 OcclusionData.
func _xray() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = XRAY_SHADER
	m.set_shader_parameter("fill", data.xray_fill)
	m.set_shader_parameter("fill_mix", data.xray_fill_mix)
	m.set_shader_parameter("body_alpha", data.xray_alpha)
	m.set_shader_parameter("edge_px", data.xray_edge_px)
	m.set_shader_parameter("edge", data.xray_edge)
	return m


## 나: 덮는 동안만 그 적 재질을 자기 사본으로 바꿔 구멍 값을 넣는다 (공유 재질의 다른 적은 그대로). 끝나면 원래 재질로.
func _set_hole(e: Enemy, on: bool) -> void:
	var cur := e.sprite.material as ShaderMaterial
	if not on:
		if e.sprite.has_meta(OWN_MAT) and cur == e.sprite.get_meta(OWN_MAT):
			e.sprite.material = e.sprite.get_meta(BASE_MAT)
		return
	if cur == null:
		return
	var own := e.sprite.get_meta(OWN_MAT, null) as ShaderMaterial if e.sprite.has_meta(OWN_MAT) else null
	if cur != own:  # 처음이거나, 그 사이 다른 코드가 재질을 바꿨다 (EnemySprite3D 등) → 지금 것을 바탕으로 새로
		own = cur.duplicate() as ShaderMaterial
		e.sprite.set_meta(BASE_MAT, cur)
		e.sprite.set_meta(OWN_MAT, own)
		e.sprite.material = own
	var hero := _hero_sprite()
	var c := e.sprite.to_local(hero.global_position + hero.offset * hero.global_scale)
	var k := e.sprite.global_scale.abs()
	own.set_shader_parameter("hole_rect", Vector4(c.x, c.y, data.hole_rx / maxf(k.x, 1e-3), data.hole_ry / maxf(k.y, 1e-3)))
	own.set_shader_parameter("hole_alpha", data.hole_alpha)
	own.set_shader_parameter("hole_soft", data.hole_soft)
	own.set_shader_parameter("hole_grain", data.hole_grain)
