class_name HeroOcclusion
extends Node
## 영웅 가림 (사용자 12-17 '영웅이 뒤로 들어가면 … 덩그러니 다 보이면 어떡하니', 12-18 고름 '가림효과는 붓윤곽만'):
## 그리기 순서는 장면 나무 순서라 영웅(Player)이 늘 모든 적 위에 그려졌다 (y 정렬 없음). 큰 적(OcclusionData.min_look_size 이상·
## 우두머리급)의 발이 영웅 발보다 화면 아래이고 그림이 겹치면 그 적 그림(스프라이트)만 z를 올려 영웅을 덮고, 적 스프라이트 아이로
## 영웅 그림 사본(hero_xray 셰이더)을 두어 가린 곳에 머리·무기·나아가는 쪽 가장자리만 끊긴 한지색 붓획으로 남긴다 (적 칸 알파가 가면).
## 값은 OcclusionData (data/feel/occlusion.tres). on이 거짓이면 아무것도 바꾸지 않는다 (예전 그대로).
## 거인 층 (12-21 '잡몹들도 처리해 안 보이게'): 초거대가 있는 동안 잡몹 0 < 거인 < 정예·중장·영웅으로 층을 갈라 잡몹이 거인 몸 뒤로 간다 (_layers).

const XRAY_SHADER := preload("res://shaders/hero_xray.gdshader")
const GHOST := &"occl_ghost"
## OcclusionData에서 셰이더로 그대로 넘기는 붓획 값.
const STROKE: Array[StringName] = [&"edge", &"edge_px", &"weapon_reach", &"front_dot", &"dash_px"]

var player: Player
var data: OcclusionData
## 지금 영웅을 덮고 있는 적들 (다음 프레임에 풀어 줄 것).
var covering: Array = []  # 형 없음: 다음 프레임 전에 적이 풀릴 수 있다 (꺼낼 때 MetaRef.valid)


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
	var hero := _hero_sprite()
	var foes := get_tree().get_nodes_in_group(Enemy.GROUP)
	if data and data.on and hero and player.is_inside_tree() and hero.is_visible_in_tree():
		var hr := _rect(hero)
		var feet := player.global_position.y
		var view := player.get_node_or_null("PlayerView") as Node2D
		var over := view != null and view.z_index > data.front_z  # 기술 그림 위로 그려지는 시전 동작: 영웅이 이긴다
		for n in foes:
			var e := n as Enemy
			if over or not _big(e) or e.sprite == null or not e.sprite.visible:
				continue
			if e.global_position.y > feet + data.front_margin and _rect(e.sprite).intersects(hr):
				now.append(e)
	for v in covering:
		var e := MetaRef.valid(v) as Enemy
		if e and not now.has(e):
			_release(e)
	for e in now:
		_cover(e, hero)
	covering = now
	_layers(foes, hero, now)


## 거인 층: 초거대가 보이는 동안 적 노드 z를 잡몹 0 / 거인 giant_z / 그 밖의 큰 적 big_z로, 영웅 그림은 big_z로 올린다
## (나무 순서로 영웅이 그 위). 영웅이 거인 뒤에 가려지는 틀에는 영웅 그림을 0으로 내려 거인 몸 아래로. 거인이 없으면 모두 0 (예전 그대로).
func _layers(foes: Array, hero: AnimatedSprite2D, now: Array[Enemy]) -> void:
	var any := false
	if data and data.on and data.giant_covers_trash:
		for n in foes:
			var e := n as Enemy
			if is_giant(e, data) and e.sprite != null and e.sprite.visible:
				any = true
				break
	var behind := false
	for e in now:
		behind = behind or is_giant(e, data)
	for n in foes:
		var e := n as Enemy
		if e == null:
			continue
		var z := layer_of(any, is_giant(e, data), _threat(e), data) if data else 0
		if e.z_index != z:
			e.z_index = z
	var hz := data.big_z if any and not behind else 0
	if hero and hero.z_index != hz:
		hero.z_index = hz


## 거인 위에 그대로 보일 적 (위협): 큰 적이거나 정예 등급 이상 (TierLookData.tier — 정예·중간 우두머리·우두머리).
func _threat(e: Enemy) -> bool:
	return _big(e) or (e != null and TierLookData.tier(e.data) >= 1)


## 초거대인가 (크기 기준표 giant_size 이상, 또는 거인 변신이 시작된 적).
static func is_giant(e: Enemy, d: OcclusionData) -> bool:
	return e != null and e.data != null and (e.data.look_size >= d.giant_size or GiantForm.on(e))


## 적 노드 층 (순수 로직): 거인이 없으면 0, 있으면 잡몹 0 < 거인 < 그 밖의 큰 적.
static func layer_of(giant_present: bool, giant: bool, big: bool, d: OcclusionData) -> int:
	if not giant_present:
		return 0
	return d.giant_z if giant else (d.big_z if big else 0)


## 큰 적인가 (크기 기준표·우두머리급).
func _big(e: Enemy) -> bool:
	return e != null and e.data != null and (e.data.look_size >= data.min_look_size or CritterSwat.is_boss_tier(e))


func _hero_sprite() -> AnimatedSprite2D:
	var v := player.get_node_or_null("PlayerView") if player else null
	return MetaRef.valid(v.get("_sprite")) as AnimatedSprite2D if v else null  # 담아 둔 노드: 풀렸으면 null


## 스프라이트 지금 칸의 세계 사각형 (대략: 칸 전체, 투명 여백 포함).
static func _rect(s: AnimatedSprite2D) -> Rect2:
	var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame) if s.sprite_frames else null
	if tex == null:
		return Rect2(s.global_position, Vector2.ZERO)
	var sz := tex.get_size() * s.global_scale.abs()
	var c := s.global_position + s.offset * s.global_scale
	return Rect2(c - sz * 0.5 if s.centered else c, sz)


func _cover(e: Enemy, hero: AnimatedSprite2D) -> void:
	if e.sprite.z_index != data.front_z:
		e.sprite.z_index = data.front_z
	_show_ghost(e, hero)


func _release(e: Enemy) -> void:
	if e.sprite == null:
		return
	e.sprite.z_index = 0
	_hide_ghost(e)


## 적 스프라이트 아이로 영웅 그림 사본을 두고, 셰이더가 적 지금 칸의 알파를 읽어 적 몸 안에만 붓획을 그린다 (그리기 +1, 백버퍼 없음).
func _show_ghost(e: Enemy, hero: AnimatedSprite2D) -> void:
	var g := MetaRef.live(e.sprite, GHOST) as Sprite2D
	if g == null:
		g = Sprite2D.new()
		g.name = "OcclGhost"
		g.material = ShaderMaterial.new()  # 덮는 적마다 자기 재질 (가면·자리 값이 적마다 다르다)
		(g.material as ShaderMaterial).shader = XRAY_SHADER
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
	for key in STROKE:  # 붓획 값 (OcclusionData, 판 중에 바꿔도 다음 프레임에)
		m.set_shader_parameter(key, data.get(key))
	var giant := e.data.look_size >= data.giant_size  # 초거대: 머리 구간 넓히고 덜 끊음
	m.set_shader_parameter("head_from", data.head_from - (data.giant_head_more if giant else 0.0))
	var more := data.giant_dash_more if giant else 0.0
	m.set_shader_parameter("dash_on", minf(data.dash_on + more, 1.0))
	m.set_shader_parameter("head_dash_on", minf(data.head_dash_on + more, 1.0))
	_set_body(m, g)
	_set_mask(m, e.sprite, g)


## 머리·무기·앞쪽을 가를 자리 값 (사본 로컬 px): 발, 키, 보는 쪽.
func _set_body(m: ShaderMaterial, g: Sprite2D) -> void:
	var k := absf(g.global_scale.y)
	var face := player.facing if player.facing != Vector2.ZERO else Vector2.DOWN
	m.set_shader_parameter("feet", g.to_local(player.global_position))
	m.set_shader_parameter("body_h", data.body_h / maxf(k, 1e-3))
	m.set_shader_parameter("front", g.global_transform.basis_xform_inv(face).normalized())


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
	var g := MetaRef.live(e.sprite, GHOST) as Sprite2D
	if g and g.visible:
		g.visible = false
