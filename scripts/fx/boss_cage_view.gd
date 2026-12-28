class_name BossCageView
extends Node2D
## 방패 우리 그림 (29, BossCage): 큰 쇠 방패가 위에서 차례로 떨어져 박히고 → 맞으면 번쩍·금 → 넘어지면 바깥으로 눕는다. 풀리면 모두 바깥으로 눕는다.
## 36 (한 방의 박자): 뒤쪽 방패는 치기 DROP초 전에 떨어지기 시작해 맞는 틀에 박히고, 앞쪽(예고 원과 영웅을 가리는 쪽)은 맞는 틀부터 뒤따라 쾅쾅 닫힌다.
##   안 맞았으면 떨어진 방패만 박히자마자 바깥으로 눕는다 (아무것도 안 막는다). 가두는 때·예고 길이는 그대로.
## 그림 없이 셰이더 하나 (cage_shield), 그리기 셋: 몸 뒤 방패 · 몸 앞 방패 · 틈을 가리키는 붓 화살촉.

const SHADER := preload("res://shaders/cage_shield.gdshader")
const TALL := 116.0
const DROP := 0.13  ## 떨어지는 시간
const LAG := 0.016  ## 방패마다 늦게
const FRONT := Vector2(0.05, 0.012)  ## 앞쪽 방패: 떨어지는 시간 · 하나마다 늦게 (맞는 틀부터)
const DUST_TIME := 0.42
const FROM := 330.0  ## 떨어지는 높이
const TOPPLE := 0.34
const THIN := 0.5  ## 옆을 보는 방패의 가장 좁은 폭 몫
const ARROW := Color(0.98, 0.98, 0.94, 0.95)
const ARROW_INK := Color(0.05, 0.06, 0.09, 0.75)
const ARROW_PX := 86.0
const ARROW_OUT := Vector2(1.12, 1.36)  ## 화살촉이 오가는 자리 (우리 반지름의 배): 틈 바로 바깥
const ARROW_HEAD_ROOM := 40.0  ## 위쪽 틈이면 머리를 비켜 더 멀리

static var _mat: ShaderMaterial

var cage: BossCage
var hero: WeakRef
var boss: WeakRef
var hint: HintRule
var _front: Node2D
var _arrow: Node2D
var _t := 0.0
var _serial := 0
var _shut := false
var _fell := PackedFloat32Array()  # 방패마다 넘어지기 시작한 때 (-1 = 서 있음)
var _hit := PackedFloat32Array()  # 마지막 맞은 때
var _thud := false
var _rang := false
var _gone := -1.0
var _led := false  # 치기 전부터 떨어지는 중


static func material_of() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	return _mat


static func make(e: Enemy) -> BossCageView:
	if e.get_parent() == null:
		return null
	var v := BossCageView.new()
	v.boss = weakref(e)
	v._serial = e.attack.windup_serial
	v.material = material_of()
	v._front = Node2D.new()
	v._front.material = v.material
	v._front.z_as_relative = false
	v._front.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	v._front.draw.connect(v._paint.bind(v._front, true))
	v._arrow = Node2D.new()
	v._arrow.z_as_relative = false
	v._arrow.z_index = 7
	v._arrow.draw.connect(v._draw_arrow)
	v.add_child(v._front)
	v.add_child(v._arrow)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 같은 층에서 몸보다 먼저 = 몸 뒤
	v.global_position = Vector2.ZERO
	return v


## 가뒀다.
func shut(c: BossCage, p: Player) -> void:
	cage = c
	hero = weakref(p)
	hint = BossDebuff.hint(boss.get_ref() as Enemy)
	_t = DROP if _led else 0.0
	_shut = true
	_clear_marks()


func _clear_marks() -> void:
	_fell.clear()
	_hit.clear()
	for i in cage.angles.size():
		_fell.append(-1.0)
		_hit.append(-9.0)


## 치기 DROP초 전: 맞으면 설 자리로 뒤쪽 방패가 떨어지기 시작한다.
func _lead(e: Enemy) -> void:
	var p := MetaRef.valid(e.target) as Player
	var a := e.attack
	if p == null or a.data.debuff == null or StrikeLeadData.skips(e, a.data) or a.strike_left() > DROP \
			or p.global_position.distance_to(a.target_point) >= a.data.debuff.cage_px:  # 멀리 비킨 영웅에게는 안 떨어진다
		return
	cage = BossCage.new()
	cage.plan(e, a.data.debuff, p, int(e.get_meta(BossDebuff.SERIAL, 0)) + 1)
	_led = true
	_t = DROP - a.strike_left()
	_clear_marks()


## 방패 i가 떨어지기 시작하는 때 · 떨어지는 시간.
func _fall_of(i: int) -> Vector2:
	if not _led:
		return Vector2(LAG * i, DROP)
	return Vector2(DROP + FRONT.y * i, FRONT.x) if sin(cage.angles[i]) > 0.0 else Vector2(0.0, DROP)


## 안 맞았다: 아직 안 떨어진 방패는 안 떨어지고, 떨어진 것은 박히자마자 눕는다.
func miss(_at: Vector2) -> void:
	if _shut:
		return
	if not _led:
		queue_free()
		return
	_t = DROP
	_shut = true
	_gone = _t
	for i in _fell.size():
		_fell[i] = _t + 0.03 if _fall_of(i).x < _t else -99.0


## 방패 i가 맞았다 (down = 넘어짐).
func dent(i: int, down: bool) -> void:
	_hit[i] = _t
	if down and _fell[i] < 0.0:
		_fell[i] = _t
	if Feedback.instance:
		Feedback.instance.play(&"mat_blade", 0.0, 0.8 if down else 1.25)
		Feedback.instance.add_trauma(0.3 if down else 0.12, Vector2.from_angle(cage.angles[i]))


## 풀렸다: 남은 방패가 차례로 바깥으로 눕는다.
func open() -> void:
	if _gone >= 0.0:
		return
	_gone = _t
	for i in _fell.size():
		if _fell[i] < 0.0:
			_fell[i] = _t + 0.012 * i


func _process(delta: float) -> void:
	_t += delta
	if not _shut:
		var e := boss.get_ref() as Enemy
		if e == null or e.attack == null or (e.attack.state != EnemyAttack.State.WINDUP and (_t > 0.1 or _led)) or e.attack.windup_serial != _serial:
			queue_free()
			return
		if not _led:
			_lead(e)
		elif cage:
			queue_redraw()
		return
	if not _thud and _t >= DROP:
		_thud = true
		if Feedback.instance:
			Feedback.instance.add_trauma(0.45, Vector2.DOWN)
	if not _rang and _t >= DROP + (FRONT.x if _led else 0.0):  # 내려찍는 소리 다음에 방패 닫히는 소리
		_rang = true
		if Feedback.instance and _gone < 0.0:
			Feedback.instance.play(&"e_heavy", 0.0, 0.8)
	if boss.get_ref() == null:
		open()
	if _gone >= 0.0 and _t - _gone > TOPPLE + 0.15:
		queue_free()
		return
	_front.z_index = _front_z()
	queue_redraw()
	_front.queue_redraw()
	_arrow.queue_redraw()


## 앞쪽 방패 층: 보통은 몸 위(7). 대장이 우리보다 앞(아래)에 서면 대장 몸 아래로 (HeroOcclusion이 올린 층과 같게, 나무 순서로 대장이 위).
func _front_z() -> int:
	var e := boss.get_ref() as Enemy
	if e == null or e.sprite == null or cage == null or e.global_position.y < cage.center.y + cage.d.cage_px:
		return 7
	return mini(e.z_index + e.sprite.z_index, 7)


func _draw() -> void:
	_paint(self, false)


## 방패들을 삼각형 한 묶음으로. front = 가운데보다 앞(아래)에 선 것.
func _paint(c: CanvasItem, front: bool) -> void:
	if cage == null:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var order := range(cage.angles.size())
	order.sort_custom(func(a: int, b: int) -> bool: return sin(cage.angles[a]) < sin(cage.angles[b]))
	for i: int in order:
		var way := Vector2.from_angle(cage.angles[i])
		if (way.y > 0.0) != front:
			continue
		var fall := clampf((_t - _fell[i]) / TOPPLE, 0.0, 1.0) if _fell[i] >= 0.0 else 0.0
		if fall >= 1.0:
			continue
		var when := _fall_of(i)
		var k := clampf((_t - when.x) / when.y, 0.0, 1.0)
		var foot := cage.center + way * cage.d.cage_px + Vector2(0, -FROM * (1.0 - k * k))
		var tan := way.orthogonal()
		if tan.x < 0.0:
			tan = -tan
		var half := Vector2(maxf(tan.x, THIN), tan.y * 0.55) * cage.d.cage_px * cage.step * 0.58
		var jolt := exp(-(_t - _hit[i]) * 16.0) if _t > _hit[i] else 0.0
		var lean := ease(fall, 2.2) * PI * 0.47
		var up := Vector2(0, -TALL * cos(lean)) + way * Vector2(1.0, 0.7) * TALL * sin(lean) + way * (9.0 + 11.0 * jolt)
		var full := maxf(BossDebuffData.at(cage.d.shield_hits, 1), 1.0)
		var col := Color(fposmod(i * 0.37 + 0.11, 1.0), clampf(1.0 - cage.hp[i] / full, 0.0, 1.0) if _hit[i] >= 0.0 else 0.0, jolt, minf(k * 4.0, 1.0) * (1.0 - smoothstep(0.6, 1.0, fall)))
		var base := cage.center + way * cage.d.cage_px
		var since := _t - when.x - when.y
		_blob(pts, uvs, cols, idx, base + Vector2(9, 5), Vector2(absf(half.x) * 2.9, 44.0 + absf(half.y) * 1.8), Color(col.r, 0.0, 0.0, 0.8 * k * k * (1.0 - fall)))
		if since > 0.0 and since < DUST_TIME:
			var u := since / DUST_TIME
			_blob(pts, uvs, cols, idx, base + way * 14.0 * u - Vector2(0, 12.0 * u), Vector2(120, 62) * (0.55 + 0.75 * ease(u, 0.4)), Color(col.r, 1.0, 0.0, 0.75 * (1.0 - u)))
		var n := pts.size()
		pts.append_array([foot - half + up, foot + half + up, foot + half, foot - half])
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		cols.append_array([col, col, col, col])
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols, uvs)


## 땅 그림자·흙먼지 한 덩이 (같은 셰이더, UV.x < -1).
static func _blob(pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, at: Vector2, size: Vector2, col: Color) -> void:
	var n := pts.size()
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		pts.append(at + (c - Vector2(0.5, 0.5)) * size)
		uvs.append(Vector2(-2.0 - c.x, c.y))
		cols.append(col)
	idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


## 틈으로 나가라는 화살촉: 안에서 틈을 지나 바깥으로 톡톡.
func _draw_arrow() -> void:
	if not _shut or cage == null or _gone >= 0.0 or _t < DROP:
		return
	var way := cage.way_out()
	var k := fmod(_t * 2.4, 1.0)
	var at := cage.center + way * cage.d.cage_px * lerpf(ARROW_OUT.x, ARROW_OUT.y, ease(k, 0.4)) + way * ARROW_HEAD_ROOM * maxf(-way.y, 0.0)
	var sz := Vector2(ARROW_PX, ARROW_PX * 0.9)
	var a := hint.arrow(_t) * minf((_t - DROP) / 0.1, 1.0) * lerpf(1.0, 0.75, k)
	InkPaint.stamp(_arrow, InkPaint.ARROW_HEAD, at, way.angle(), sz * 1.25, Color(ARROW_INK, ARROW_INK.a * a))
	InkPaint.stamp(_arrow, InkPaint.ARROW_HEAD, at, way.angle(), sz, Color(ARROW, ARROW.a * a))
