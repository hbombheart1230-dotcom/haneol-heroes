class_name CritterMate
extends SummonCritter
## 풀벌레 변형의 짝나비 (38, 사용자 12-30 "풀벌레가 더 많이 인데 많이 안나오길래"): 변형은 앉는 큰 벌레가 적어 '더 많이'를 채우고도 나비가 줄어 보였다.
## 큰 벌레 하나(lead)의 입을 차례로 나눠 문다: 벌레가 무는 적마다 다음 나비가 그 적에게 가 앉는다. 입의 수와 때, 피해와 털기는 모두 큰 벌레 것이라 하나도 안 바뀐다.
## 큰 벌레가 대장에게 털리거나 맞으면 그 짝나비도 함께 튕겨 나가 사라진다 (메인 12-30). 입을 다 쓰고 떠난 것이면 함께 부른 다른 벌레에게 옮겨 붙고, 모두 떠나면 흩어진다.

const SITTING := &"critter_mates"  ## 풀벌레 무리(CritterSkill.GROUP)에는 안 든다: 마릿수·쌓임·털기의 셈에 안 잡힌다
const SIZE := 78.0  ## 작게: 큰 나비와 그 줄이 먼저 읽힌다
const GONE := 0.5
const CALL := &"critter_mate_call"  ## 영웅 메타: 몇 번째 부름인지. 물결을 기다리는 사이 다시 불렀으면 앞 부름의 것은 안 온다
const SOON := 0.15  ## 다시 부르면 앞서 부른 짝나비가 이만에 옅어진다 (새 나비와 겹쳐 너무 많지 않게)
const FAR := 700.0  ## 큰 벌레가 이보다 멀면 곁으로 (구역을 넘을 때 큰 벌레만 옮겨진다)
const THROWN := 380.0  ## 털려 나가는 빠르기 (px/초, 사라질 때까지 느려진다)
const SHOWN := 7  ## 번지는 나비: 앉은 나비가 이만큼까지 (줄을 긋는 큰 나비 셋과 더해 열)
const SHOWN_PREY := 8
const AFTER_WAVE := 1.2  ## 한 놈 물기: 물결이 지난 뒤에 온다 (겹치면 너무 많다). 대장이 그 전에 큰 벌레를 다 털었으면 안 오니, 무너진 대장처럼 못 터는 동안 빈 자리를 채운다

var lead: SummonCritter
var crew: Array[SummonCritter] = []  ## 함께 부른 큰 벌레들
var _away := Vector2.ZERO  ## 털려 나가는 쪽


## 변형으로 부른 큰 벌레들 crew에게. before = 변형이 없었으면 보였을 나비 수. 반환: 부르는 순간 나온 수.
static func call_in(s: CritterSkill, ctx: SkillContext, p_crew: Array[SummonCritter], before: int) -> int:
	if not is_instance_valid(ctx.fx):  # 그림 없는 시뮬
		return 0
	for n in ctx.player.get_tree().get_nodes_in_group(SITTING):
		var old := n as CritterMate
		if old.owner_node == ctx.player:
			old._leave()
	if s.flutter_ratio > 0.0:
		var many := maxi(mini(before, SHOWN) - p_crew.size(), 0)
		join(p_crew, many)
		return many
	var call: int = int(ctx.player.get_meta(CALL, 0)) + 1
	ctx.player.set_meta(CALL, call)
	TickDelay.after(ctx.player.get_parent(), AFTER_WAVE, func() -> void:
		var left: Array[SummonCritter] = []
		for c: Variant in p_crew:
			if is_instance_valid(c) and not c.is_queued_for_deletion() and is_instance_valid(c.target) and CritterSwat.is_boss_tier(c.target):
				left.append(c)
		if left.is_empty() or not is_instance_valid(left[0].owner_node) or int(left[0].owner_node.get_meta(CALL, 0)) != call:
			return
		join(left, maxi(mini(before, SHOWN_PREY) - p_crew.size(), 0)))
	return 0


## 큰 벌레들에게 짝나비 many마리를 돌아가며 붙인다.
static func join(leads: Array[SummonCritter], many: int) -> void:
	for i in many if not leads.is_empty() else 0:
		var c := leads[i % leads.size()]
		var m := CritterMate.new()
		m.lead = c
		m.crew = leads
		m.ctx = c.ctx
		m.owner_node = c.owner_node
		m.art = c.art
		m.art_size = minf(SIZE, c.art_size)
		m.lifetime = c.lifetime
		m.speed = c.speed * 1.15
		m.touch_radius = c.touch_radius
		m.perch = c.perch
		m.vary = true
		m.little = true
		m.add_to_group(SITTING)
		c.mates.append(m)
		c.ctx.add_to_world(m, c.global_position + Vector2.from_angle(TAU * (i + 0.5) / many) * 40.0)


## 큰 벌레 c가 t를 물었다: 이번 입은 다음 나비 차례.
static func turn(c: SummonCritter, t: Enemy) -> void:
	if c.mates.is_empty():
		return
	c.turns += 1
	var who := c.turns % (c.mates.size() + 1)
	if who > 0 and is_instance_valid(c.mates[who - 1]):  # 먼저 사라진 짝의 차례는 큰 벌레가 맡는다
		c.mates[who - 1].target = t


## 큰 벌레 c가 털렸다: 짝나비도 그 적의 몸에서 바깥으로.
static func throw_off(c: SummonCritter) -> void:
	for n: Variant in c.mates:
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			continue
		var m := n as CritterMate
		var from := c.target.global_position if is_instance_valid(c.target) else c.global_position
		m.global_position += m._sit
		m._sit = Vector2.ZERO
		var out := m.global_position - from
		m._away = out.normalized() if out.length() > 1.0 else Vector2.from_angle(m._wobble)
		m.lead = null
		m.crew = []
		m.target = null  # 앉는 자리를 비운다
		m.lifetime = minf(m.lifetime, m._age + GONE)
	c.mates.clear()


func _ready() -> void:
	_wobble = VfxRng.f() * TAU  # 그림 난수: 싸움의 난수 줄을 안 건드린다


func _physics_process(delta: float) -> void:
	_age += delta
	if _away != Vector2.ZERO:
		global_position += _away * THROWN * clampf((lifetime - _age) / GONE, 0.0, 1.0) * delta
		if _age >= lifetime:
			queue_free()
		queue_redraw()
		return
	if not is_instance_valid(lead) or lead.is_queued_for_deletion():
		_change()
	if lead == null:
		lifetime = minf(lifetime, _age + GONE)
	elif global_position.distance_to(lead.global_position) > FAR:
		global_position = lead.global_position + Vector2.from_angle(_wobble) * 40.0
		target = lead.target if is_instance_valid(lead.target) else null
	elif not is_instance_valid(target) or not target.health.is_alive() or lead.scattered:
		target = lead.target if is_instance_valid(lead.target) else null
	var goal := target.global_position if is_instance_valid(target) else lead.global_position if lead else global_position
	var to := goal - global_position
	var wob := Vector2.from_angle(_age * 9.0 + _wobble) * 40.0
	global_position += ((to.normalized() * speed) + wob) * delta if to.length() > 6.0 else wob * delta
	var near := to.length() <= touch_radius + 40.0
	_seat = CritterOrbit.seat(self) if near else Vector3.ZERO
	_sit = _sit.lerp(to + CritterOrbit.loose(self, _seat) if _seat.x > 0.0 else Vector2.from_angle(_wobble) * (perch if near else 0.0), minf(delta * 8.0, 1.0))
	CritterLook.step(self, delta)
	if _age >= lifetime:
		queue_free()
	queue_redraw()


## 앞서 부른 짝나비: 제자리에서 바로 옅어진다.
func _leave() -> void:
	if is_instance_valid(lead):
		lead.mates.erase(self)
	lead = null
	crew = []
	lifetime = minf(lifetime, _age + SOON)


func _change() -> void:
	lead = null
	for c: Variant in crew:
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			lead = c
			lead.mates.append(self)
			target = lead.target if is_instance_valid(lead.target) else null
			return
