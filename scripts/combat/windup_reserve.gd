class_name WindupReserve
extends RefCounted
## 동시 예고 4 상한(EnemyAttack.max_concurrent)을 중간 우두머리 무리 셋과 함께 지킨다: 중간(bypass_cap)은 상한을 안 보고 겨누므로,
## 무리가 아직 겨눌 수 있는 자리(무리 동시 상한 group_windup_cap까지 남은 수)를 졸병에게서 비워 둔다 — 졸병이 양보.
## 사용자 규칙 '정신없는 화면은 좋지만 예고 읽기만은 지킨다' (메인 2026-12-04, 봇 v2가 순신 경복궁 셋에서 5를 찾음).
## 중간 셋끼리는 지금대로 (무리 상한 2). 우두머리(is_boss)는 비워 두지 않는다.

static var _by := {}


## BossStaging이 틱마다: 이 무리가 비워 둘 자리 수.
static func note(staging: Object, slots: int) -> void:
	if slots > 0:
		_by[staging.get_instance_id()] = slots
	else:
		_by.erase(staging.get_instance_id())


## 졸병이 볼 비워 둔 자리 (무리마다 같은 셈이면 가장 큰 것: 한 무리의 중간마다 BossStaging이 있다).
static func slots() -> int:
	var n := 0
	for k in _by.keys():
		if not is_instance_id_valid(k):
			_by.erase(k)
			continue
		n = maxi(n, int(_by[k]))
	return n


static func clear() -> void:
	_by.clear()


## 무리(중간 셋)가 비워 둘 자리: 살아 있는 수와 무리 상한 중 작은 것 − 지금 겨누는 수.
static func for_group(members: Array, cap: int) -> int:
	var alive := 0
	var busy := 0
	for o: Enemy in members:
		if o == null or not is_instance_valid(o) or o.health.is_dead():
			continue
		alive += 1
		if o.attack and o.attack.state == EnemyAttack.State.WINDUP:
			busy += 1
	return maxi(mini(alive, cap if cap > 0 else alive) - busy, 0)
