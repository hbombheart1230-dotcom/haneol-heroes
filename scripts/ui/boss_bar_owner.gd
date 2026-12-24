class_name BossBarOwner
extends RefCounted
## 위쪽 체력 띠의 주인과 겨눈 중장 고르기 (순수, 사용자 12-24 "중장 셋은 뭉뚱그려서 각각이 안 보여서 타게팅이 어렵네").
## 대장이 있으면 늘 대장 (먼저 나온 쪽). 중장뿐이면 지금 겨눈(마지막으로 친) 중장 → 앞 주인 → 가장 가까운 중장.
## Hud.boss()와 머리 위 막대(EnemyBars)가 같은 셈을 쓴다.


static func alive(e: Enemy) -> bool:
	return is_instance_valid(e) and e.health != null and not e.health.is_dead()


## 중장: 대장이 아닌 우두머리급.
static func is_mid(e: Enemy) -> bool:
	return e.data != null and e.data.boss_feel != null and not e.data.is_boss


## 띠의 주인. struck = 영웅이 지금 겨눈 적 (졸병이어도 됨), prev = 앞 주인, from = 영웅 자리.
static func pick(list: Array, struck: Enemy, prev: Enemy, from: Vector2) -> Enemy:
	var first_boss: Enemy = null
	for n: Variant in list:
		if n is Enemy and alive(n) and n.data != null and n.data.is_boss:
			first_boss = n
			break
	return first_boss if first_boss else mid(list, struck, prev, from)


## 겨눈 중장.
static func mid(list: Array, struck: Enemy, prev: Enemy, from: Vector2) -> Enemy:
	var near: Enemy = null
	var has_prev := false
	for n: Variant in list:
		if not n is Enemy or not alive(n):
			continue
		var e := n as Enemy
		if e.data != null and e.data.is_boss:
			continue
		if is_same(e, struck):
			return e
		has_prev = has_prev or is_same(e, prev)
		if near == null or e.global_position.distance_squared_to(from) < near.global_position.distance_squared_to(from):
			near = e
	return prev if has_prev else near


## 영웅이 지금 겨눈(마지막으로 친) 적 (AimKeep.struck). 없으면 null.
static func struck_by(p: Player) -> Enemy:
	var k := AimKeep.of(p)
	return k.struck if k and is_instance_valid(k.struck) else null
