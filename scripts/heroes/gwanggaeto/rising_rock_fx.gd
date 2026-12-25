class_name RisingRockFx
extends Node2D
## 뇌진격 몰아치기 '치솟는 바위'의 그림 (32): 바깥에서 가장 센 적의 발밑으로 달려드는 금 + 그 뒤에서 한 번 솟는 모난 바위.
## 그리기 둘 (금 띠 한 묶음, 바위 그물 하나). 모두 몸 아래 층: 바위는 적의 등 뒤로 솟아 어깨와 머리 위로 보이고 몸을 덮지 않는다.
## 시간은 게임 시간이라 멈칫에 같이 선다. 그림뿐, 판정·피해는 RisingRockRun.

const SHADER := preload("res://shaders/gw_rising_rock.gdshader")
const UP := 0.09     ## 바위가 다 솟는 시간 (초)
const STAND := 0.42  ## 솟은 채 서 있는 시간
const SINK := 0.3    ## 다시 가라앉는 시간
const SHIFT := 1600.0  ## 다시 고른 자리로 금이 옮겨 가는 빠르기 (px/초)
const MIN_CRACKS := 5
const JOINTS := 7
const CRACK_W := 46.0
const TALL := 1.7   ## 바위 높이 = 적 키의 이 배
const LEAST := 92.0  ## 졸병에게도 중장에게 솟는 크기로
const ROCK := preload("res://assets/props/manchuria/rock_sharp.png")  ## 만주 무대의 뾰족한 바위 그림 (풀은 도려 쓴다)
## 그림에서 바위만 도린 윤곽 (그림 px)과 땅 높이·가운데·옆으로 줄이는 몫 (더 곧추선 모습).
const CUT := [Vector2(40, 114), Vector2(56, 96), Vector2(70, 66), Vector2(82, 44), Vector2(98, 26), Vector2(114, 9), Vector2(137, 0), Vector2(143, 10), Vector2(147, 26),
	Vector2(148, 42), Vector2(163, 34), Vector2(171, 52), Vector2(173, 68), Vector2(152, 66), Vector2(137, 70), Vector2(122, 86), Vector2(104, 96), Vector2(86, 106), Vector2(70, 114)]
const FOOT := 96.0
const MID := 116.0
const LEAN := 0.86
## 바위 셋 [옆 자리 (높이의 몫, 음수 = 왼쪽), 크기, 뒤집기, 늦게 솟는 몫]: 뒤의 둘이 먼저 그려지고 큰 바위가 그 앞.
const SHARDS := [[0.42, 0.56, -1.0, 0.4], [-0.44, 0.42, 1.0, 0.55], [0.0, 1.0, 1.0, 0.0]]

var foe: Enemy
var spot := Vector2.ZERO  # 솟을 자리: 고른 순간의 발밑 (뛰어 나가면 빗나간다)
var gather := 0.35  ## 금이 다 모여드는 시간
var tall := 90.0
var data: EarthCrackData
var _paths: Array[PackedVector2Array] = []  # 바깥 끝 → 발밑 (노드 = 발밑이 원점)
var _t := 0.0
var _storm: GwStorm
var _stopped := false
var _rock: MeshInstance2D
var _mat: ShaderMaterial


## tips = 첫 내리찍기 금의 끝들 (세계 좌표): 거기서 이어 돌아온다.
static func spawn(ctx: SkillContext, d: EarthCrackData, p_foe: Enemy, center: Vector2, reach: float, tips: PackedVector2Array, time: float) -> RisingRockFx:
	if d == null or d.crack_tex == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := RisingRockFx.new()
	fx.data = d
	fx.gather = maxf(time, 0.01)
	fx.aim(p_foe)
	var at := p_foe.global_position
	fx._paths = plan(at, center, reach, tips, VfxRng.i())
	fx._storm = GwStorm.of(ctx.fx) if is_instance_valid(ctx.fx) else null
	ctx.add_to_world(fx, at)
	return fx


## 맞을 적 (고른 적이 먼저 쓰러지면 다시): 바위 크기도 그 적에게 맞추고, 금은 SHIFT 빠르기로 옮겨 간다.
func aim(p_foe: Enemy) -> void:
	foe = p_foe
	spot = p_foe.global_position
	tall = clampf(-GuardIcon.head_top(p_foe, GuardIconData.get_default()), LEAST, 210.0) * TALL


## 판 시작 예열: 바위를 작게 한 번 그려 셰이더를 미리 짠다 (GwStorm.warm과 같은 자리).
static func warm(parent: Node) -> void:
	var fx := RisingRockFx.new()
	fx.tall = 40.0
	fx._t = fx.gather
	parent.add_child(fx)
	fx._burst()


## 모여드는 금의 길 (순수, 시험): 앞 금의 끝에서 떠나 at으로. 모자라면 둘레를 고르게 채운다. at에서 너무 가까운 끝은 뺀다 (짧은 토막).
static func plan(at: Vector2, center: Vector2, reach: float, tips: PackedVector2Array, seed: int) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var from := PackedVector2Array()
	for p in tips:
		if p.distance_to(at) > reach * 0.4:
			from.append(p)
	var turn := rng.randf() * TAU
	for i in MIN_CRACKS * 2:
		if from.size() >= MIN_CRACKS:
			break
		var p := center + Vector2.from_angle(turn + TAU * i * 0.382) * reach * 0.96
		if p.distance_to(at) > reach * 0.4:
			from.append(p)
	var out: Array[PackedVector2Array] = []
	for p in from:
		var way := at - p
		var side := way.orthogonal().normalized()
		var bow := rng.randf_range(-0.16, 0.16) * way.length()  # 곧은 바퀴살이 되지 않게 저마다 휜다
		var pts := PackedVector2Array()
		for j in JOINTS + 1:
			var k := float(j) / JOINTS
			var jag := rng.randf_range(-11.0, 11.0) if j > 0 and j < JOINTS else 0.0
			pts.append(p - at + way * k + side * (bow * sin(PI * k) + jag))
		out.append(pts)
	return out


## 그만둔다 (구역 넘기): 아직 안 솟았으면 솟지 않고 금만 걷힌다.
func calm() -> void:
	if _t < gather:
		_stopped = true
		_t = gather + UP + STAND


func life() -> float:
	return gather + UP + STAND + SINK


## 바위가 솟은 몫 (0 = 땅속, 1 = 다 솟음. 처음에 조금 넘쳤다 앉는다).
static func risen(t: float) -> float:
	if t <= 0.0:
		return 0.0
	var k := minf(t / UP, 1.0)
	return 1.0 - pow(1.0 - k, 3.0) + 0.07 * sin(PI * clampf((t - UP * 0.6) / 0.12, 0.0, 1.0))


func _process(delta: float) -> void:
	var was := _t
	_t += delta
	if _t < gather and foe != null:
		global_position = global_position.move_toward(spot, SHIFT * delta)
	if was < gather and _t >= gather and not _stopped and foe != null:
		global_position = spot
	if was < gather and _t >= gather and not _stopped:
		_burst()
	if _mat:
		var t := _t - gather
		_mat.set_shader_parameter("up", risen(t))
		_mat.set_shader_parameter("sink", clampf((t - UP - STAND) / SINK, 0.0, 1.0))
	if _t >= life():
		queue_free()
	queue_redraw()


func _burst() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_mat.set_shader_parameter("seed", VfxRng.f())
	_mat.set_shader_parameter("tall", tall)
	_rock = MeshInstance2D.new()
	_rock.mesh = mesh(tall)
	_rock.texture = ROCK
	_rock.material = _mat
	_rock.position = Vector2(0, 5)  # 발밑에서 (몸 아래 층이라 몸은 안 덮는다)
	add_child(_rock)
	if is_instance_valid(_storm):
		_storm.rocks(global_position, tall * 0.5, 7, 0.55, 0.9)  # 밀려 올라온 흙과 돌
		for i in 4:  # 발 둘레로 튀는 잔돌 (몸 위로 날지 않게 양옆에서)
			_storm.rock(global_position + Vector2((1.0 if i % 2 == 0 else -1.0) * tall * VfxRng.range_f(0.45, 0.7), VfxRng.range_f(-4.0, 10.0)), 0.6)


func _draw() -> void:
	var k := clampf(_t / gather, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	if data == null:
		return
	var fade := 1.0 - clampf((_t - gather - UP - STAND * 0.4) / 0.3, 0.0, 1.0)
	if fade <= 0.0:
		return
	var tint := Color(data.tint, data.tint.a * fade)
	var s := BrushStrip.new()
	for pts in _paths:
		_strip(s, pts, k, tint)
	s.flush(self, data.crack_tex)


## 바깥 끝에서 발밑까지 k만큼 자란 금. 발밑이 굵다 (그림의 밑동이 발밑 쪽).
func _strip(s: BrushStrip, pts: PackedVector2Array, k: float, tint: Color) -> void:
	var segs := pts.size() - 1
	var shown := k * segs
	s.cut()
	for i in segs + 1:
		var f := minf(float(i), shown)
		var j := clampi(int(f), 0, segs - 1)
		var at := pts[j].lerp(pts[j + 1], f - j)
		var n := (pts[j + 1] - pts[j]).normalized().orthogonal() * CRACK_W * 0.5 * lerpf(0.55, 1.0, f / segs)
		s.pair(at - n, at + n, 1.0 - f / segs, tint, tint)
		if float(i) >= shown:
			break


## 바위 그물: 도린 그림 셋을 한 그물로 (그리기 하나). COLOR.r = 늦게 솟는 몫, UV = 그림 자리.
static func mesh(h: float) -> ArrayMesh:
	var cut := PackedVector2Array(CUT)
	var tris := Geometry2D.triangulate_polygon(cut)
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var size := ROCK.get_size()
	for sh: Array in SHARDS:
		var from := pts.size()
		var k: float = h / FOOT * float(sh[1])
		for p in cut:
			pts.append(Vector3(h * float(sh[0]) + (p.x - MID) * k * LEAN * float(sh[2]), (p.y - FOOT) * k, 0.0))
			uvs.append(p / size)
			cols.append(Color(float(sh[3]), 0.0, 0.0, 1.0))
		for t in tris:
			idx.append(from + t)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
