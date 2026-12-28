class_name TellFirst
extends RefCounted
## 곧 맞을 예고 (사용자 12-28 "잡몹들한테 왜 맞는지 모르게 맞는"): 겹친 예고가 모두 같은 세기라 어느 것이 나를 칠지 안 읽혔다.
## 영웅이 밟고 있는 것 가운데 가장 먼저 칠 하나만 굵게 (같은 틀에 치는 것이 둘이면 둘 다), 마지막 first_soon초는 가장 세게(치기 직전 획을 일찍). 다른 졸병 예고는 한 단계 옅게:
## 뛰어들면 맞으니 사라지지는 않는다. 영웅이 아무 예고에도 안 들었으면 모두 예전 그대로.
## 새 그림·색 없이 이미 있는 예고 테·채움의 굵기와 진하기만. 판정·예고 시간 그대로. 정예·중장·대장 예고는 옅어지지 않는다. 값: TelegraphStyleData.first_* (first_width 1.0 = 끔).

static var _frame := -1
static var _first := {}  # 영웅 → 먼저 칠 적들 (인스턴스 번호)
const SAME_TICK := 0.9 / 60.0  # 이보다 가까우면 같은 틀에 친다


## 이 적이 먼저 칠 것인가.
static func is_first(e: Enemy) -> bool:
	_refresh(e)
	var p := MetaRef.valid(e.target)
	return p != null and (_first.get(p.get_instance_id(), []) as Array).has(e.get_instance_id())


## 테 세기 (TelegraphPaint.near): 0 그대로, 1 굵게, 2 가장 세게.
static func near(e: Enemy) -> int:
	if not is_on() or not _tells(e) or not is_first(e):
		return 0
	return 2 if _soon(e) else 1


## 영웅 가까운 채움의 진하기 목표: 먼저 칠 졸병 예고만 짙게. 넓은 중장·대장 예고까지 짙게 하면 영웅과 적의 몸짓이 붉게 덮인다.
static func fill(e: Enemy) -> float:
	return TelegraphStyleData.default().first_fill if TelegraphOverlap.is_grunt(e) and near(e) > 0 else Enemy.ai_data().tell_near_fill_alpha


static func is_on() -> bool:
	return TelegraphStyleData.default().first_width > 1.0


## 이 적 예고의 진하기 목표 (1 = 그대로).
static func alpha(e: Enemy) -> float:
	var s := TelegraphStyleData.default()
	if not is_on() or not TelegraphOverlap.is_grunt(e) or is_first(e):
		return 1.0
	var p := MetaRef.valid(e.target)
	if p == null or not _first.has(p.get_instance_id()):
		return 1.0
	if not _inside(e):
		return s.first_outside
	return 1.0 if _soon(e) else s.first_later  # 바로 뒤이어 칠 것은 굵게는 아니어도 옅지 않게


## 시험·촬영: 이번 프레임에 정해 둔 것 버리기.
static func forget() -> void:
	_frame = -1
	_first = {}


static func _refresh(e: Enemy) -> void:
	var f := Engine.get_process_frames()
	if f == _frame or not e.is_inside_tree():
		return
	_frame = f
	_first = {}
	if not is_on():
		return
	var best := {}
	var all := []
	for n in EnemySteer.peers(e.get_tree()):
		var o := n as Enemy
		if o == null or not _tells(o) or not _inside(o):
			continue
		var id := MetaRef.valid(o.target).get_instance_id()
		var left := EnemyAttackPhase.strike_left(o.attack)
		all.append([id, left, o.get_instance_id()])
		best[id] = minf(best.get(id, INF), left)
	for t: Array in all:
		if t[1] <= best[t[0]] + SAME_TICK:
			_first.get_or_add(t[0], []).append(t[2])


static func _soon(e: Enemy) -> bool:
	return EnemyAttackPhase.strike_left(e.attack) <= TelegraphStyleData.default().first_soon


static func _inside(e: Enemy) -> bool:
	var p := MetaRef.valid(e.target) as Player
	return p != null and e.attack.contains(p.global_position)


## 바닥에 근접 예고가 보이는 적인가.
static func _tells(e: Enemy) -> bool:
	var a := e.attack
	return a != null and a.state == EnemyAttack.State.WINDUP and not a.is_shoot() and not e.is_queued_for_deletion() \
			and a.data.damage > 0 and not EnemyLeap.tell_hidden(e) and TellShowData.get_default().floor_visible(a, a.tell_level)


## 굵어질 몫의 상한: 좁은 띠에서 두 변이 가운데를 메우지 않게 짧은 쪽의 이 몫까지.
static func grow(pts: PackedVector2Array, want: float) -> float:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	return clampf(want, 0.0, minf(box.size.x, box.size.y) * TelegraphStyleData.default().first_grow_cap)
