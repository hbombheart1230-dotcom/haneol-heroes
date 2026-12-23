class_name TrapSnapFx
extends Node2D
## '사냥 덫' 기술 그림 (이만주 12-23, 갈라진 땅 그림·얼음 줄 대신): 예고 동안 쇠덫이 땅에서 벌어져 기다리다가, 치는 순간 이빨이 맞물리고
## 얼음 송곳이 솟는다. 필살 답의 덫과 같은 TrapJaws. 표시(BossMark) 하나 = 덫 하나, 주 공격 자리도 하나. 판정·예고는 그대로.
## 예고가 끊기면 다물리지 않고 스러진다. 그리기: 뒷줄 한 번 + 앞줄 한 번(몸 위).

const LOOK := preload("res://data/combat/limanju_trap.tres")
const CENTER := &"trap_snap"  # 우두머리 meta: 주 공격 자리의 덫 (WeakRef)
const JAW := 0.72  # 쇠 테두리 ÷ 맞는 반지름
const HOLD := 0.4
const FADE := 0.22

var r := 80.0
var hit_r := 95.0
var alive := Callable()  # 예고가 아직 이어지나
var _t := 0.0
var _snap := INF
var _gone := -1.0
var _brush := BrushRibbons.new()
var _front: Node2D


static func lay(parent: Node, at: Vector2, radius: float, still: Callable) -> TrapSnapFx:
	if parent == null or GameTime.clock.is_valid():
		return null
	var f := TrapSnapFx.new()
	f.r = radius * JAW
	f.hit_r = radius
	f.alive = still
	parent.add_child(f)
	parent.move_child(f, 0)
	f.global_position = at
	return f


## 주 공격 자리의 덫 (BossMark.spawn이 표시들과 함께 놓는다).
static func lay_center(e: Enemy, radius: float) -> void:
	var a := e.attack
	var f := lay(e.get_parent(), a.target_point, radius, func() -> bool: return a.state == EnemyAttack.State.WINDUP)
	if f:
		e.set_meta(CENTER, weakref(f))


## 주 공격이 쳤다 (BossElementFx.burst). 놓아 둔 덫이 있으면 true.
static func hit(e: Enemy) -> bool:
	var ref := e.get_meta(CENTER, null) as WeakRef
	var f := ref.get_ref() as TrapSnapFx if ref else null
	if f == null or f._snap < INF:
		return false
	f.snap()
	return true


func snap() -> void:
	_snap = _t
	IceSpikes.burst(get_parent(), global_position, hit_r * 0.85)


func _ready() -> void:
	_front = Node2D.new()
	_front.z_as_relative = false
	_front.z_index = 18
	_front.draw.connect(_draw_front)
	add_child(_front)


func _process(delta: float) -> void:
	_t += delta
	if _gone < 0.0 and (_t - _snap > HOLD if _snap < INF else not alive.is_valid() or not bool(alive.call())):
		_gone = 0.0
	if _gone >= 0.0:
		_gone += delta
		if _gone >= FADE:
			queue_free()
			return
	queue_redraw()
	_front.queue_redraw()


func _open() -> float:
	if _snap < INF:
		return TrapJaws.snap(_t - _snap)
	var up := clampf(_t / 0.28, 0.0, 1.0)
	return up * (1.0 + 0.25 * sin(up * PI))


func _row(on: CanvasItem, half: float) -> void:
	_brush.clear()
	var f := 1.0 - clampf(_gone / FADE, 0.0, 1.0)
	var hot := exp(-(_t - _snap) * 6.0) if _snap < INF else 0.0
	if half < 0.0:
		TrapJaws.frost(_brush, Vector2.ZERO, r, LOOK, clampf(_t / 0.4, 0.0, 1.0), f)
	TrapJaws.row(_brush, Vector2.ZERO, r, _open(), half, LOOK, hot, f)
	_brush.flush(on)


func _draw() -> void:
	_row(self, -1.0)


func _draw_front() -> void:
	_row(_front, 1.0)
