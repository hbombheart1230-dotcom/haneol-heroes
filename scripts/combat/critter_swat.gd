class_name CritterSwat
extends RefCounted
## 우두머리·중간 우두머리가 풀벌레·나비를 쳐 없앤다 (사용자 2026-12-01 시험판 9: "대장이 나비를 죽여 줘 — 한 방에 두세 개씩").
## 우두머리급(is_boss, 또는 boss_feel이 있는 중간 우두머리)의 공격이 칠 때 (휘두름·충격파·돌진·장판 표시 BossMark) 그 범위 안
## 풀벌레를 가까운 것부터 한 방에 SummonCritter.swat_max마리까지 지운다 (사임당 CritterSkill.boss_swat_max, 0 = 끔).
## 공격과 함께 터지는 표시는 같은 한 방으로 센다 (같은 프레임 같은 적의 몫을 나눠 씀). 사격(화살)은 치지 않는다.
## 영웅 피해·회피와는 상관없다 (풀벌레만).
## 털기 (사용자 2026-12-01 '가'): 우두머리급이 공격할 때마다 (사격 포함) 몸 둘레(몸 반경 + SummonCritter.shake_margin) 안 풀벌레를
## 가까운 것부터 SummonCritter.shake_max마리까지 더 지운다 — 몸에 붙어 무는 풀벌레는 영웅을 겨눈 범위에 잘 안 들어서.
## 한 방 몫(swat)과 따로 센다. 사라질 때 먹물 튀김 (SummonCritter.swatted).

## 공격과 상관없는 몸 털기 (사용자 2026-12-01 "못 털어 낸다"): 우두머리급 몸 둘레에 풀벌레가 shake_every초 넘게 붙어 있으면 털기.
## 이 적이 마지막으로 털거나 쳐 낸 판 시각 (메타). 노드가 아닌 나비 물결 (CritterForms 한 놈 물기)도 이때 흩어진다.
const SHOOK := &"critter_shook"

## 적 instance id → 지난 털기(또는 처음 붙은) 시각 (EnemyAttack.now_sec).
static var _last_shake: Dictionary = {}

## 적 instance id(+털기 표시) → [그 한 방의 표지(게임은 물리 프레임, 시뮬은 시계 밀리초), 그 한 방에 지운 수].
static var _spent: Dictionary = {}
## 지운 풀벌레 수 합 (보고용, 시뮬·탐침).
static var total: int = 0


## 정적 상태 비우기 (판 앞뒤·시뮬 BossSim.reset_globals): 한 방 몫과 보고용 합.
static func reset() -> void:
	_spent.clear()
	_last_shake.clear()
	total = 0


static func is_boss_tier(e: Enemy) -> bool:
	return e != null and e.data != null and (e.data.is_boss or e.data.boss_feel != null)


## 우두머리급의 공격 한 번마다 몸 둘레 털기. 지운 수를 돌려준다.
static func shake(e: Enemy) -> int:
	if not is_boss_tier(e) or not e.is_inside_tree():
		return 0
	e.set_meta(SHOOK, EnemyAttack.now_sec())
	var at := e.global_position
	var r := e.body_radius * e.size_mult
	return _take(e, func(c: SummonCritter) -> bool: return c.global_position.distance_to(at) <= r + c.shake_margin, true)


## 매 프레임 (Enemy, 기절·멈춤이 아닐 때): 몸 둘레 풀벌레가 shake_every초 동안 붙어 있었으면 털기 (shake). 지운 수.
static func tick(e: Enemy) -> int:
	if not is_boss_tier(e) or not e.is_inside_tree():
		return 0
	if not e.get_tree().has_group(CritterSkill.GROUP):  # 풀벌레가 다 사라지면 무리 자체가 없다: 시계도 지운다
		_last_shake.erase(e.get_instance_id())
		return 0
	var at := e.global_position
	var r := e.body_radius * e.size_mult
	var every := 0.0
	for n in e.get_tree().get_nodes_in_group(CritterSkill.GROUP):
		var c := n as SummonCritter
		if c and not c.is_queued_for_deletion() and c.shake_every > 0.0 and c.global_position.distance_to(at) <= r + c.shake_margin:
			every = c.shake_every if every <= 0.0 else minf(every, c.shake_every)
	var id := e.get_instance_id()
	var now := EnemyAttack.now_sec()
	if every <= 0.0:
		_last_shake.erase(id)  # 붙은 풀벌레가 없으면 다음에 처음 붙은 때부터 다시 잰다
		return 0
	if not _last_shake.has(id):
		_last_shake[id] = now
		return 0
	if now - float(_last_shake[id]) < every:
		return 0
	_last_shake[id] = now
	e.set_meta(SHOOK, now)
	return _take(e, func(c: SummonCritter) -> bool: return c.global_position.distance_to(at) <= r + c.shake_margin, true)


## e의 한 방: contains(전역 좌표) → 범위 안인지. 지운 수를 돌려준다.
static func swat(e: Enemy, contains: Callable) -> int:
	if not is_boss_tier(e) or not e.is_inside_tree() or not contains.is_valid():
		return 0
	if bool(contains.call(e.global_position)):
		e.set_meta(SHOOK, EnemyAttack.now_sec())
	return _take(e, func(c: SummonCritter) -> bool: return bool(contains.call(c.global_position)), false)


## inside(풀벌레)인 것을 가까운 것부터 그 한 방 몫까지 지운다 (털기와 한 방은 몫을 따로 센다). 털기는 모으기가 켜진 벌레를 지우는 대신 졸병에게 흩기도 한다 (SummonCritter.shaken).
static func _take(e: Enemy, inside_of: Callable, shaking: bool) -> int:
	# 게임: 물리 프레임 (공격과 함께 터지는 장판이 같은 프레임 — 밀리초 시계는 그 사이 경계를 넘을 수 있다, 검토 2026-12-01).
	# 시뮬·시험: 물리 프레임을 넘기지 않으니 넣어 준 시계(밀리초).
	var frame := roundi(EnemyAttack.now_sec() * 1000.0) if EnemyAttack.clock.is_valid() else Engine.get_physics_frames()
	var key := str(e.get_instance_id()) + ("s" if shaking else "")
	var spent: Array = _spent.get(key, [frame, 0])
	if int(spent[0]) != frame:
		spent = [frame, 0]
	var cap := 0
	var inside: Array[SummonCritter] = []
	for n in e.get_tree().get_nodes_in_group(CritterSkill.GROUP):
		var c := n as SummonCritter
		var m := (c.shake_max if shaking else c.swat_max) if c else 0
		if c == null or c.is_queued_for_deletion() or m <= 0 or (shaking and c.little):  # 많이 패의 작은 나비는 털기 몫을 쓰지 않는다 (큰 벌레가 대신 살아남지 않게)
			continue
		if bool(inside_of.call(c)):
			inside.append(c)
			cap = maxi(cap, m)
	var left := cap - int(spent[1])
	if inside.is_empty() or left <= 0:
		return 0
	var at := e.global_position
	inside.sort_custom(func(a: SummonCritter, b: SummonCritter) -> bool:  # 가까운 것부터, 같은 거리면 x, 그다음 y (결정적)
		var da := a.global_position.distance_squared_to(at)
		var db := b.global_position.distance_squared_to(at)
		if da != db:
			return da < db
		if a.global_position.x != b.global_position.x:
			return a.global_position.x < b.global_position.x
		return a.global_position.y < b.global_position.y)
	var n_out := mini(left, inside.size())
	for i in n_out:
		if shaking:
			inside[i].shaken(e)
		else:
			inside[i].swatted()
	spent[1] = int(spent[1]) + n_out
	total += n_out
	_spent[key] = spent
	if _spent.size() > 64:  # 오래된 열쇠 정리
		for k in _spent.keys():
			if int(_spent[k][0]) != frame:
				_spent.erase(k)
	return n_out
