class_name Arena
extends Node2D
## 쿼터뷰 바닥: 무대에 배경 지도가 있으면 그 그림, 없으면 한지 셰이더(shaders/hanji.gdshader) + 먹선 경계.

const HANJI := preload("res://shaders/hanji.gdshader")
const FLOOR_GRADE := preload("res://shaders/floor_grade.gdshader")

@export var rect: Rect2 = Rect2(-900, -1400, 1800, 2800)
## 무대 겉모습 (바닥 색·수묵 소품). 비어 있으면 기본 한지.
@export var theme: StageTheme

var props: StageProps
## 구역 표지 (ZoneData.landmarks, 흩뿌림 소품 바로 위·적 아래).
var landmarks: LandmarkLayer
var map: MapLayer
## 지도 그림 끝이 한지로 번져 나가는 가장자리 (카메라가 지도 밖을 볼 수 있는 쪽만, MapFringe).
var fringe: MapFringe
## 바닥 빛 웅덩이 (무대 look이 있을 때만).
var lights: LightPools
## 가장자리 겹침 그림 (무대 look.overlay_texture, 지도 위·빛 아래).
var edge: MapLayer
var border: Node2D
var obstacles: Obstacles
## 큰 소품 앞 가림 (StageTheme.occluder).
var occluders: PropOccluders
## 전장 끝 둑 (StageTheme.edge_bank, 지도 위·소품 아래).
var bank: EdgeBank
## 무대 장치 (StageTheme.hazards: 한산 포격선 등). 바닥 위·적 아래.
var hazards: StageHazards
## 화면 가장자리 먹 비네트 (HUD 아래, 무대 vignette가 0이면 숨김).
var vignette: Vignette
var _base_rect := Rect2()  # 장면에 둔 전장 사각 (큰 지도 무대가 바꿨다가 되돌림)
## 지도 밖 바닥 (카메라가 전장 끝에서 보는 곳)을 덮는 여유.
const OUTSIDE := 2000.0


func _ready() -> void:
	_base_rect = rect
	var mat := ShaderMaterial.new()
	mat.shader = HANJI
	# 잡음은 엔진 기본 NoiseTexture2D로 한 번만 만든다 (셰이더에서 매 픽셀 계산하지 않음).
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	noise.noise = FastNoiseLite.new()
	noise.noise.frequency = 0.02
	mat.set_shader_parameter("noise_tex", noise)
	material = mat
	map = MapLayer.new()
	map.use_parent_material = false
	add_child(map)
	fringe = MapFringe.new()
	add_child(fringe)
	edge = MapLayer.new()
	edge.use_parent_material = false
	add_child(edge)
	bank = EdgeBank.new()
	add_child(bank)
	lights = LightPools.new()
	add_child(lights)
	props = StageProps.new()
	props.use_parent_material = false
	add_child(props)
	landmarks = LandmarkLayer.new()
	landmarks.use_parent_material = false
	add_child(landmarks)
	obstacles = Obstacles.new()
	add_child(obstacles)
	occluders = PropOccluders.new()
	add_child(occluders)
	hazards = StageHazards.new()
	hazards.obstacles = obstacles
	add_child(hazards)
	var low_hp := get_node_or_null("LowHpVignette")  # 장면이 Arena 아래에 둔 낮은 체력 가장자리: 무대 장치(포격선 예고 등) 바로 아래로
	if low_hp:
		move_child(low_hp, hazards.get_index())
		move_child(hazards, low_hp.get_index() + 1)  # 어느 쪽이 앞이었든 가장자리 바로 뒤가 무대 장치
	border = Border.new()
	border.rect = rect
	add_child(border)
	vignette = Vignette.new()
	add_child(vignette)
	if theme:
		apply_theme(theme)


## 무대 바꾸기: 바닥 셰이더 색과 소품을 다시 정한다.
func apply_theme(t: StageTheme) -> void:
	theme = t
	_tone(t)
	BossInk.stage_color = t.boss_contrast_color  # 우두머리 대비색 (이 뒤에 나오는 적 재질)
	EnemyLook.tier_look = t.tier_look  # 등급 사다리 (없으면 예전 그대로)
	var tex: Texture2D = null
	if t.background_path != "" and ResourceLoader.exists(t.background_path):
		tex = load(t.background_path) as Texture2D
	var tiled := tex == null and t.floor_tile != null and t.background_rect.has_area()  # 큰 지도: 결 되풀이 (끝없는 싸움 12-22)
	if tiled:
		tex = t.floor_tile
	rect = t.background_rect if tiled else _base_rect  # 소품·부서지는 것·테두리가 큰 지도 전체에 (지금 전장은 그대로)
	if border:
		border.rect = rect
		border.queue_redraw()
	if map:
		if tiled:
			dress(map, t)
		else:
			map.grade(t.floor_value, t.floor_saturation, t.look)
			map.texture = tex
			map.tile_px = 0.0
			map.tint = Color.WHITE
			map.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR  # 그림 끝 너머는 거울처럼 (흔들림 여유·비춰 이은 땅)
			map.spill = Vector2.ZERO
			map.rect = t.background_rect if t.background_rect.has_area() else rect
			if map.material:
				(map.material as ShaderMaterial).set_shader_parameter("map_px", map.rect.size)
			map.queue_redraw()
	if edge:
		edge.texture = t.look.overlay_texture if t.look else null
		edge.visible = true  # 앞 구역이 껐을 수 있다 (ZoneLook)
		edge.rect = map.rect if map else rect
		edge.modulate = Color(1, 1, 1, t.look.overlay_alpha if t.look else 1.0)
		edge.queue_redraw()
	if border:
		border.visible = tex == null  # 지도에는 벽·난간·물가가 그려져 있다
	if props:
		props.setup(t, rect.grow(-t.prop_inset))
	if lights:
		lights.setup(t.look, map.rect if map else rect, props.items if props else [], t.prop_textures, t.seed)
	if obstacles:
		var list := t.map_blockers.duplicate() if tex else PackedVector3Array()
		if props:
			list.append_array(Obstacles.from_props(props.items, t))
		list.append_array(ZoneLandmarkData.all_blockers(first_landmarks(t)))
		obstacles.build(list)
	if landmarks:
		landmarks.setup(first_landmarks(t))
	if bank:
		bank.setup(t.edge_bank, t.walk_area)
	if occluders and map:
		occluders.setup(t.occluder, map, tex, map.rect, map.material, props.items if props else [], t, first_landmarks(t))
	if hazards:
		hazards.setup(t.hazards)
	queue_redraw()


## 바닥 색에 딸린 값 (한지·예고 테·적 또렷함·가장자리 먹).
func _tone(t: StageTheme) -> void:
	GroundHitFx.stage = t  # 바닥이 맞을 때 튀는 것 (바닥 종류·물들임)
	GroundHitFx.zone_kind = &""
	TelegraphStyleData.floor_luma = t.floor_base.get_luminance()  # 적 예고 붓 테: 어두운 바닥이면 밑획을 키운다
	TelegraphStyleData.stage_fill_mult = t.telegraph_fill_mult  # 예고가 묻히는 전장만 더 진하게·굵게
	TelegraphStyleData.stage_line_mult = t.telegraph_line_mult
	EnemyLook.clarity = t.enemy_clarity  # 어두운 바닥 전장의 적 또렷하게
	var mat := material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("paper", t.floor_base)
		mat.set_shader_parameter("ink", t.floor_stain)
	if vignette:
		vignette.set_shape(t.vignette_bleed, t.vignette_reach)
		vignette.set_strength(t.vignette)


## 되풀이 바닥 한 겹 입히기 (FloorSpread: 번지는 새 바닥과 굳은 바닥이 같은 그림이 되게).
func dress(m: MapLayer, t: StageTheme) -> void:
	m.grade(t.floor_value, t.floor_saturation, t.look)
	m.texture = t.floor_tile
	m.tile_px = t.floor_tile_px
	m.tint = t.floor_tile_tint if t.floor_tile_tint.a > 0.0 else t.floor_base
	m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	m.rect = t.background_rect
	if m.material:  # 되풀이 바닥은 UV 1이 한 칸이라 결 층도 한 칸 크기로 센다
		(m.material as ShaderMaterial).set_shader_parameter("map_px", Vector2.ONE * m.tile_px)
	m.queue_redraw()


## 싸우는 중에 바닥만 바꾸기 (FloorSpread가 다 번진 뒤): 막는 것·걷는 땅·소품 자리·테두리는 그대로.
func refloor(t: StageTheme) -> void:
	theme = t
	_tone(t)
	dress(map, t)
	if fringe and fringe.visible:
		fringe.setup(fringe.map_rect, fringe.top, fringe.bottom, fringe_paper(t), t.floor_stain, fringe.depth)
	queue_redraw()


## 바닥 빛과 풀·바위만 새 바닥 것으로.
func relight(t: StageTheme) -> void:
	lights.setup(t.look, map.rect, [], t.prop_textures, t.seed)
	props.only_pictures()


## 무대 시작 때 쓰는 구역 표지 (첫 구역 것, 구역이 없으면 없음).
static func first_landmarks(t: StageTheme) -> Array[ZoneLandmarkData]:
	if t == null or t.zones.is_empty() or t.zones[0] == null:
		return [] as Array[ZoneLandmarkData]
	return t.zones[0].landmarks


## 카메라가 지도 밖(맨바닥)을 보지 않게 지도 영역으로 묶는다 (위·아래는 HUD 여백만큼 넓힘, CameraBounds). 지도가 없으면 풀어 둔다.
## 무대 확대(theme.camera_zoom)도 여기서 (마무리 줌이 돌아올 기준 base_zoom도 같이).
func clamp_camera(cam: Camera2D) -> void:
	if cam == null:
		return
	cam.zoom = Vector2.ONE * (theme.camera_zoom if theme else 1.0)
	cam.set_meta(&"base_zoom", cam.zoom)
	var r: Rect2 = map.rect if has_map() else Rect2(-10000000, -10000000, 20000000, 20000000)
	if has_map():  # 전장 끝에 선 영웅이 HUD 밑에 깔리지 않게 위·아래만 넓힘 → 넓힌 쪽은 그림 끝이 한지로 번져 나감
		r = CameraBounds.limits(r, theme, cam.zoom.y, Feedback.feel_data())
		var paper := fringe_paper(theme)
		var spill := theme != null and theme.map_spill and map.tile_px <= 0.0  # 그림을 비춰 이은 전장은 한지 띠가 없다
		map.spread(Vector2(map.rect.position.y - r.position.y, r.end.y - map.rect.end.y) if spill else Vector2.ZERO)
		fringe.setup(map.rect, not spill and r.position.y < map.rect.position.y - 0.5, not spill and r.end.y > map.rect.end.y + 0.5, paper,
			theme.floor_stain if theme else Ink.INK, Feedback.feel_data().map_fringe_px)
	elif fringe:
		fringe.setup(Rect2(), false, false, Ink.PAPER, Ink.INK)
	cam.limit_left = int(r.position.x)
	cam.limit_top = int(r.position.y)
	cam.limit_right = int(r.end.x)
	cam.limit_bottom = int(r.end.y)


## 지도 밖 한지의 빛 (한지 셰이더 평균 밝기).
static func fringe_paper(t: StageTheme) -> Color:
	return Color(t.floor_base * 0.98, 1.0) if t else Ink.PAPER


func has_map() -> bool:
	return map != null and map.texture != null


func _draw() -> void:
	var r := rect.grow(OUTSIDE) if has_map() else rect
	draw_rect(r, theme.floor_base if theme else Ink.PAPER)


## 배경 지도 한 장 (명도·채도 배율이 1이 아니면 floor_grade 셰이더).
class MapLayer extends Node2D:
	var texture: Texture2D
	var rect: Rect2
	var tile_px: float = 0.0  ## 0보다 크면 texture를 이 크기 칸으로 rect 전체에 되풀이 (그리기 한 번)
	var tint: Color = Color.WHITE
	const SPILL_DARK := Color(0.2, 0.2, 0.24)
	const SHAKE_ROOM := 60.0  # 넓힌 쪽이 먹빛으로 다 가라앉는 자리: 카메라 한계 + 큰 타의 흔들림 몫
	const VIEW_ROOM := 320.0  # camera.offset은 한계 밖까지 나간다 (흔들림·밀림 60, 이만주 덫 기울임 170, 광폭 멈춤이 끝에 선 우두머리를 가운데로 255): 네 변 모두 그림을 이만큼 더 이어 그린다
	var spill := Vector2.ZERO  ## 그림 끝 위(x)·아래(y)로 이만큼 거울처럼 비춰 이어 그린다 (StageTheme.map_spill)

	func spread(px: Vector2) -> void:
		spill = Vector2(px.x + SHAKE_ROOM if px.x > 0.5 else 0.0, px.y + SHAKE_ROOM if px.y > 0.5 else 0.0)
		queue_redraw()

	## 실제로 그린 영역 (카메라가 한계 밖으로 나가는 몫까지): 바닥 전체를 덮는 물들임이 쓴다.
	func drawn_rect() -> Rect2:
		return rect if tile_px > 0.0 else rect.grow_individual(VIEW_ROOM, spill.x + VIEW_ROOM, VIEW_ROOM, spill.y + VIEW_ROOM)

	func grade(value: float, sat: float, look: StageLook = null) -> void:
		StageLook.now = look  # 물건 물들임이 읽는다 (RopeStrand 등)
		var plain := not look.grades_floor() if look else is_equal_approx(value, 1.0) and is_equal_approx(sat, 1.0)
		if plain:  # 그대로 그리는 바닥은 재질 없이 (값이 모두 1인 재질도 바닥을 어둡게 그린다 — 요동 12-15, README 백로그)
			material = null
			return
		var m := ShaderMaterial.new()
		m.shader = FLOOR_GRADE
		m.set_shader_parameter("value_mult", look.value_mult if look else value)
		m.set_shader_parameter("saturation", look.saturation if look else sat)
		if look:
			m.set_shader_parameter("contrast", look.contrast)
			m.set_shader_parameter("pivot", look.pivot)
			m.set_shader_parameter("shadow_tint", look.shadow_tint)
			m.set_shader_parameter("light_tint", look.light_tint)
			m.set_shader_parameter("tint_mix", look.tint_mix)
			m.set_shader_parameter("tint_split", look.tint_split)
			if look.detail_texture and look.detail_strength > 0.0:
				m.set_shader_parameter("detail_tex", look.detail_texture)
				m.set_shader_parameter("detail_strength", look.detail_strength)
				m.set_shader_parameter("detail_px", look.detail_px)
		material = m

	func _draw() -> void:
		if texture and tile_px > 0.0:
			var k := tile_px / maxf(texture.get_width(), 1.0)
			draw_set_transform(rect.position, 0.0, Vector2(k, k))
			draw_texture_rect(texture, Rect2(Vector2.ZERO, rect.size / k), true, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif texture:
			_draw_map()

	## 그림 한 장 + 넓힌 쪽의 비춘 땅을 그리기 한 번으로: 네 변 VIEW_ROOM까지 거울처럼 잇고, 넓힌 쪽(spill)은 그림 끝에서 밖으로 갈수록
	## 먹빛으로 가라앉아 (뒤집힌 풀·돌이 무늬로 읽히지 않게) 그 너머는 가라앉은 채로.
	func _draw_map() -> void:
		var rows: Array = [[-VIEW_ROOM - spill.x, SPILL_DARK if spill.x > 0.0 else Color.WHITE]]  # [그림 위 끝에서 y, 색] 위에서 아래로
		if spill.x > 0.0:
			rows.append([-spill.x, SPILL_DARK])
			rows.append([0.0, Color.WHITE])
		if spill.y > 0.0:
			rows.append([rect.size.y, Color.WHITE])
			rows.append([rect.size.y + spill.y, SPILL_DARK])
		rows.append([rect.size.y + spill.y + VIEW_ROOM, SPILL_DARK if spill.y > 0.0 else Color.WHITE])
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var tris := PackedInt32Array()
		for row: Array in rows:
			var n := pts.size()
			for x: float in [-VIEW_ROOM, rect.size.x + VIEW_ROOM]:
				var at := Vector2(x, row[0])
				pts.append(rect.position + at)
				uvs.append(at / rect.size)
				cols.append(row[1])
			if n > 0:
				tris.append_array([n - 2, n - 1, n + 1, n - 2, n + 1, n])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


## 화면 가장자리 먹 비네트: 가운데 투명 → 가장자리 먹. 그라디언트 그림 한 장을 화면에 늘린다.
class Vignette extends CanvasLayer:
	var _rect: TextureRect
	var _bleed := -1.0
	var _reach := -1.0

	func _init() -> void:
		layer = 1  # HUD(같은 1)보다 먼저 트리에 있어 아래에 그려진다
		_rect = TextureRect.new()
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_rect.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(_rect)
		set_shape(0.0)
		visible = false

	func set_strength(a: float) -> void:
		visible = a > 0.0
		_rect.modulate = Color(1, 1, 1, clampf(a, 0.0, 1.0))

	## 가장자리 번짐·먹이 들어오는 폭 (StageTheme·ZoneData vignette_bleed·vignette_reach, 0 = 둥근 기울기). 같은 값이면 다시 그리지 않는다.
	func set_shape(b: float, reach: float = 0.0) -> void:
		if is_equal_approx(b, _bleed) and is_equal_approx(reach, _reach):
			return
		_bleed = b
		_reach = reach
		_rect.texture = InkBleedTex.make(b, 192, 7, reach)


## 경계는 셰이더 없이 먹선으로 (자식 노드라 부모 셰이더를 물려받지 않게 use_parent_material 끔).
class Border extends Node2D:
	var rect: Rect2

	func _draw() -> void:
		var c := Color(Ink.INK, 0.75)
		Ink.stroke(self, rect.position, Vector2(rect.end.x, rect.position.y), 14.0, c)
		Ink.stroke(self, Vector2(rect.end.x, rect.position.y), rect.end, 14.0, c)
		Ink.stroke(self, rect.end, Vector2(rect.position.x, rect.end.y), 14.0, c)
		Ink.stroke(self, Vector2(rect.position.x, rect.end.y), rect.position, 14.0, c)
