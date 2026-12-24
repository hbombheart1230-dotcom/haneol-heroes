class_name PowderSmoke
extends Whiteout
## 화약 연기 (시마즈 광폭 29): 앞이 좁아지는 규칙은 눈보라(Whiteout)와 같고, 바람을 등지는 대신 내달으면 잠깐 넓어진다 (dash_clear_px).
## 그림: 서로 다른 빠르기로 흐르는 두 겹의 뭉게구름. 내달은 길로 갈라져 휘말렸다 메워지고, 불빛(시마즈·가까운 화톳불) 쪽은 주황으로 물든다.
## 셰이더 하나, 네모 하나, 그리기 한 번.

const SMOKE := preload("res://shaders/powder_smoke.gdshader")
const FIRE_PX := 250.0
const CLOSE := 1.1  ## 갈라진 길이 다시 메워지는 초

static var _pattern: ImageTexture

var _cut := Vector4.ZERO  # 내달은 길 (처음 자리, 끝 자리)
var _cut_k := 0.0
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


func _look() -> void:
	super()
	var m := material as ShaderMaterial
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
	var cam := get_viewport().get_camera_2d()
	var s := CameraView.half(get_viewport(), cam) + Vector2(80, 80) if cam else Vector2(500, 800)
	var quad := PackedVector2Array([-s, Vector2(s.x, -s.y), s, Vector2(-s.x, s.y)])
	draw_polygon(quad, PackedColorArray([Color.WHITE]), quad)
