class_name GwQuakeGround
extends Node2D
## 정복자의 일격이 찍은 땅 (30, 사용자 12-25 "번개가 너무 많아서 일부러 지진만"): 맞는 넓이를 지진의 말로 보인다.
## 둘뿐이다: 판으로 갈라져 눌린 땅 · 바깥으로 밀려나는 낮은 흙먼지 (30의 갈색 흙덩이는 뺐다, 12-26). 노란빛·번개·고리 없음 (어두운 바닥만 금의 턱이 쿵에 옅은 금빛, 37).
## 한 번 그리기 (그물 하나 + gw_quake_plate 셰이더). 도장(VfxDecals)과 적보다 아래. 그림뿐, 판정·피해는 ConquerorSkill.
## 쿵마다 beat(k): k 0 = 첫 쿵 → 1 = 쾅. 갈수록 멀리(쾅에 맞는 끝까지) 넓게 벌어진다. 시간은 게임 시간이라 멈칫에 같이 선다.

const SHADER := preload("res://shaders/gw_quake_plate.gdshader")
const HOLD := 0.55  ## 마지막 쿵 뒤 버티는 시간 (초)
const LIFE := 1.2   ## 마지막 쿵 뒤 다 사라지는 때
const SPREAD := 0.07  ## 갈라짐이 다음 끝까지 달리는 시간
const STAGES := 5
const PUFFS := [3, 3, 7]  ## 박자마다 흙먼지 수 (첫 쿵, 가운데 쿵, 쾅)

var center := Vector2.ZERO
var reach := 0.0
var front := 0.0
var mark := 0.0  # 갈라진 무늬의 씨앗 (GwQuakeCells가 같은 칸을 되짚는다)
var _from := 0.0
var _to := 0.0
var _open := 0.0
var _since := 0.0
var _ages := Vector3(-1, -1, -1)  # 박자(첫 쿵, 가운데, 쾅)마다 마지막으로 울린 뒤
var _heave_at := -1.0  # 이어 솟기 시작한 때 (_since), 아직이면 음수
var _heave_time := 0.0
var _lean_at := -1.0  # 판이 한 곳(옥새)으로 기울기 시작한 때
var _lean_time := 0.0
var _lean_hard := 1.0
var _keep := 0.0  # 짝패 무너지는 땅: 뇌진격을 기다리며 남는 시간 (다시 울려도 그대로)
var _over: Array = []  # 금이 밑으로 지나는 물건 [그림, 네모 (세계 좌표), …, 아직 있나]
var _over_n := -1
var _stay := 0.0  # 솟는 동안 더 버티는 시간 (그만둬도 남아서 천천히 걷힌다)


## 이 자리의 땅에 쿵 하나 (아직 남아 있으면 그 땅이 다시 울린다: 거듭 쿵·되찍기가 같은 금). fx가 없으면 아무 일도 안 한다.
static func stamp(fx: Node, at: Vector2, hit_reach: float, k: float, stage: int, loose: bool = false) -> GwQuakeGround:
	if fx == null or not fx.is_inside_tree():
		return null
	var decals := _decals()
	var host: Node = decals.get_parent() if decals else fx
	var g := find(fx, at, hit_reach)
	if g == null:
		g = GwQuakeGround.new()
		g.center = at
		g.reach = hit_reach
		g._dress(clampi(stage, 0, STAGES - 1), loose)
		g.pass_under(GroundThings.pictures(fx.get_parent()))
		host.add_child(g)
		if decals:  # 도장보다 먼저 그린다
			g.z_as_relative = decals.z_as_relative
			g.z_index = decals.z_index
			host.move_child(g, decals.get_index())
		g.global_position = at
	g.beat(k)
	return g


static func _decals() -> Node2D:
	var f := Feedback.instance
	return f.decals if f and is_instance_valid(f.decals) and f.decals.is_inside_tree() else null


## 이 자리에 아직 남아 있는 땅 (없으면 null).
static func find(fx: Node, at: Vector2, hit_reach: float) -> GwQuakeGround:
	var decals := _decals()
	var host: Node = decals.get_parent() if decals else fx
	var g: GwQuakeGround = null
	for c in host.get_children():
		if c is GwQuakeGround and not c.is_queued_for_deletion() and c.center.is_equal_approx(at) and is_equal_approx(c.reach, hit_reach):
			g = c
	return g


## 갈라진 판이 가운데서 맞는 끝까지 time초에 걸쳐 이어 솟는다 (정복자 완성).
func heave(time: float) -> void:
	_heave_at = _since
	_heave_time = maxf(time, 0.01)
	_stay = maxf(_heave_at + _heave_time - 0.3, 0.0)
	_show()


## 옥새가 at에 박힌다 (깊은 옥새): 둘레의 판이 튀어 올랐다 앉으며 time초에 걸쳐 그쪽으로 기운다 (hard = 기우는 세기).
func lean_to(at: Vector2, time: float, hard: float = 1.0) -> void:
	_lean_hard = hard
	_lean_at = _since
	_lean_time = maxf(time, 0.01)
	_stay = maxf(time + 0.35, _stay)
	(material as ShaderMaterial).set_shader_parameter("sink_at", at - center)
	_show()


## 한가운데에 한 변 side의 옥새가 찍혔다: 그 안은 비우고, 금은 옥새 네모에서 바깥으로 뻗는다.
func seal(side: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("seal", side * 0.5)
	seal_gone(0.0)


## 옥새가 걷힌 몫 (1 = 다 걷혔다).
func seal_gone(k: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("seal_gone", k)


## 갈라진 채 sec초 더 남는다 (짝패 무너지는 땅).
func keep(sec: float) -> void:
	_keep = _since + maxf(sec, 0.0)


## 지금부터 sec초는 걷히기 시작하지 않는다 (그 위에서 조각이 들렸다 앉는 동안). 기다림(keep)이 끝나도 남는다.
func linger(sec: float) -> void:
	_stay = maxf(_since + sec - HOLD, _stay)
	_show()


## 이 물건들(GroundThings.pictures) 위로는 금을 긋지 않는다: 걸친 것 가운데 큰 넷. 물건을 덧그리지 않으니 층도 그리는 수도 그대로 (메인 12-30, 노량 큰북).
func pass_under(things: Array) -> void:
	_over = things.filter(func(p: Array) -> bool:
		var r := p[1] as Rect2
		return center.distance_to(center.clamp(r.position, r.end)) < reach)
	_over.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Rect2).get_area() > (b[1] as Rect2).get_area())
	_over_n = -1
	_pass()


## 깨진 단지는 뺀다. 달라졌을 때만 셰이더에 넘긴다.
func _pass() -> void:
	_over = _over.filter(func(p: Array) -> bool: return not (p[4] as Callable).is_valid() or p[4].call())
	if _over.size() == _over_n:
		return
	_over_n = _over.size()
	var m := material as ShaderMaterial
	var boxes := PackedVector4Array()
	for i in 4:
		var r := _over[i][1] as Rect2 if i < _over_n else Rect2()
		boxes.append(Vector4(r.position.x - center.x, r.position.y - center.y, r.size.x, r.size.y))
		m.set_shader_parameter("over_" + "abcd"[i], _over[i][0] if i < _over_n else null)
	m.set_shader_parameter("over_box", boxes)


## 기다림이 끝났다: 지금부터 보통처럼 걷힌다.
func release() -> void:
	if _keep > 0.0:
		_keep = maxf(_since - HOLD, 0.0)
		_show()


## 솟다가 그만둔다 (구역 넘기).
func calm() -> void:
	_heave_at = -1.0
	_show()


## 솟는 앞이 나간 데까지 (맞는 끝 = 1, 아직이면 음수).
func wave() -> float:
	return (_since - _heave_at) / _heave_time if _heave_at >= 0.0 else -1.0


## 판 시작 예열: 작게 한 번 그려 셰이더를 미리 짠다 (GwStorm.warm과 같은 자리).
static func warm(parent: Node) -> void:
	var g := GwQuakeGround.new()
	g.reach = 40.0
	g._dress(0)
	parent.add_child(g)
	g.beat(1.0)


## loose = 조각이 들리는 땅(번지는 땅, 완성, 짝패 무너지는 땅)의 칸 (GwQuakeCells). 다른 땅은 예전 칸 그대로.
func _dress(stage: int, loose: bool = false) -> void:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("reach", reach)
	mark = VfxRng.f()
	m.set_shader_parameter("seed", mark)
	m.set_shader_parameter("loose", 1.0 if loose else 0.0)
	m.set_shader_parameter("hold", HOLD)
	m.set_shader_parameter("power", 0.85 + 0.12 * stage)
	material = m


func beat(k: float) -> void:
	_lean_at = -1.0
	_heave_at = -1.0  # 같은 자리에 새로 내리찍으면 앞의 솟음은 끝
	_stay = 0.0
	_from = front
	_to = maxf(front, lerpf(0.55, 1.0, clampf(k, 0.0, 1.0)))
	_open = maxf(_open, lerpf(0.4, 1.0, clampf(k, 0.0, 1.0)))
	_since = 0.0
	var slot := 2 if k >= 1.0 else (0 if k <= 0.0 else 1)
	_ages[slot] = 0.0
	(material as ShaderMaterial).set_shader_parameter("night", 1.0 if TelegraphStyleData.default().dark_floor() else 0.0)
	_show()


func _process(delta: float) -> void:
	_since += delta
	for i in 3:
		if _ages[i] >= 0.0:
			_ages[i] += delta
	if _since >= LIFE + maxf(_stay, _keep):  # 쾅이 안 와도 (구역 넘기) 옅어지며 사라진다
		queue_free()
		return
	if _over_n > 0:
		_pass()
	_show()


func _show() -> void:
	front = lerpf(_from, _to, clampf(_since / SPREAD, 0.0, 1.0))
	var m := material as ShaderMaterial
	m.set_shader_parameter("front", front)
	m.set_shader_parameter("open", _open)
	m.set_shader_parameter("beat_age", _ages)
	m.set_shader_parameter("rest", _since)
	m.set_shader_parameter("wave", wave())
	m.set_shader_parameter("sink", _lean_hard * clampf((_since - _lean_at) / _lean_time, 0.0, 1.0) if _lean_at >= 0.0 else 0.0)
	m.set_shader_parameter("spring", _since - _lean_at if _lean_at >= 0.0 else -1.0)
	m.set_shader_parameter("hold", HOLD + maxf(_stay, _keep))


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	_poly(Vector2.ZERO, _box(Vector2.ONE * reach * 1.03), Color(0, 0, 0), pts, uvs, cols, idx)
	for slot in 3:
		var n: int = PUFFS[slot]
		for i in n:
			var way := Vector2.from_angle(TAU * (i + slot * 0.37 + VfxRng.range_f(-0.25, 0.25)) / n)
			var at := way * reach * (lerpf(0.34, 0.66, slot * 0.5) + VfxRng.range_f(-0.05, 0.05))
			_poly(at, _box(Vector2(58, 30)), Color(0.25, VfxRng.f(), slot * 0.5), pts, uvs, cols, idx)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


static func _box(half: Vector2) -> PackedVector2Array:
	return PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])


static func _poly(at: Vector2, shape: PackedVector2Array, c: Color, pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var n := pts.size()
	for p in shape:
		pts.append(at + p)
		uvs.append(p)
		cols.append(c)
	for j in range(1, shape.size() - 1):
		idx.append_array([n, n + j, n + j + 1])
