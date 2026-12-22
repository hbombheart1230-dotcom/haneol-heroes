class_name PilsalShapeFx
extends Node2D
## 새 모양 필살의 치는 순간 (12-23 사용자 "그림 붙이는 거 어색해"): 붙인 낱장이 아니라 붓 획을 긋는다. 획은 PilsalShape의 위험한 곳 안에만.
##   HALF  대장 쪽 먼 데서 줄 앞까지 밀려오는 물결·눈사태: 나란한 획 여럿이 조금씩 어긋나게 달려와 줄 앞에서 부서진다.
##   CROSS 엇갈린 두 줄: 첫 획을 긋고 한 박자 뒤 둘째 획.
## 색은 대장 자료 (pilsal_blow_tint·core), 바탕은 먹. 몸 아래 층.

const LIFE := 0.75
const DRAW := 0.18  # 한 획이 다 그어지는 시간
const LANES := 9
const LANE_PX := 165.0
const BACK := 900.0  # 획이 시작하는 데 (줄 뒤로)
const REACH := 760.0  # 엇갈린 줄의 반 길이
const NEXT := 0.1  # 둘째 줄이 늦는 시간
const TOOK := &"pilsal_shape_took"
const CREEP := &"pilsal_shape_creep"
const CREEP_TO := 0.62  # 밀려오는 동안 앞머리가 오는 데 (BACK의 몫): 영웅 뒤에서 멎었다가 칠 때 덮친다
const INK := Color(0.03, 0.03, 0.05, 0.75)

var kind := 0
var center := Vector2.ZERO
var dir := Vector2.UP
var exit := 280.0
var _from := 0.0  # 획이 이미 와 있는 몫
var tint := Color.WHITE
var core := Color.WHITE
var _t := 0.0
var _creep := 0.0  # 치기까지 밀려오는 시간 (0 = 이미 침)
var _boss: WeakRef


## 굳은 순간: 느리게 밀려오기 시작 (BossFrameData.pilsal_blow_creep). 칠 때 play가 이어받는다.
static func creep(e: Enemy) -> void:
	var f := BossFrame.of(e)
	if f == null or not f.pilsal_blow_creep or f.pilsal_range_kind != PilsalRange.Kind.HALF:
		return
	var v := _make(e, f)
	if v:
		v._creep = maxf(f.pilsal_range_lock, 0.05)
		v._boss = weakref(e)
		e.set_meta(CREEP, v)


static func play(e: Enemy, f: BossFrameData) -> void:
	var v := MetaRef.live(e, CREEP) as PilsalShapeFx
	e.remove_meta(CREEP)
	if e.attack:
		e.set_meta(TOOK, e.attack.windup_serial)
	if v and not v.is_queued_for_deletion():
		v._creep = 0.0
		v._t = 0.0
		v._from = CREEP_TO
	else:
		v = _make(e, f)
	if v and Feedback.instance:
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * 1.4)


## 이 타의 치는 그림을 이 획이 맡았나: 평소 타격 그림(소용돌이 등)은 위험한 곳 밖에도 떨어져 살 곳이 거짓말이 된다.
static func took(e: Enemy) -> bool:
	return e.attack != null and int(e.get_meta(TOOK, -1)) == e.attack.windup_serial


static func _make(e: Enemy, f: BossFrameData) -> PilsalShapeFx:
	if not PilsalRange.active(e) or e.get_parent() == null:
		return null
	var v := PilsalShapeFx.new()
	v.kind = f.pilsal_range_kind
	v.center = e.get_meta(PilsalRange.CENTER)
	v.dir = e.get_meta(PilsalRange.DIR)
	v.exit = PilsalRange.exit_of(e)
	v.tint = f.pilsal_blow_tint
	v.core = f.pilsal_blow_core
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 몸 아래·바닥 위 (BossMark와 같은 자리; z -1은 바닥 그림에 묻혀 안 보였다)
	v.global_position = Vector2.ZERO
	return v


func _process(delta: float) -> void:
	_t += delta
	if _creep > 0.0:
		var e := _boss.get_ref() as Enemy
		if e == null or not PilsalRange.active(e):  # 치기 전에 접혔다
			queue_free()
		else:
			queue_redraw()
		return
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


## 획 하나가 그어진 몫 (0~1), late초 늦게.
func _drawn(late: float) -> float:
	var k := clampf((_t - late) / DRAW, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


func _fade() -> float:
	return clampf((LIFE - _t) / (LIFE - DRAW - NEXT), 0.0, 1.0)


func _draw() -> void:
	if kind == PilsalRange.Kind.HALF:
		_surge()
	else:
		_slashes()


## 줄마다 다른 0~1 (판마다 같은 그림: 싸움 난수를 쓰지 않는다).
static func _off(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0)


func _surge() -> void:
	var side := dir.orthogonal()
	var fade := _fade() if _creep <= 0.0 else 1.0
	for layer in 3:  # 먹 바탕 → 원소 색 → 밝은 심
		for i in LANES:
			var y := (i - (LANES - 1) * 0.5 + (_off(i, layer) - 0.5) * 0.5) * LANE_PX
			var k := lerpf(_from, 1.0, _drawn(_off(i, 3.0 + layer) * 0.09))
			if _creep > 0.0:
				k = CREEP_TO * clampf(_t / _creep, 0.0, 1.0) * (0.9 + 0.1 * _off(i, 3.0 + layer))
			if k <= 0.0:
				continue
			var from := center + side * y + dir * (exit - BACK)
			var to := from + dir * (BACK - _off(i, 9.0 + layer) * 60.0) * k  # 줄을 넘지 않는다
			var col: Color = [INK, tint, core][layer]
			InkPaint.along(self, InkPaint.STROKE, from, to, LANE_PX * [1.7, 1.15, 0.32][layer], Color(col, col.a * fade))
	if _creep > 0.0:
		return
	var hit := clampf((_t - DRAW) / 0.12, 0.0, 1.0)  # 줄 앞에서 부서지는 물보라·눈덩이
	if hit > 0.0:
		for i in LANES:
			var y := (i - (LANES - 1) * 0.5) * LANE_PX
			var r := LANE_PX * (0.7 + 0.5 * _off(i, 5.0)) * (0.6 + 0.4 * hit)
			var at := center + side * y + dir * (exit - r * 0.5)
			InkPaint.stamp(self, InkPaint.SPLAT, at, TAU * _off(i, 7.0), Vector2.ONE * r, Color(core, core.a * fade))


func _slashes() -> void:
	var fade := _fade()
	for layer in 3:
		for n in 2:
			var along := dir if n == 0 else dir.orthogonal()
			if along.y < 0.0:
				along = -along  # 둘 다 위에서 아래로 벤다
			var k := _drawn(NEXT * n)
			if k <= 0.0:
				continue
			var from := center - along * REACH
			var col: Color = [INK, tint, core][layer]
			InkPaint.along(self, InkPaint.STROKE, from, from + along * REACH * 2.0 * k, exit * 2.0 * [0.95, 0.6, 0.16][layer], Color(col, col.a * fade))
