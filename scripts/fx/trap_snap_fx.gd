class_name TrapSnapFx
extends Node2D
## '사냥 덫' 기술 그림 (이만주 12-24, 필살 답과 같은 쇠덫 SteelTrap): 예고 동안 눈 속에서 벌어져 기다리다가, 치는 순간 두 턱이 맞물리고 눈과
## 쇳불이 튄다. 표시(BossMark) 하나 = 덫 하나, 주 공격 자리도 하나. 판정·예고는 그대로. 예고가 끊기면 다물리지 않고 스러진다.

const CENTER := &"trap_snap"  # 우두머리 meta: 주 공격 자리의 덫 (WeakRef)
const JAW := 0.72  # 쇠 테두리 ÷ 맞는 반지름
const HOLD := 0.4
const FADE := 0.22
const GLINT := 0.13  # 다물리는 순간 쇠가 한 번 번쩍이는 초 (30: 봉우리가 약하던 것)

var r := 80.0
var hit_r := 95.0
var alive := Callable()  # 예고가 아직 이어지나
var _t := 0.0
var _snap := INF
var _gone := -1.0
var _trap: SteelTrap
var _frost: TrapFrost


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
	var ref := e.get_meta(CENTER) as WeakRef if e.has_meta(CENTER) else null
	var f := ref.get_ref() as TrapSnapFx if ref else null
	if f == null or f._snap < INF:
		return false
	f.snap()
	if e.attack.last_hit:
		f.held()
	return true


func snap() -> void:
	_snap = _t
	_trap.snap_burst(Vector2.DOWN, true)
	_frost = TrapFrost.bite(self, r)


## 정말 물었다 (피해가 들어감): 다리가 언다. 다물린 바로 그 틀에 부른다.
func held() -> void:
	if is_instance_valid(_frost):
		_frost.legs = true


func _ready() -> void:
	_trap = SteelTrap.make(self, r, hit_r * 0.8, int(absf(position.x)) % 7)
	_trap.pose(_open())


func _process(delta: float) -> void:
	_t += delta
	if _gone < 0.0 and (_t - _snap > HOLD if _snap < INF else not alive.is_valid() or not bool(alive.call())):
		_gone = 0.0
	if _gone >= 0.0:
		_gone += delta
		if _gone >= FADE:
			queue_free()
			return
	if _snap < INF:
		_trap.heat(glint(_t - _snap), _t)
	_trap.pose(_open())
	modulate.a = 1.0 - clampf(_gone / FADE, 0.0, 1.0)


func _open() -> float:
	if _snap < INF:
		return SteelTrap.snap(_t - _snap)
	var up := clampf(_t / 0.28, 0.0, 1.0)
	return up * (1.0 + 0.25 * sin(up * PI))


## 순수: 다물린 뒤 t초의 쇠 번쩍임 0~1 (바로 가장 밝고 GLINT 안에 꺼진다).
static func glint(t: float) -> float:
	return pow(clampf(1.0 - t / GLINT, 0.0, 1.0), 1.5) if t >= 0.0 else 0.0
