class_name EnemyAura
extends RefCounted
## 둘레에 미치는 힘 (EnemyData.aura, 수치는 EnemyAuraData): 매 틱 둘레 안 아군을 잠깐 빠르게, 영웅은 장판 안에서 느리게.
## 장판 그림은 몸 아래 옅은 먹물 얼룩 (화면을 가리지 않게, EnemyArt가 그린다).

## 한 틱에 걸어 두는 시간(초): 둘레를 벗어나면 곧 풀린다.
const HOLD := 0.25


static func tick(e: Enemy) -> void:
	var a := e.data.aura
	if a == null or e.health.is_dead():
		return
	if a.ally_speed_mult > 1.0:
		BeatBuff.tick(e, a)  # 늘 켜진 걸음 대신 박자 (몸짓 → 몰려옴 → 쉼)
	if a.push_return:
		PushReturn.tick(e, a) if MoveTier.reads(e) else PushReturn.rhythm(e, a)  # 보통: 밀림을 안 보고 박자마다 졸병 하나
	if a.dry_marks:
		dry_around(e, a.radius)
	if a.wake_attack:
		_tick_wake(e, a)
	if a.veil_beyond > 0.0 or a.eat_summons_min > 0 or a.spread_px > 0.0 or a.dodge_counter:
		AuraTricks.tick(e, a)
	if a.field_look:
		var f := PatchFloor.under(e, a.field_look, a.radius)
		f.hidden = e.has_meta(BossFlag.NO_SLOW)
		PatchFloor.tick(f, e.global_position, f.age + e.get_physics_process_delta_time(), 1.0, 1.0, MetaRef.valid(e.target) as Player)
	if a.field_slow_mult < 1.0 and not e.has_meta(BossFlag.NO_SLOW) and MetaRef.valid(e.target) is Player:
		var p := MetaRef.valid(e.target) as Player
		if not p.is_dashing() and p.global_position.distance_to(e.global_position) <= a.radius:
			p.slow_for(HOLD, a.field_slow_mult)


## 뿔나팔 깨우기: 둘레 안 기절한 아군이 wake_min 이상이면 다음 공격을 깨우기 외침으로 (공격 자신의 문을 거쳐 건다).
static func _tick_wake(e: Enemy, a: EnemyAuraData) -> void:
	var now := EnemyAttack.now_sec()
	MidAnswers._restore_if_dropped(e, null, now)
	if blowing(e):
		if MoveTier.allies(e):  # 정말 깨우는 난이도에서만 그림이 있다 (보통·어려움은 부는 동작과 소리뿐, 36)
			HornWakeFx.blow(e, a.wake_look, e.attack.windup_ratio())
		return
	if e.attack == null or e.is_stunned() or e.is_frozen() or now < float(e.get_meta(&"wake_next", 0.0)) or not MidAnswers.ready(e.attack):
		return
	if not MoveTier.reads(e):  # 보통: 기절을 안 보고 박자마다 외침 (깨우기는 wake()가 지옥부터만)
		if MoveTier.due(e, now) and MidAnswers.swap(e, a.wake_attack, now):
			MoveTier.mark(e, now)
		return
	# 어려움: 영웅이 아군을 기절시키면 외침 (깨우지는 않음), 지옥: 외침이 깨움 (wake, 아군과 합)
	if stunned_allies(e, a.radius) >= a.wake_min and MidAnswers.swap(e, a.wake_attack, now):
		e.set_meta(&"wake_next", now + a.wake_gap)


## 지금 깨우는 뿔을 불고 있나.
static func blowing(e: Enemy) -> bool:
	return e.attack != null and e.attack.state == EnemyAttack.State.WINDUP and e.data.aura != null and e.data.aura.wake_attack != null \
		and e.attack.data == e.data.aura.wake_attack


## 둘레 안 기절한 아군 수 (자신 빼고).
static func stunned_allies(e: Enemy, radius: float) -> int:
	var n := 0
	for o in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := o as Enemy
		if en and en != e and not en.health.is_dead() and en.is_stunned() and en.global_position.distance_to(e.global_position) <= radius:
			n += 1
	return n


## 지금 깨우면 정말 일어날 아군 (그림용): 얼어 있거나 쓰러진 적은 그대로 멈춰 있으니 뺀다.
static func sleepers(e: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for o in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := o as Enemy
		if en and en != e and en._stun_left > 0.0 and not en.is_frozen() and not en.health.is_dead() \
				and en.global_position.distance_to(e.global_position) <= e.data.aura.radius:
			out.append(en)
	return out


## 깨우기 외침이 칠 때: 둘레 안 아군의 남은 기절을 mult배로 (얼어붙음·넘어짐은 그대로).
static func wake(e: Enemy, mult: float) -> void:
	var a := e.data.aura if e.data else null
	if a == null or not MoveTier.allies(e):  # 깨우기 = 아군과 합 (지옥부터)
		return
	HornWakeFx.wake(e, sleepers(e), a.wake_look)
	for o in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := o as Enemy
		if en and en != e and en._stun_left > 0.0 and en.global_position.distance_to(e.global_position) <= a.radius:
			en._stun_left *= mult


## 등불 말리기: 둘레 안 적(자신 포함)의 짝패 표식(SynergyMark "syn_*")·느려짐을 지금 말린다. 기절·얼어붙음은 그대로.
static func dry_around(e: Enemy, radius: float) -> void:
	if e.is_stunned() or e.is_frozen():
		return
	var now := SynergyMark.now()
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o == null or o.health.is_dead() or o.global_position.distance_to(e.global_position) > radius:
			continue
		for k in o.get_meta_list():
			var s := String(k)
			if s.begins_with("syn_") and not s.ends_with("_told") and s != "syn_ink_trap" and float(o.get_meta(k)) > now:  # 먹 덫은 표식이 아니라 쉬는 시간
				o.set_meta(k, now)
		o._slow_left = 0.0


## 장판 그림: 반지름 radius 먹물 얼룩 + 테두리 (장판이 있을 때만).
static func draw(e: Enemy) -> void:
	var a := e.data.aura if e.data else null
	if a and a.dry_marks:  # 등불 빛: 옅은 금빛 번짐 + 붓 고리 (빨강·주황 아님, 피해·느려짐 없음)
		InkPaint.wash(e, Vector2.ZERO, a.radius, a.light_color)
		InkPaint.ring(e, Vector2.ZERO, a.radius, Color(a.light_color, a.light_color.a * 2.5))
	if a and (a.veil_beyond > 0.0 or a.eat_summons_min > 0):
		AuraTricks.draw(e, a)
	if a == null or a.field_slow_mult >= 1.0 or a.field_look or e.has_meta(BossFlag.NO_SLOW):
		return
	var st := InkUiStyle.default()  # 둘레(반지름)는 그대로, 겉모습만 먹 번짐 + 붓 고리
	InkPaint.wash(e, Vector2.ZERO, a.radius, Color(Ink.INK, a.field_alpha * st.wash_alpha_mult))
	InkPaint.ring(e, Vector2.ZERO, a.radius, Color(Ink.INK, a.field_alpha * 2.0 * st.ring_alpha_mult))
