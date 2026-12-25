class_name RisingRockFx
extends Node2D
## 뇌진격 몰아치기 '치솟는 바위'의 그림 (32): 바깥에서 가장 센 적의 발밑으로 달려드는 금 + 그 뒤에서 한 번 솟는 모난 바위.
## 그리기 둘 (금 띠 한 묶음, 바위 그물 하나). 모두 몸 아래 층: 바위는 적의 등 뒤로 솟아 어깨와 머리 위로 보이고 몸을 덮지 않는다.
## 시간은 게임 시간이라 멈칫에 같이 선다. 그림뿐, 판정·피해는 RisingRockRun.

const SHADER := preload("res://shaders/gw_rising_rock.gdshader")
const UP := 0.09     ## 바위가 다 솟는 시간 (초)
const STAND := 0.42  ## 솟은 채 서 있는 시간
const SINK := 0.3    ## 다시 가라앉는 시간
const MIN_CRACKS := 5
const JOINTS := 7
const CRACK_W := 30.0
const TALL := 1.3    ## 바위 높이 = 적 키의 이 배
const STOUT := 0.62  ## 바위 반 너비 = 적 키의 이 배

## 바위 조각: 윤곽 (x 반 너비 몫, y 높이 몫)과 가르는 등줄기. 왼쪽 면이 빛을 받는다. 첫째가 큰 바위, 뒤 둘은 곁에 비스듬히.
const SHARDS := [
	{"left": [Vector2(-0.52, 0.0), Vector2(-0.6, 0.3), Vector2(-0.36, 0.62), Vector2(-0.3, 0.86)], "tip": Vector2(0.06, 1.0),
		"right": [Vector2(0.34, 0.74), Vector2(0.44, 0.42), Vector2(0.62, 0.22), Vector2(0.55, 0.0)], "ridge": [Vector2(-0.02, 0.6), Vector2(0.14, 0.28), Vector2(0.04, 0.0)], "late": 0.0},
	{"left": [Vector2(-0.98, 0.0), Vector2(-1.12, 0.26)], "tip": Vector2(-1.02, 0.56),
		"right": [Vector2(-0.7, 0.34), Vector2(-0.44, 0.0)], "ridge": [Vector2(-0.88, 0.26), Vector2(-0.74, 0.0)], "late": 0.35},
	{"left": [Vector2(0.4, 0.0), Vector2(0.6, 0.3)], "tip": Vector2(0.94, 0.46),
		"right": [Vector2(1.06, 0.2), Vector2(1.0, 0.0)], "ridge": [Vector2(0.84, 0.22), Vector2(0.72, 0.0)], "late": 0.5},
]

var foe: Enemy
var gather := 0.35  ## 금이 다 모여드는 시간
var tall := 90.0
var data: EarthCrackData
var _paths: Array[PackedVector2Array] = []  # 바깥 끝 → 발밑 (노드 = 발밑이 원점)
var _t := 0.0
var _storm: GwStorm
var _stopped := false
var _rock: Node2D
var _mat: ShaderMaterial


## tips = 첫 내리찍기 금의 끝들 (세계 좌표): 거기서 이어 돌아온다.
static func spawn(ctx: SkillContext, d: EarthCrackData, p_foe: Enemy, center: Vector2, reach: float, tips: PackedVector2Array, time: float) -> RisingRockFx:
	if d == null or d.crack_tex == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := RisingRockFx.new()
	fx.foe = p_foe
	fx.data = d
	fx.gather = maxf(time, 0.01)
	fx.tall = clampf(-GuardIcon.head_top(p_foe, GuardIconData.get_default()), 60.0, 210.0) * TALL
	var at := p_foe.global_position
	fx._paths = plan(at, center, reach, tips, VfxRng.i())
	var f := Feedback.instance
	fx.z_as_relative = false
	fx.z_index = f.feel.skill_art_z if f and f.feel else 0
	fx._storm = GwStorm.of(ctx.fx) if is_instance_valid(ctx.fx) else null
	ctx.add_to_world(fx, at)
	return fx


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
	if _t < gather and is_instance_valid(foe):
		global_position = foe.global_position  # 솟을 때까지 발밑을 따라간다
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
	(_rock as MeshInstance2D).mesh = mesh(tall)
	_rock.material = _mat
	_rock.position = Vector2(0, -6)  # 발보다 조금 뒤
	add_child(_rock)
	if is_instance_valid(_storm):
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
		var n := (pts[j + 1] - pts[j]).normalized().orthogonal() * CRACK_W * 0.5 * lerpf(0.45, 1.0, f / segs)
		s.pair(at - n, at + n, 1.0 - f / segs, tint, tint)
		if float(i) >= shown:
			break


## 바위 그물: 조각마다 먹 테 → 빛 면 → 그늘 면. COLOR.r = 밝기 (0 = 먹 테), g = 늦게 솟는 몫. UV = 땅에서 잰 px.
static func mesh(h: float) -> ArrayMesh:
	var w := h * STOUT / TALL
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for n in [1, 2, 0]:  # 곁 조각이 먼저, 큰 바위가 그 앞
		var sh: Dictionary = SHARDS[n]
		var late: float = sh["late"]
		var left := PackedVector2Array(sh["left"])
		var right := PackedVector2Array(sh["right"])
		var tip: Vector2 = sh["tip"]
		var ridge := PackedVector2Array([tip])
		ridge.append_array(PackedVector2Array(sh["ridge"]))
		var rim := left.duplicate()
		rim.append(tip)
		rim.append_array(right)
		var mid := Vector2.ZERO
		for p in rim:
			mid += p / rim.size()
		for i in rim.size() - 1:  # 먹 테: 윤곽을 바깥으로 3.5px 민 부채
			var a := _px(rim[i], w, h)
			var b := _px(rim[i + 1], w, h)
			var c := _px(mid, w, h)
			_tri(pts, cols, c, a + (a - c).normalized() * 3.5, b + (b - c).normalized() * 3.5, 0.0, late)
		left.append(tip)
		var lit := [0.62, 0.8, 0.95, 0.86]
		for i in left.size() - 1:
			_face(pts, cols, left[i], left[i + 1], ridge, w, h, lit[i % lit.size()], late)
		var dark := [0.46, 0.34, 0.42, 0.28]
		right.insert(0, tip)
		for i in right.size() - 1:
			_face(pts, cols, right[i], right[i + 1], ridge, w, h, dark[i % dark.size()], late)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	for p in pts:
		v.append(Vector3(p.x, p.y, 0.0))
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = pts
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _px(p: Vector2, w: float, h: float) -> Vector2:
	return Vector2(p.x * w, -p.y * h)


## 윤곽 한 마디(a→b)에서 등줄기까지의 면: 사각 하나 (삼각형 둘).
static func _face(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, ridge: PackedVector2Array, w: float, h: float, shade: float, late: float) -> void:
	var ra := _px(_on(ridge, a.y), w, h)
	var rb := _px(_on(ridge, b.y), w, h)
	var pa := _px(a, w, h)
	var pb := _px(b, w, h)
	_tri(pts, cols, pa, pb, ra, shade, late)
	_tri(pts, cols, pb, rb, ra, shade * 0.92, late)


## 등줄기에서 높이 y인 자리 (ridge는 위 → 아래).
static func _on(ridge: PackedVector2Array, y: float) -> Vector2:
	for i in ridge.size() - 1:
		if y <= ridge[i].y and y >= ridge[i + 1].y:
			return ridge[i].lerp(ridge[i + 1], inverse_lerp(ridge[i].y, ridge[i + 1].y, y))
	return ridge[ridge.size() - 1]


static func _tri(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Vector2, shade: float, late: float) -> void:
	for p: Vector2 in [a, b, c]:
		pts.append(p)
		cols.append(Color(shade, late, 0.0, 1.0))
