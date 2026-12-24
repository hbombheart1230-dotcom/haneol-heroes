class_name PowderSmoke
extends Whiteout
## 화약 연기 (시마즈 광폭 29): 앞이 좁아지는 규칙은 눈보라(Whiteout)와 같고, 바람을 등지는 대신 내달으면 잠깐 넓어진다 (dash_clear_px).
## 그림: 서로 다른 빠르기로 흐르는 두 겹의 뭉게구름. 내달은 길로 갈라져 휘말렸다 메워지고, 불빛(시마즈·가까운 화톳불) 쪽은 주황으로 물든다.
## 셰이더 하나, 네모 하나, 그리기 한 번. BossDebuffData.smoke_res를 1보다 작게 하면 그 몫의 작은 화면(SubViewport)에 그려 늘린다 (덩이가 무르니 눈에 잘 안 띈다).

const SMOKE := preload("res://shaders/powder_smoke.gdshader")
const FIRE_PX := 250.0
const CLOSE := 1.1  ## 갈라진 길이 다시 메워지는 초

static var _pattern: ImageTexture

var _cut := Vector4.ZERO  # 내달은 길 (처음 자리, 끝 자리)
var _cut_k := 0.0
## 재기용: 0보다 크면 자료 대신 이 해상도 몫 (HH_SMOKE_RES=0.5).
static var force_res := float(OS.get_environment("HH_SMOKE_RES"))

var _small: SubViewport  # 반 해상도일 때만
var _sheet: Node2D
var _lamp := Vector3.ZERO  # 가장 가까운 불빛 웅덩이 (자리, 반지름)


## 뭉게구름 무늬 한 칸 (이어지는 256²): 엔진 잡음의 둥근 칸을 세 겹 겹치고 살짝 비튼 것. 그림 파일이 아니라 한 번 만들어 쥐고 있는다 (FxWarmup이 판 시작에).
static func pattern() -> ImageTexture:
	if _pattern == null:
		var n := FastNoiseLite.new()
		n.seed = 5
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN_SQUARED
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		n.frequency = 4.0 / 256.0
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 3
		n.fractal_gain = 0.5
		n.domain_warp_enabled = true
		n.domain_warp_type = FastNoiseLite.DOMAIN_WARP_SIMPLEX
		n.domain_warp_frequency = 5.0 / 256.0
		n.domain_warp_amplitude = 16.0
		_pattern = ImageTexture.create_from_image(n.get_seamless_image(256, 256, true))
	return _pattern


func settle(area: PackedVector2Array) -> void:
	super(area)
	if material == null:
		return
	material = data.palette.material(SMOKE)
	(material as ShaderMaterial).set_shader_parameter("puff_tex", pattern())
	var res := force_res if force_res > 0.0 else data.smoke_res
	if res < 0.99:
		_go_small(res)
	var host := get_parent().get_parent() if get_parent() else null
	var arena := host.get_node_or_null(^"Arena") as Arena if host else null
	if arena and arena.lights and is_instance_valid(player):
		var best := INF
		for p: Array in arena.lights.pools:
			var d := (p[0] as Vector2).distance_to(player.global_position)
			if d < best and d < 900.0:
				best = d
				_lamp = Vector3(p[0].x, p[0].y, maxf(float(p[1]), 120.0))
	_look()


## 화면 안쪽 반 크기 + 흔들림 여유 (이 노드 자리의 px).
func _half() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	return CameraView.half(get_viewport(), cam) + Vector2(80, 80) if cam else Vector2(500, 800)


## 연기 네모를 작은 화면으로 옮기고, 이 노드는 그 그림 한 장만 늘려 건다 (작은 화면의 색은 알파가 이미 곱해져 있다).
func _go_small(res: float) -> void:
	var s := _half()
	var on_screen := get_viewport().get_visible_rect().size * res * s / (s - Vector2(80, 80)).max(Vector2.ONE)
	_small = SubViewport.new()
	_small.size = Vector2i(on_screen.ceil()).max(Vector2i(16, 16))
	_small.transparent_bg = true
	_small.disable_3d = true
	_small.gui_disable_input = true
	_small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sheet = Node2D.new()
	_sheet.material = material
	_sheet.position = Vector2(_small.size) * 0.5
	_sheet.scale = Vector2(_small.size) / (s * 2.0)
	_sheet.draw.connect(func() -> void: _quad(_sheet, s))
	_small.add_child(_sheet)
	add_child(_small)
	var flat := CanvasItemMaterial.new()
	flat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = flat
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _paint() -> ShaderMaterial:
	return _sheet.material as ShaderMaterial if _sheet else material as ShaderMaterial


func _look() -> void:
	super()
	var m := _paint()
	if m == null or not is_inside_tree():
		return
	if is_instance_valid(player) and player.is_dashing():
		var from := player.dash_start_position()
		_cut = Vector4(from.x, from.y - 40.0, player.global_position.x, player.global_position.y - 40.0)
		_cut_k = 1.0
	else:
		_cut_k = maxf(_cut_k - get_physics_process_delta_time() / CLOSE, 0.0)
	m.set_shader_parameter("cut", _cut)
	m.set_shader_parameter("cut_k", _cut_k)
	if is_instance_valid(boss):
		m.set_shader_parameter("fire_a", Vector3(boss.global_position.x, boss.global_position.y - 60.0, FIRE_PX))
	m.set_shader_parameter("fire_b", _lamp)


## 네모에 그림을 안 건다: 셰이더가 읽는 잡음과 같은 그림을 걸면 그 그림의 읽기 설정(되풀이·흐린 단계)이 네모 쪽 것으로 바뀌어
## 연기가 줄로 번지고 금 간 돌처럼 날카로워졌다 (12-24).
func _draw() -> void:
	if material == null:
		return
	var s := _half()
	if _small:
		draw_texture_rect(_small.get_texture(), Rect2(-s, s * 2.0), false)
	else:
		_quad(self, s)


static func _quad(c: CanvasItem, s: Vector2) -> void:
	var quad := PackedVector2Array([-s, Vector2(s.x, -s.y), s, Vector2(-s.x, s.y)])
	c.draw_polygon(quad, PackedColorArray([Color.WHITE]), quad)
