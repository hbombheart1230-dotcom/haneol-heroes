class_name PushReturn
extends RefCounted
## 되밀려 오기 (EnemyAuraData.push_return, 명량 삿갓 낭인 "물살 타라"): 오라 둘레 안 졸병이 영웅에게 크게 밀렸다가
## 멈추면, 그때 영웅이 선 자리로 제 공격 예고를 한 번 건다 (예고는 push_return_windup초 이상, 빨강은 그 공격 예고 그대로).
## 밀침으로 숨 돌릴 틈을 버는 버릇(순신 해룡참·반격)에 맞선다. 수치(피해·체력·속도)는 그대로 — 언제 치는지만 바뀐다.
## 판단은 순수 함수 want()로 나눠 시험에서 직접 부른다.

## 크게 밀린 순간의 넉백 빠르기·시각 (Enemy.apply_knockback이 적는다).
const PUSHED := &"push_return_pushed"
const PUSHED_AT := &"push_return_at"
## 같은 졸병이 다시 할 수 있는 시각, 되돌아오는 중 표시.
const NEXT := &"push_return_next"
const RETURNING := &"push_return_on"
## 넉백이 이 빠르기(px/s) 아래로 줄면 멈춘 것으로 본다.
const LANDED_SPEED := 20.0
## 밀린 뒤 이 초 안에 멈춰야 친다 (오라 밖에서 밀려 한참 뒤에 들어온 것은 안 친다).
const STALE := 1.5


## 넉백이 들어간 직후 (빠르기만 적고 판단은 오라 주인이).
static func note(e: Enemy) -> void:
	var v := e.knockback.length()
	var now := EnemyAttack.now_sec()
	if not e.has_meta(PUSHED) or v > float(e.get_meta(PUSHED)) or now - float(e.get_meta(PUSHED_AT, 0.0)) > STALE:
		e.set_meta(PUSHED, v)
		e.set_meta(PUSHED_AT, now)


## 오라 주인이 매 틱: 둘레 안 졸병 중 크게 밀렸다 멈춘 것을 상한까지 되돌려 보낸다.
static func tick(owner: Enemy, a: EnemyAuraData) -> void:
	var p := MetaRef.valid(owner.target) as Player
	if p == null or not is_instance_valid(p) or p.is_dead() or owner.is_stunned() or owner.is_frozen():
		return
	var now := EnemyAttack.now_sec()
	var list := owner.get_tree().get_nodes_in_group(Enemy.GROUP)
	var busy := 0
	for n in list:  # 되돌아오는 중인 졸병 수 (그 공격이 끝나 준비로 돌아오면 표시를 지운다)
		var o := n as Enemy
		if o and o.has_meta(RETURNING):
			if o.attack and o.attack.state != EnemyAttack.State.READY and not o.health.is_dead():
				busy += 1
			else:
				o.remove_meta(RETURNING)
	for n in list:
		var o := n as Enemy
		if o == null or o == owner or not o.has_meta(PUSHED) or o.knockback.length() > LANDED_SPEED:
			continue
		var speed: float = o.get_meta(PUSHED)
		var at: float = o.get_meta(PUSHED_AT, 0.0)
		o.remove_meta(PUSHED)
		if not want(o, owner, a, speed, now - at, float(o.get_meta(NEXT, 0.0)) <= now, busy):
			continue
		if o.global_position.distance_to(p.global_position) > o.attack.data.trigger_range + a.push_return_reach_slack:
			continue  # 너무 멀리 밀림: 닿지 않는 찌르기는 걸지 않는다
		if o.attack.begin_windup(o.global_position, p):
			stretch(o.attack, a.push_return_windup)
			EnemyActions.on_windup(o)  # 예고 소리·함께 터질 표시 (tick 밖에서 시작해 Enemy가 못 본다)
			TellTurn.lone(o)
			o.set_meta(NEXT, now + a.push_return_cooldown)
			o.set_meta(RETURNING, true)
			busy += 1


## 이 졸병을 되돌려 보낼지: 살아 있는 졸병(정예·우두머리 아님), 둘레 안, 큰 밀림이 막 멈춤, 쉬는 때 아님, 상한 안, 공격 준비.
static func want(o: Enemy, owner: Enemy, a: EnemyAuraData, speed: float, since: float, cool_ok: bool, busy: int) -> bool:
	if o.data == null or o.data.is_elite or o.data.is_boss or o.data.boss_feel != null or o.health.is_dead():
		return false
	if o.is_stunned() or o.is_frozen() or TroopFlinch.flinching(o) or o.attack == null or o.attack.state != EnemyAttack.State.READY:
		return false
	return speed >= a.push_return_min_speed and since <= STALE and cool_ok and busy < a.push_return_cap \
		and o.global_position.distance_to(owner.global_position) <= a.radius


## 지금 예고를 적어도 min_s초로 늘린다 (졸병 찌르기도 중간 우두머리 규칙 0.8초 이상). EnemyAttack이 400줄을 넘지 않게 여기 둔다.
static func stretch(a: EnemyAttack, min_s: float) -> void:
	if a.state == EnemyAttack.State.WINDUP and a._timer < min_s:
		a._windup_total += min_s - a._timer
		a._timer = min_s


## 보통(MoveTier 영웅 안 보는 단계): 밀림을 안 보고 move_rhythm초마다 둘레 안 졸병 하나가 영웅 자리로 같은 예고를 건다.
static func rhythm(owner: Enemy, a: EnemyAuraData) -> void:
	var p := MetaRef.valid(owner.target) as Player
	var now := EnemyAttack.now_sec()
	if p == null or p.is_dead() or owner.is_stunned() or owner.is_frozen() or not MoveTier.due(owner, now):
		return
	for n in owner.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o == null or o == owner or not want(o, owner, a, a.push_return_min_speed, 0.0, true, 0):
			continue
		if o.global_position.distance_to(p.global_position) > o.attack.data.trigger_range + a.push_return_reach_slack:
			continue
		if o.attack.begin_windup(o.global_position, p):
			stretch(o.attack, a.push_return_windup)
			EnemyActions.on_windup(o)
			TellTurn.lone(o)
			MoveTier.mark(owner, now)
			return
