class_name AuraTricks
extends RefCounted
## 세종·사임당 2·3장 부르는 이 오라 (EnemyAuraData 세종·사임당 칸): 모래바람 가림·두꺼비 벌레 낚기·몰이꾼 흩어 몰기·
## 도적 다람쥐 반격 비키기. EnemyAura.tick이 부르고, 그림은 EnemyAura.draw가 부른다 (붓 그림, 빨강 아님).

const VEIL_UNTIL := &"veil_until"
const VEIL_PX := &"veil_px"
const TONGUE := &"aura_tongue"
const EAT_NEXT := &"aura_eat_next"
const SPREAD_BASE := &"spread_base"
const DODGE_NEXT := &"aura_dodge_next"
## 모래바람 고리의 진하기 (veil_color 알파의 배).
const VEIL_RING := 2.4


static func tick(e: Enemy, a: EnemyAuraData) -> void:
	var now := EnemyAttack.now_sec()
	var p := MetaRef.valid(e.target) as Player
	var allies := _allies(e, a.radius)
	if a.veil_beyond > 0.0:
		for o: Enemy in allies:
			o.set_meta(VEIL_UNTIL, now + 0.25)
			o.set_meta(VEIL_PX, a.veil_beyond)
	if a.spread_px > 0.0 and p and MoveTier.allies(e):  # 흩어 몰기 = 아군과 합 (지옥부터)
		_spread(e, a, allies, p)
	if a.eat_summons_min > 0:
		_eat(e, a, now)
	if a.dodge_counter and p and now >= float(e.get_meta(DODGE_NEXT, 0.0)):
		var c := p.get_node_or_null("SkillCaster") as SkillCaster
		var reads := MoveTier.reads(e)  # 보통: 반격 열림을 안 보고 박자마다 비킴 (MoveTier)
		if c and ((reads and c.is_counter_open()) or (not reads and MoveTier.due(e, now))):
			if not reads:
				MoveTier.mark(e, now)
			var r := PlayerReach.tap_radius(c.def_of(SkillCaster.Slot.COUNTER)) + 40.0
			for o: Enemy in allies:
				var to := o.global_position - p.global_position
				if to.length() < r:
					ComboSteps.launch(o, to.normalized() if to.length_squared() > 1.0 else Vector2.UP, r - to.length() + 20.0, 30.0)
			e.set_meta(DODGE_NEXT, now + a.dodge_gap)


## 이 적이 모래바람에 가려 from에서 안 보이는가 (겨눔·자동 겨눔이 부름).
static func hides(n: Node, from: Vector2) -> bool:
	var o := n as Enemy
	return o != null and float(o.get_meta(VEIL_UNTIL, -1.0)) > EnemyAttack.now_sec() \
		and from.distance_to(o.global_position) > float(o.get_meta(VEIL_PX, 0.0))


static func _allies(e: Enemy, radius: float) -> Array:
	var out: Array = []
	if e.is_stunned() or e.is_frozen():
		return out
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o and not o.health.is_dead() and o.global_position.distance_to(e.global_position) <= radius:
			out.append(o)
	return out


## 흩어 몰기: 둘레 안·영웅 300 안 아군은 서로 밀어내는 반경을 spread_px로 (벗어나면 되돌림).
static func _spread(e: Enemy, a: EnemyAuraData, allies: Array, p: Player) -> void:
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o == null or o == e:
			continue
		var want := o in allies and o.global_position.distance_to(p.global_position) <= 300.0
		if want and not o.has_meta(SPREAD_BASE):
			o.set_meta(SPREAD_BASE, o.separation_radius)
			o.separation_radius = maxf(o.separation_radius, a.spread_px)
		elif not want and o.has_meta(SPREAD_BASE):
			o.separation_radius = float(o.get_meta(SPREAD_BASE))
			o.remove_meta(SPREAD_BASE)


## 혀로 벌레 낚기: 둘레 안 소환수가 min 이상이면 가장 가까운 것에 혀 (eat_windup초 뒤 사라짐).
static func _eat(e: Enemy, a: EnemyAuraData, now: float) -> void:
	var t: Array = e.get_meta(TONGUE, [])
	if not t.is_empty():
		e.queue_redraw()
		if not is_instance_valid(t[0]):  # 벌레가 먼저 사라짐
			e.remove_meta(TONGUE)
			return
		var bug := MetaRef.valid(t[0]) as Node2D
		if now - float(t[1]) >= a.eat_windup:
			if bug.global_position.distance_to(e.global_position) <= a.radius * 1.2:
				bug.queue_free()
			e.remove_meta(TONGUE)
		return
	var reads := MoveTier.reads(e)  # 보통: 벌레 수를 안 보고 박자마다 하나 (MoveTier)
	if now < float(e.get_meta(EAT_NEXT, 0.0)) or e.is_stunned() or e.is_frozen() or (not reads and not MoveTier.due(e, now)):
		return
	var near: Array = []
	for n in e.get_tree().get_nodes_in_group(CritterSkill.GROUP):
		var b := n as Node2D
		if b and not b.is_queued_for_deletion() and b.global_position.distance_to(e.global_position) <= a.radius:
			near.append(b)
	if near.size() < (a.eat_summons_min if reads else 1):
		return
	if not reads:
		MoveTier.mark(e, now)
	near.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(e.global_position) < y.global_position.distance_squared_to(e.global_position))
	e.set_meta(TONGUE, [near[0], now])
	e.set_meta(EAT_NEXT, now + a.eat_gap)


## 그림: 모래바람 둘레 (번짐 + 바깥 붓 고리 한 겹, 옅게 — 대장전 내내 떠 있어 큰 폭풍으로 보이던 것, 사용자 12-25), 혀 (먹 줄). 빨강 아님.
static func draw(e: Enemy, a: EnemyAuraData) -> void:
	if a.veil_beyond > 0.0 and not (e.is_stunned() or e.is_frozen()):
		InkPaint.wash(e, Vector2.ZERO, a.radius, a.veil_color)
		InkPaint.ring(e, Vector2.ZERO, a.radius, Color(a.veil_color, a.veil_color.a * VEIL_RING))
	var t: Array = e.get_meta(TONGUE, [])
	if not t.is_empty() and is_instance_valid(t[0]):
		var k := clampf((EnemyAttack.now_sec() - float(t[1])) / maxf(a.eat_windup, 0.01), 0.0, 1.0)
		var to := e.to_local((MetaRef.valid(t[0]) as Node2D).global_position) * k
		if to.length() > 2.0:  # 혀: 붓 꼬리 획 (분홍빛 먹, 빨강 인주 아님)
			InkPaint.tail(e, Vector2.ZERO, to.normalized(), to.length(), 7.0, Color(0.55, 0.25, 0.3, 0.85))


## 몰이꾼이 쓰러지면 흩어 둔 아군 간격을 되돌린다 (Enemy._on_died, 독립 검토).
static func on_owner_died(e: Enemy) -> void:
	var a := e.data.aura if e.data else null
	if a == null or a.spread_px <= 0.0 or not e.is_inside_tree():
		return
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o and o.has_meta(SPREAD_BASE):
			o.separation_radius = float(o.get_meta(SPREAD_BASE))
			o.remove_meta(SPREAD_BASE)
