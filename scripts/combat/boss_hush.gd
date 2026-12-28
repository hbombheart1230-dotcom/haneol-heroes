class_name BossHush
extends RefCounted
## 우두머리 큰 한 방 동안 다른 적은 새 공격을 시작하지 않는다 (BossHushData). EnemySetup이 우두머리 아닌 적의
## EnemyAttack.hush_hold에 걸고, 무리 일제 사격(FormationBrain.why_not)·북 박자(DrumVolley)도 같은 것을 본다.

const DATA := preload("res://data/combat/boss_hush.tres")
const HUSHED := &"boss_hushed"
const DEFER_FROM := &"boss_defer_from"
const DEFER_LAST := &"boss_defer_last"
## 미루기 확인이 이보다 오래 끊겼으면 (다른 문이 닫혀 있었음) 미룬 시간을 새로 잰다 (독립 검토 063e9b57).


## EnemyAttack.hush_hold가 부른다: 멈춰야 하면 참. 멈췄다 풀리는 순간엔 release_spread 안에서 흩어진 시간만큼 더 쉰다
## (풀린 적이 한 프레임에 몰려 시작하지 않게). 흩음은 적 씨앗 + 판 시계(EnemyAttack.now_sec, 시뮬은 시뮬 시간)로 정해져 시뮬이 실행마다 같다 (엔진 프레임 수는 시뮬에서 벽시계를 따라 흔들림).
static func gate(e: Enemy, data: BossHushData = DATA) -> bool:
	if holds(e, data):
		e.set_meta(HUSHED, true)
		return true
	if not e.has_meta(HUSHED):
		return false
	e.remove_meta(HUSHED)
	if data.release_spread <= 0.0 or e.attack == null:
		return false
	var k := float(posmod(hash([e._seed_id(), roundi(EnemyAttack.now_sec() * 60.0)]), 1000)) / 1000.0
	e.attack.hold(data.release_spread * k)
	return k > 0.0


## 멈춘 적이 서서 기다릴 거리 (영웅까지, px). 멈추지 않았거나 keep_off 0이면 0.
## 공격 닿는 거리 안쪽으로 잡아 풀리면 바로 칠 수 있다. 접촉 감지 원은 영웅 ContactSensor (없으면 SENSOR_R).
static func keep_dist(e: Enemy, data: BossHushData = DATA) -> float:
	if data == null or (data.keep_off <= 0.0 and data.aside_dist <= 0.0) or not e.has_meta(HUSHED):
		return 0.0
	var w := why(e, data)
	if w == Why.NONE:
		return 0.0
	var d := 0.0
	if data.keep_off > 0.0:
		d = _sensor_r(MetaRef.valid(e.target) as Player) + _body_r(e) + data.keep_off
		if e.attack and e.attack.data:
			d = minf(d, e.attack.data.trigger_range - data.keep_inside)
	if w == Why.BIG or (w == Why.BIG_FRENZY and BossEscort.is_escort(e)):  # 광폭 전 큰 한 방: 비켜서서 길을 연다 (12-23), 호위는 광폭 중에도 (12-25)
		d = maxf(d, data.aside_dist)
	return d


const SENSOR_R := 30.0  # 영웅 ContactSensor를 못 찾을 때만 (main.tscn 원 30과 같게)


static func _sensor_r(p: Player) -> float:
	if p == null or p.contact_sensor == null:
		return SENSOR_R
	for c in p.contact_sensor.get_children():
		var cs := c as CollisionShape2D
		if cs and cs.shape is CircleShape2D:
			return (cs.shape as CircleShape2D).radius * absf(cs.global_scale.x)
	return SENSOR_R


static func _body_r(e: Enemy) -> float:
	var cs := e.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is CircleShape2D:
		return (cs.shape as CircleShape2D).radius * absf(cs.global_scale.x)
	return e.body_radius * e.size_mult


## 멈추는 까닭: QUIET 숨죽이기 답 · CONTROL 디버프 뒤 쉼 · BIG 광폭 전 큰 한 방 (비켜서기) · BIG_FRENZY 광폭 큰 한 방 (풀리지 않은 적).
enum Why { NONE, QUIET, CONTROL, BIG, BIG_FRENZY }

## 풀린 졸병 예고 수 세기: 물리 걸음마다 한 번만 세어 나눠 쓴다 (적마다 무리 전체를 돌지 않게, S20).
## 같은 걸음 안에서 누가 예고를 시작하면 (EnemyAttack.active_windups가 바뀜) 다시 센다 — 둘이 함께 시작하지 않게.
static var _tell_frame := -1
static var _tell_windups := -1
static var _tells := 0


## 적 e가 지금 새 공격을 시작하면 안 되는가.
static func holds(e: Enemy, data: BossHushData = DATA) -> bool:
	return why(e, data) != Why.NONE


## 적 e가 지금 새 공격을 시작하면 안 되는 까닭 (NONE = 시작해도 됨).
static func why(e: Enemy, data: BossHushData = DATA) -> Why:
	if is_instance_valid(e) and PilsalQuiet.quiet(e):  # 숨죽이기 답 앞뒤: 졸병·대형·북 박자까지 새 공격 없음 (갈다합 12-23)
		return Why.QUIET
	if data == null or not data.enabled or not is_instance_valid(e) or e.data == null or e.data.is_boss:
		return Why.NONE
	if not data.include_trash and e.data.boss_feel == null and not e.data.is_elite:
		return Why.NONE
	for n in e.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var b := n as Enemy
		if b == null or b == e or not b.data or not b.data.is_boss or b.health == null or b.health.is_dead():
			continue
		if data.radius > 0.0 and b.global_position.distance_to(e.global_position) > data.radius:
			continue
		if (data.control_rest and BossFairGate.resting(b)) or BossDebuff.quiet(b):
			return Why.CONTROL  # 끌기·묶기·디버프로 붙든 동안과 그 뒤 쉼: 다른 적도 새 공격 없음 (12-23)
		if big_tell(b, data):
			if not BossFrenzy.on(b):
				return Why.BIG
			if frees_trash(b, e, data) and not trash_full(e, data) and not CommanderBasic.trash_full(b, e):  # 상한 둘 다 (틀 공통 + 시마즈 대장 평타 값)
				continue  # 광폭: 졸병은 같이 덤빈다 (동시 상한 안에서, 필살 동안은 숨죽임)
			return Why.BIG_FRENZY
	return Why.NONE


## 광폭 틀 우두머리 b의 큰 한 방 동안 졸병 e는 숨죽이지 않나 (필살 동안은 숨죽임). 시마즈 대장 평타 값(CommanderBasic)도 그대로 본다.
static func frees_trash(b: Enemy, e: Enemy, data: BossHushData = DATA) -> bool:
	if e.data == null or e.data.boss_feel != null or e.data.is_elite or BossBigBeat.active(b) or BossFrenzySkill.quiet(b):  # 포효 뒤 첫 광폭 기술도 혼자
		return false
	return (data.frenzy_trash_free and BossFrame.of(b) != null and BossFrenzy.on(b)) or CommanderBasic.frees_trash(b, e)


## 풀린 졸병의 동시 예고가 상한인가 (지금 예고 중인 다른 졸병 수). 걸음마다 한 번만 센다.
static func trash_full(e: Enemy, data: BossHushData = DATA) -> bool:
	if data.frenzy_trash_cap <= 0:
		return false
	var f := Engine.get_physics_frames()
	if f != _tell_frame or EnemyAttack.active_windups != _tell_windups:
		_tell_frame = f
		_tell_windups = EnemyAttack.active_windups
		_tells = 0
		for x in e.get_tree().get_nodes_in_group(Enemy.GROUP):
			var o := x as Enemy
			if o == null or o.attack == null or o.data == null or o.data.is_boss or o.data.is_elite or o.data.boss_feel:
				continue
			_tells += int(o.attack.state == EnemyAttack.State.WINDUP)
	var mine := int(e.attack != null and e.attack.state == EnemyAttack.State.WINDUP)
	return _tells - mine >= data.frenzy_trash_cap


## 우두머리 b가 큰 한 방을 겨누는 중인가 (또는 친 뒤 tail초 안).
static func big_tell(b: Enemy, data: BossHushData = DATA) -> bool:
	if BossBigBeat.active(b) or BossFrenzySkill.running(b) or BossFrenzySkill.quiet(b):
		return true  # 큰 박자·광폭 새 기술: 외침부터 쓰러짐 창 끝까지 (BigBeatData)
	var a := b.attack
	if a == null or a.data == null or not BigHit.applies_to(b):
		return false
	if DrawnMoveDue.waiting_big(a):
		return true  # 지옥 대장: 앞세울 큰 한 방이 기다리는 중 (골라 둔 것은 작은 기술일 수 있다)
	if not BigHit.is_big(a.data):
		# 연속기 사슬 뒤에 큰 한 방이 있으면 첫 단계부터 끝까지 (단계 사이 쉼 포함) 멈춘다: 이어치기는 미루기·pre_hush를 건너뛰어
		# 앞 단계 동안 시작한 주변 예고가 큰 한 방과 겹치던 것 (광폭 뒤 겹침 20건 중 14건, 메인 2026-12-02 경우 기록)
		return data.hush_whole_chain and chain_has_big(a.data) and (a.state != EnemyAttack.State.READY or _chain_gap(a, data))
	if a.state == EnemyAttack.State.WINDUP or (data.hush_whole_chain and a.state == EnemyAttack.State.READY and _chain_gap(a, data)):
		return true
	if a.state == EnemyAttack.State.READY and b.has_meta(DEFER_FROM) 			and a.age - float(b.get_meta(DEFER_LAST, -INF)) <= data.defer_gap:
		return true  # 큰 한 방 직전 (pre_hush·미루는 중): 주변 새 공격을 먼저 멈춘다
	return data.tail > 0.0 and a.state != EnemyAttack.State.READY and a.since_strike() < data.tail


## 이어치기 단계 사이 쉼 (준비 상태로 다음 단계를 기다림): chain_gap_max초까지만 (친 뒤부터). 우두머리가 화면 밖에 있거나
## 내닫기 중이면 다음 단계가 시작되지 않아 주변이 끝없이 멈추던 것을 막는다 (독립 검토).
static func _chain_gap(a: EnemyAttack, data: BossHushData) -> bool:
	return a.is_chaining() and a.since_strike() < data.chain_gap_max


## 공격 d의 이어치기 사슬 뒤쪽에 큰 한 방이 있나 (d 자신은 빼고, 사슬이 돌아도 끝나게 8단계까지).
static func chain_has_big(d: EnemyAttackData) -> bool:
	var f := d.follow_up if d else null
	for i in 8:
		if f == null:
			return false
		if BigHit.is_big(f):
			return true
		f = f.follow_up
	return false


## 우두머리 b가 지금 큰 한 방 예고를 미뤄야 하나 (EnemyAttack.big_defer가 부른다, 모든 다른 문이 열렸을 때만).
## pre_hush초는 늘 먼저 쉰다 (그동안 big_tell이 참이라 주변 적이 새 공격을 시작하지 않음, 메인 2026-12-02 새 안).
## 그 뒤에도 화면 안 다른 적 예고가 떠 있으면 처음부터 defer_max초까지 더 미룬다 (안 '가'). 다 되면 그냥 시작.
static func defer(b: Enemy, data: BossHushData = DATA) -> bool:
	if data == null or not data.enabled or (data.defer_max <= 0.0 and data.pre_hush <= 0.0) or not is_instance_valid(b) 			or b.attack == null or not BigHit.is_big(b.attack.data) or not BigHit.applies_to(b):
		return false
	var cb := CommanderBasic.of(b)
	if cb and cb.data.frenzy_trash_free and cb.frenzy():
		return false  # 광폭: 앞 숨죽임·미루기 없이 바로 (빈 틈 없애기)
	var now := b.attack.age  # 판 벽시계가 아니라 우두머리 틱 시간: 타격 멈춤(time_scale)·느린 프레임에 끊긴 것으로 보지 않는다 (독립 검토)
	var from: float = b.get_meta(DEFER_FROM, -INF)
	var last: float = b.get_meta(DEFER_LAST, -INF)
	b.set_meta(DEFER_LAST, now)
	var hs := hold_scale(b)  # 보스 틀: 자기 붙잡기를 짧게 (BossFrameData.hold_scale)
	var pre := data.pre_hush * hs
	var telling := data.defer_max > 0.0 and others_telling(b, data)
	if pre <= 0.0 and not telling:
		b.remove_meta(DEFER_FROM)
		return false
	if from == -INF or now - last > data.defer_gap:  # 처음이거나 매 틱 이어 부른 게 아니면 (그사이 다른 문이 닫혀 있었음) 새로 잰다
		from = now
		b.set_meta(DEFER_FROM, from)
	var waited := now - from
	if waited < pre:
		return true
	return telling and waited < maxf(data.defer_max * hs, pre)  # 다 되면 이어지는 동안은 계속 거짓 (그냥 시작)


## 우두머리 b 자신의 붙잡기 배율 (보스 틀 hold_scale, 틀이 없으면 1).
static func hold_scale(b: Enemy) -> float:
	var f := BossFrame.of(b)
	return clampf(f.hold_scale, 0.0, 1.0) if f else 1.0


## b 말고 다른 적이 지금 예고 중인가 (범위 radius, 0이면 전장 전체).
static func others_telling(b: Enemy, data: BossHushData = DATA) -> bool:
	var host := b.get_parent()
	if host == null:
		return false
	for n in host.get_children():
		var e := n as Enemy
		if e == null or e == b or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.health == null or e.health.is_dead():
			continue
		if data.radius > 0.0 and e.global_position.distance_to(b.global_position) > data.radius:
			continue
		if data.defer_screen_margin >= 0.0 and not _seen(host as EnemySpawner, e, data.defer_screen_margin):
			continue
		return true
	return false


## 예고가 화면 안(가장자리 밖 margin까지)에 보이나: 적 몸이나 예고 자리 둘 중 하나라도. 카메라를 모르면 참.
static func _seen(sp: EnemySpawner, e: Enemy, margin: float) -> bool:
	if sp == null or not sp.is_inside_tree() or not is_instance_valid(sp.target):
		return true
	var half := sp.view_half()
	if half == Vector2.INF or half == Vector2.ZERO:
		return true
	var c: Vector2 = (MetaRef.valid(sp.target) as Node2D).global_position
	for p: Vector2 in [e.global_position, e.attack.target_point]:
		var off := (p - c).abs()
		if off.x <= half.x + margin and off.y <= half.y + margin:
			return true
	return false
