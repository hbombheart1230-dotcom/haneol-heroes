class_name BossPatternPicker
extends RefCounted
## 보스 다음 공격 고르기 (순수 로직, BossFeelData.pick_by_range).
## 바로 전에 쓴 종류는 빼고 (같은 공격 연속 금지, 다 같은 종류면 꼴로), 지금 거리에서 닿는 공격 가운데 하나를 고른다.
## 닿는 것이 없으면 가장 멀리 닿는 것 (돌진처럼 거리를 좁히는 공격). min_range가 있는 공격은 영웅이 그보다 멀 때만.


## 바로 앞 공격의 첫 타 (EnemyAttackPhase.begin). 되풀이하지 않는 적 (중장, BossStaging)의 표시 — 값 = 거리를 두고 싸우는 자리 (preferred_range, 0이면 걸어 들어간다).
const HEAD := &"attack_head"
const FRESH_HEAD := &"attack_fresh_head"


## 공격 꼴 열쇠: 종류, 뛰어들기·솟기(leap)는 같은 내려치기 종류라도 다른 수로 (그림자가 따라와 내 자리에 떨어짐).
## 정예 바탕이 [내려치기, 뛰어들기]뿐일 때 둘 다 같은 종류로 빠져 같은 공격을 연달아 고르던 것 (1장 한 수, test_mid_boss_fights).
## 뛰지 않는 공격은 종류 번호 그대로 (옛 last_kind와 같음), leap은 100·200을 더한다.
static func shape_of(a: EnemyAttackData) -> int:
	return kind_of(a) + (100 * (1 + int(a.leap_style)) if a.leap else 0)


## 고르기에서 보는 종류 (EnemyAttackData.pick_kind, 비면 kind).
static func kind_of(a: EnemyAttackData) -> int:
	return a.pick_kind if a.pick_kind >= 0 else int(a.kind)


## a가 바로 전 공격(last_kind = shape_of, -1 = 없음)과 같은 종류인가 — 고르기 밖에서 공격을 바로 넣는 곳(버릇 읽기 등)도
## 같은 종류 연속 금지를 지키게 (test_boss_sim 'same attack twice').
static func repeats(a: EnemyAttackData, last_kind: int) -> bool:
	return a != null and last_kind >= 0 and kind_of(a) == last_kind % 100


## 다시 쓰기 기다림 (EnemyAttackData.reuse_after): used_at[공격] = 마지막으로 친 때(now와 같은 시계). 다 걸리면 list 그대로.
## pick 안에서는 같은 종류 빼기 뒤에 건다 — 같은 공격 연속 금지가 먼저. 가까워 갈고리(min_range)가 못 나가고 군기가 기다리면
## 갈고리를 가까이서라도 (예전엔 군기가 가까울 때 유일한 다른 수라 판마다 10~14번, boss_sim 같은 공격 연속 12-13).
static func fresh(list: Array, used_at: Dictionary, now: float) -> Array:
	var ok: Array = list.filter(func(a: EnemyAttackData) -> bool: return _ready(a, used_at, now))
	return ok if not ok.is_empty() else list


static func _ready(a: EnemyAttackData, used_at: Dictionary, now: float) -> bool:
	var k: Variant = key_of(a)
	return a.reuse_after <= 0.0 or not used_at.has(k) or now - float(used_at[k]) >= a.reuse_after


## used_at 열쇠: 기술 이름(move_name)이 있으면 그것 — 단계·난이도 사본으로 데이터가 바뀌어도 기다림이 이어진다 (검토 12-13). 없으면 데이터.
static func key_of(a: EnemyAttackData) -> Variant:
	return a.move_name if a.move_name != "" else a


## 이 적의 다음 공격 (EnemyAttack.pick_next).
static func next_of(a: EnemyAttack, dist: float, roll: float) -> EnemyAttackData:
	var due := DrawnMoveDue.pick(a, dist)  # 어려움·지옥 대장: 오래 안 나온 뽑힌 기술 먼저
	if due != null:
		return due
	var list := FoeHuntControl.pool(a)  # 적장 사냥: 제어 뒤엔 제어를 뺀다 (보통 판은 a.patterns 그대로)
	if a.has_meta(FRESH_HEAD) and a.has_meta(HEAD):
		var keep := float(a.get_meta(FRESH_HEAD))
		var stop := keep + StageSmarts.ranged_keep_add() + EnemySteer.RANGE_BAND if keep > 0.0 else 0.0  # 이만큼까지는 걸어 들어온다 (EnemySteer)
		return pick_fresh(list, a.last_kind, a.get_meta(HEAD), dist, roll, stop, a.used_at, a.age)
	return pick(list, a.last_kind, dist, roll, a.used_at, a.age)


## d를 첫 타로 적을까: 끊긴 사슬의 뒤 타부터 다시 시작한 것이면 아니다 (그 사슬의 첫 타가 그대로 '바로 앞 공격').
static func is_head(a: EnemyAttack, d: EnemyAttackData) -> bool:
	var x: EnemyAttackData = (a.get_meta(HEAD) as EnemyAttackData).follow_up if a.has_meta(HEAD) else null
	for i in 8:
		if x == null:
			return true
		if x == d:
			return false
		x = x.follow_up
	return true


## 중장의 고르기 (12-25): 바로 앞 '타'의 종류만 보면 연발·이어치기의 끝 타가 첫 타와 달라서, 같은 연발이 잇달아 나오거나 (모리 칼 던지기 88%)
## 오히려 그것밖에 안 남았다 (4군 기마: 베고 돌진 뒤엔 돌진이 빠져 또 베기). pick과 같은 차례에서 바로 앞 공격의 첫 타 head를 먼저 뺀다.
## 안 닿으면 pick처럼 골라 두고 걸어 들어간다. stop > 0 (거리를 두는 중장이 멈추는 거리)에서 다른 공격이 하나도 안 닿으면 기다려도 소용없으니,
## 닿는 것이 head뿐이라도 head를 또 쓴다.
static func pick_fresh(list: Array, last_kind: int, head: EnemyAttackData, dist: float, roll: float, stop: float = 0.0, used_at: Dictionary = {},
		now: float = 0.0) -> EnemyAttackData:
	var ok: Array = list.filter(func(a: EnemyAttackData) -> bool: return dist >= a.min_range and _ready(a, used_at, now))
	var other: Array = ok.filter(func(a: EnemyAttackData) -> bool: return a != head)
	if other.is_empty() and not ok.is_empty():
		return head  # 쓸 수 있는 것이 이것뿐
	if other.is_empty():
		return pick(list, last_kind, dist, roll, used_at, now)
	var last_k := last_kind % 100 if last_kind >= 0 else -1
	var pool: Array = other.filter(func(a: EnemyAttackData) -> bool: return kind_of(a) != last_k)
	if pool.is_empty():
		pool = other  # 종류가 같아도 다른 공격 (모두 내려치기인 중장, 사슬 끝 타와 같은 종류)
	var near: Array = pool.filter(func(a: EnemyAttackData) -> bool: return dist <= a.trigger_range)
	if near.is_empty() and stop > 0.0 and not pool.any(func(a: EnemyAttackData) -> bool: return a.trigger_range >= stop):
		near = other.filter(func(a: EnemyAttackData) -> bool: return dist <= a.trigger_range)
		if near.is_empty():
			near = ok.filter(func(a: EnemyAttackData) -> bool: return dist <= a.trigger_range)
	if not near.is_empty():
		return near[mini(int(roll * near.size()), near.size() - 1)]
	var far: EnemyAttackData = pool[0]
	for a: EnemyAttackData in pool:
		if a.trigger_range > far.trigger_range:
			far = a
	return far


## list: EnemyAttackData 배열, last_kind: 바로 전 공격 꼴 (shape_of, -1 = 없음), dist: 영웅까지 거리, roll: 0~1 난수.
static func pick(list: Array, last_kind: int, dist: float, roll: float, used_at: Dictionary = {}, now: float = 0.0) -> EnemyAttackData:
	if list.is_empty():
		return null
	var usable: Array = list.filter(func(a: EnemyAttackData) -> bool: return dist >= a.min_range)  # 멀 때만 쓰는 공격
	if usable.is_empty():
		usable = list
	# 같은 종류 먼저 뺀다 (뛰어들기도 내려치기 종류 — 초충도 개구리 땅 파고 덮치기↔내려치기가 번갈아 '같은 공격 두 번',
	# test_boss_balance_sim 18.1b). 다 같은 종류뿐일 때만 꼴로 뺀다 (정예 바탕 [내려치기, 뛰어들기]는 번갈아).
	var last_k := last_kind % 100 if last_kind >= 0 else -1
	var pool: Array = usable.filter(func(a: EnemyAttackData) -> bool: return kind_of(a) != last_k)
	if pool.is_empty():
		pool = usable.filter(func(a: EnemyAttackData) -> bool: return shape_of(a) != last_kind)
	if pool.is_empty():
		pool = usable
	if not used_at.is_empty():  # 다시 쓰기 기다림: 기다리는 것만 남으면 거리 조건(min_range) 없이 다른 종류 중 준비된 것 — 그것도 없으면 그대로
		var ok: Array = pool.filter(func(a: EnemyAttackData) -> bool: return _ready(a, used_at, now))
		if ok.is_empty():
			ok = list.filter(func(a: EnemyAttackData) -> bool: return kind_of(a) != last_k and _ready(a, used_at, now))
		if not ok.is_empty():
			pool = ok
	var near: Array = pool.filter(func(a: EnemyAttackData) -> bool: return dist <= a.trigger_range)
	if near.is_empty():
		var far: EnemyAttackData = pool[0]
		for a in pool:
			if (a as EnemyAttackData).trigger_range > far.trigger_range:
				far = a
		return far
	return near[mini(int(roll * near.size()), near.size() - 1)]
