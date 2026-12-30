class_name PowderSmoke
extends Whiteout
## 화약 연기 (시마즈 광폭 29): 앞이 좁아지는 규칙은 눈보라(Whiteout)와 같고, 바람을 등지는 대신 내달으면 잠깐 넓어진다 (dash_clear_px).
## 그림: 서로 다른 빠르기로 흐르는 두 겹의 뭉게구름. 내달은 길로 갈라져 휘말렸다 메워지고, 불빛(시마즈·가까운 화톳불) 쪽은 주황으로 물든다.
## 셰이더 하나, 네모 하나, 그리기 한 번. BossDebuffData.smoke_res를 1보다 작게 하면 그 몫의 작은 화면(SubViewport)에 그려 늘린다 (덩이가 무르니 눈에 잘 안 띈다).

const SMOKE := preload("res://shaders/powder_smoke.gdshader")
const FIRE_PX := 250.0
const CLOSE := 1.5  ## 갈라진 길이 다시 메워지는 초
const KEEP := 0.8  ## 내달은 길이 활짝 열려 있는 초 — 그 뒤 메워지기 시작
const AHEAD := 170.0  ## 길이 내달은 끝 너머로 더 열리는 px (헤치고 나간 바람)
const PEEK := 0.6  ## 영웅 앞 연기가 벌어졌다 닫히는 한 번 (초): 내달으면 헤쳐진다는 귀띔 (33)
const PEEK_K := Vector2(0.0, 0.6)  ## 그 틈의 세기 (닫혔을 때, 벌어졌을 때; 내달은 길 = 1). 0.95는 이미 걷힌 길로 읽혔다 (12-28)
const PEEK_PX := Vector2(90.0, 560.0)  ## 틈의 처음·끝 (영웅에게서)
const WASH := 0.4  ## 터진 연기가 영웅·대장을 스치고 지나가 둘레가 열리기까지의 초
const SPREAD := 2600.0  ## 터진 데서 퍼지는 빠르기 (px/초, 처음이 빠르다)

const SIDE := 256
const PAD := Vector2(80, 80)  ## 화면 밖 여유 (흔들림)
const ROLL := 3.2  ## 걷히고 밀려드는 가장 빠른 몫 (1/초): 대장이 쓰러지거나 필살이 시작돼도 한 틀에 사라지지 않게

static var _pattern: ImageTexture
static var _image: Image
static var _job := -1

var _cut := Vector4.ZERO  # 내달은 길 (처음 자리, 끝 자리)
var _cut_k := 0.0
var _cut_keep := 0.0
var _peeking := false
var _from := Vector2.INF  # 터진 데 (없으면 화면 가장자리부터)
## 재기용: 0보다 크면 자료 대신 이 해상도 몫 (HH_SMOKE_RES=0.5).
static var force_res := float(OS.get_environment("HH_SMOKE_RES"))

var _open := 0.0
var _size := Vector2.ZERO  # 지금 그린 반 크기
var _res := 1.0
var _small: SubViewport  # 반 해상도일 때만
var _sheet: Node2D
var _lamp := Vector3.ZERO  # 가장 가까운 불빛 웅덩이 (자리, 반지름)


## 뭉게구름 무늬 한 칸 (이어지는 256²): 엔진 잡음의 둥근 칸을 세 겹 겹치고 살짝 비튼 것. 그림 파일이 아니라 한 번 만들어 쥐고 있는다.
## 판 시작에 뒤 일꾼이 만든다 (FxWarmup.run → warm): 싸움 중에도 판 시작 틀에도 멈칫하지 않게. 아직이면 여기서 기다린다.
static func warm() -> void:
	if _pattern == null and _job < 0:
		_job = WorkerThreadPool.add_task(_bake)


static func pattern() -> ImageTexture:
	if _pattern == null:
		if _job >= 0:
			WorkerThreadPool.wait_for_task_completion(_job)
			_job = -1
		else:
			_bake()
		_pattern = ImageTexture.create_from_image(_image)
		_image = null
	return _pattern


## r = 덩이 높이, g = 빛(왼쪽 위)을 보는 정도 — 빛 쪽으로 조금 떨어진 자리와 견준 값을 미리 담아 화면에서는 한 번만 읽는다.
static func _bake() -> void:
	var n := FastNoiseLite.new()
	n.seed = 5
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN_SQUARED
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	n.frequency = 4.0 / SIDE
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	n.fractal_gain = 0.5
	n.domain_warp_enabled = true
	n.domain_warp_type = FastNoiseLite.DOMAIN_WARP_SIMPLEX
	n.domain_warp_frequency = 5.0 / SIDE
	n.domain_warp_amplitude = 16.0
	var high := n.get_seamless_image(SIDE, SIDE, true).get_data()
	var both := PackedByteArray()
	both.resize(SIDE * SIDE * 2)
	for y in SIDE:
		var up := posmod(y - 12, SIDE) * SIDE
		for x in SIDE:
			var h := high[y * SIDE + x]
			both[(y * SIDE + x) * 2] = h
			both[(y * SIDE + x) * 2 + 1] = clampi(roundi(127.5 + (h - high[up + posmod(x - 6, SIDE)]) * 1.7), 0, 255)
	_image = Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RG8, both)


## 총구: 대장에게서 겨눈 쪽 앞.
static func muzzle(e: Enemy, b: BossDebuffData) -> Vector2:
	return e.global_position + e.attack.aim_dir * b.burst_px + Vector2(0, -50.0)


## 순수: 터진 뒤 t초에 연기가 닿은 반지름 (px).
static func reached(t: float) -> float:
	return SPREAD * 0.45 * (1.0 - exp(-t / 0.45)) + 60.0 + maxf(t - 0.5, 0.0) * SPREAD


func settle(area: PackedVector2Array) -> void:
	super(area)
	if data.burst and is_instance_valid(boss):
		_from = muzzle(boss, data)
		clear = want_clear()  # 넓은 데서 좁아지지 않는다: 터진 연기가 스치고 지나가며 열린다
	if material == null:
		return
	material = data.palette.material(SMOKE)
	(material as ShaderMaterial).set_shader_parameter("puff_tex", pattern())
	_res = force_res if force_res > 0.0 else data.smoke_res
	_size = _half()
	if _res < 0.99:
		_go_small()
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
	return CameraView.half(get_viewport(), cam) + PAD if cam else Vector2(500, 800)


func draw_ahead(area: Rect2) -> void:
	super(area)
	_size = _half().max(_ahead)
	if _small:
		_fit_small()


## 연기 네모를 작은 화면으로 옮기고, 이 노드는 그 그림 한 장만 늘려 건다 (작은 화면의 색은 알파가 이미 곱해져 있다).
func _go_small() -> void:
	_small = SubViewport.new()
	_small.transparent_bg = true
	_small.disable_3d = true
	_small.gui_disable_input = true
	_small.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_sheet = Node2D.new()
	_sheet.material = material
	_sheet.draw.connect(func() -> void: _quad(_sheet, _size))
	_small.add_child(_sheet)
	_fit_small()
	add_child(_small)
	var flat := CanvasItemMaterial.new()
	flat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = flat
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## 작은 화면 크기 = 진짜 화면 px × 몫 (늘어난 논리 px가 아니라 — 0.5면 가로세로 반, 넷에 하나).
func _fit_small() -> void:
	var real := Vector2(get_window().size) * _res
	_small.size = Vector2i((real * _size / (_half() - PAD).max(Vector2.ONE)).ceil()).max(Vector2i(16, 16))
	_sheet.position = Vector2(_small.size) * 0.5
	_sheet.scale = Vector2(_small.size) / (_size * 2.0)
	_sheet.queue_redraw()


func _paint() -> ShaderMaterial:
	return _sheet.material as ShaderMaterial if _sheet else material as ShaderMaterial


func _look() -> void:
	super()
	var m := _paint()
	if m and is_inside_tree() and (_half() - _size).abs()[(_half() - _size).abs().max_axis_index()] > 8.0:  # 접고 펴기·화면 확대가 바뀜: 네모를 다시
		_size = _half()
		if _small:
			_fit_small()
		queue_redraw()
	if m == null or not is_inside_tree():
		return
	if is_instance_valid(player) and player.is_dashing():
		var from := player.dash_start_position()
		var way := (player.global_position - from).normalized()
		var to := player.global_position + way * AHEAD
		_cut = Vector4(from.x, from.y - 40.0, to.x, to.y - 40.0)
		_cut_k = 1.0
		_peeking = false
		_cut_keep = KEEP
	elif _cut_keep > 0.0:
		_cut_keep -= get_physics_process_delta_time()
	elif _cut_k <= 0.0 or _peeking:
		_peek()
	else:
		_cut_k = maxf(_cut_k - get_physics_process_delta_time() / CLOSE, 0.0)
	var burst := _from.is_finite()
	_open = 1.0 if burst and _t < 0.05 else move_toward(_open, (1.0 if burst else clampf(_t / data.rise_time, 0.0, 1.0)) * clampf(left / DRY, 0.0, 1.0), get_physics_process_delta_time() * ROLL)
	m.set_shader_parameter("open_k", _open)
	m.set_shader_parameter("burst", Vector3(_from.x, _from.y, reached(_t)) if burst and _t < 1.5 else Vector3.ZERO)
	m.set_shader_parameter("wash", 1.0 - smoothstep(WASH * 0.4, WASH, _t) if burst else 0.0)
	m.set_shader_parameter("cut", _cut)
	m.set_shader_parameter("cut_k", _cut_k)
	if is_instance_valid(boss):
		m.set_shader_parameter("fire_a", Vector3(boss.global_position.x, boss.global_position.y - 60.0, FIRE_PX))
	m.set_shader_parameter("fire_b", _lamp)


## 아직 앞이 막혀 있나 (내달아 헤친 동안·걷히는 동안은 아니다).
func shut() -> bool:
	return left > DRY and is_instance_valid(player) and not player.is_dashing() and not player.dashed_within(data.dash_clear_time)


## 영웅 앞 연기에 좁은 틈이 벌어졌다 닫힌다 (화살촉과 같은 쪽). 연기를 걷기만 하니 붉은 예고를 새로 가리지 않는다.
func _peek() -> void:
	_peeking = shut() and is_instance_valid(boss) and shows_way()
	_cut_k = lerpf(PEEK_K.x, PEEK_K.y, pow(sin(PI * fposmod(_t / PEEK, 1.0)), 2.0)) * minf(_t / data.rise_time, 1.0) if _peeking else _cut_k  # 못 엿보게 되면 뚝 닫히지 않고 _look이 천천히 닫는다
	if _peeking:
		var h := player.global_position + Vector2(0, -40)
		var way := DashCue.way(boss.global_position, player.global_position, player.move_input)
		_cut = Vector4(h.x + way.x * PEEK_PX.x, h.y + way.y * PEEK_PX.x, h.x + way.x * PEEK_PX.y, h.y + way.y * PEEK_PX.y)


## 네모에 그림을 안 건다: 셰이더가 읽는 잡음과 같은 그림을 걸면 그 그림의 읽기 설정(되풀이·흐린 단계)이 네모 쪽 것으로 바뀌어
## 연기가 줄로 번지고 금 간 돌처럼 날카로워졌다 (12-24).
func _draw() -> void:
	if material == null:
		return
	if _small:
		draw_texture_rect(_small.get_texture(), Rect2(-_size, _size * 2.0), false)
	else:
		_quad(self, _size)


static func _quad(c: CanvasItem, s: Vector2) -> void:
	var quad := PackedVector2Array([-s, Vector2(s.x, -s.y), s, Vector2(-s.x, s.y)])
	c.draw_polygon(quad, PackedColorArray([Color.WHITE]), quad)
