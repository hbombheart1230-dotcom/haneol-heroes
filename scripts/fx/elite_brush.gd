class_name EliteBrush
extends RefCounted
## 무대 원소를 빌리는 정예·중장의 제 붓 획 (35, BossElementSet.elite): 베기·내려찍기·밀쳐내기·당기기·돌진·일섬.
## 사임당·낙뢰의 법: 획이 길을 따라 그어지고, 꼬리부터 마르고, 큰 한 방은 땅이 답한다. 그림만 — 판정·때·예고는 읽기만.
## 제 원소를 가진 대장과 elite가 빈 무대는 예전 그대로.

const K := EnemyAttackData.Kind
const LEAD := &"elite_brush"
const FULL_TURN := 359.0  ## 판정이 이만큼(도)부터 한 바퀴


## 이 적이 쓰는 벌 (없으면 null).
static func of(e: Enemy) -> EliteBrushData:
	var fx: EnemyFxSet = e.data.attack_fx if e and e.data else null
	var el := fx.element_set() if fx and fx.element == null else null
	return el.elite if el else null


## 맞기 전부터 긋는 획 (베기·밀쳐내기, 순수): 이 기술이 안 쓰면 null.
static func led(b: EliteBrushData, d: EnemyAttackData) -> ElementStrokeData:
	if b == null or d == null:
		return null
	if d.kind == K.CONE:
		return b.turn if b.turn and d.angle_degrees >= FULL_TURN else b.cone
	if d.kind == K.SLAM:
		return b.slam if stomps(d) else null
	if shoves(b, d):
		return b.shove
	return b.push if d.kind == K.SHOCKWAVE and b.push_moves.has(BossElementFx.move_id(d)) else null


## 한쪽으로 미는 밀쳐내기인가 (순수, 36). 뽑는 기술은 이름이 draw_name에만 있다.
static func shoves(b: EliteBrushData, d: EnemyAttackData) -> bool:
	return d.kind == K.SHOCKWAVE and b.shove != null and (b.shove_moves.has(BossElementFx.move_id(d)) or b.shove_moves.has(d.draw_name))


## 몸·무기로 땅을 내려치는가 (순수): 부르기·자세, 제 그림이 있는 것, 하늘에서 떨어지는 것(추·침·깃대), 여러 자리에 내리는 비는 아님.
static func stomps(d: EnemyAttackData) -> bool:
	return d.kind == K.SLAM and d.radius > 1.0 and d.strike_vfx == null and d.impact_vfx == null and d.marks == null \
		and d.spawn_on_strike == null and (d.drop_weight == null or d.drop_weight.falls == SlamWeightData.Falls.SHADOW)


## 이 적의 이 기술에 맞기 전부터 긋는 획: 내려찍기에 제 맞는 그림이 걸려 있으면 그것이 먼저 (null).
static func brush(e: Enemy, d: EnemyAttackData) -> ElementStrokeData:
	var b := of(e)
	var s := led(b, d)
	if s == null:
		return null
	if d.kind == K.SLAM and BossHitFx.pick(e, d, e.data.attack_fx) != null:
		return null
	return s


## 내려찍기를 제 획으로 긋는가 (EnemyLeap·SlamWeight: 땅굴의 검은 금과 돌먼지를 겹치지 않게).
static func slams(e: Enemy, d: EnemyAttackData) -> bool:
	return d != null and d.kind == K.SLAM and brush(e, d) != null


## 앞서 긋는 획의 나이 (순수): 칠 때(left = 0) 마지막 획까지 다 그어진다. 0 아래 = 아직 안 보임.
static func lead_age(full: float, left: float) -> float:
	return minf(full - left, full)


## 예고 시작 (BossElementFx.windup): 치기 직전에 그어질 획을 걸어 둔다. 늦춘 예고도 따라가고, 끊기면 사라진다.
static func windup(e: Enemy) -> void:
	drop(e)
	ChainSnareFx.arm(e)
	var d := e.attack.data if e.attack else null
	var s := brush(e, d)
	if s == null:
		return
	var out := _cast(e, d, s)
	if out.is_empty():
		return
	var full: float = s.draw_on + (out.back() as ElementStrokeFx).delay
	var who: WeakRef = weakref(e)
	for fx: ElementStrokeFx in out:
		var me: WeakRef = weakref(fx)
		fx.clock = func() -> float: return _follow(who.get_ref() as Enemy, me.get_ref() as ElementStrokeFx, d, full)
		fx._t = lead_age(full, e.attack.strike_left())
	e.set_meta(LEAD, out)


static func _follow(e: Enemy, fx: ElementStrokeFx, d: EnemyAttackData, full: float) -> float:
	if e == null or fx == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.data != d:
		return NAN
	_pose(e, fx, d)
	return lead_age(full, e.attack.strike_left())


## 몸이 밀리거나 겨눔이 돌면 획도 같이.
static func _pose(e: Enemy, fx: ElementStrokeFx, d: EnemyAttackData) -> void:
	fx.global_position = e.attack.target_point if d.kind == K.SLAM else e.global_position
	if (d.kind == K.CONE or fx.data.push_from > 0.0) and e.attack.aim_dir != Vector2.ZERO:
		fx.dir = e.attack.aim_dir.normalized()


static func drop(e: Enemy) -> void:
	for x: Variant in e.get_meta(LEAD, []):
		if is_instance_valid(x):
			(x as Node).queue_free()
	if e.has_meta(LEAD):
		e.remove_meta(LEAD)


static func _cast(e: Enemy, d: EnemyAttackData, s: ElementStrokeData) -> Array[ElementStrokeFx]:
	var none: Array[ElementStrokeFx] = []
	var f := Feedback.instance
	if f == null or f.fx == null:
		return none
	var tier := FxWeightData.tier_of(e, d)
	if d.kind == K.CONE:
		return ElementStrokeFx.cone(f.fx, s, e.global_position, e.attack.aim_dir, d.radius, d.angle_degrees,
			float(d.sweep_side) if d.sweep_side != 0 else BossElementFx.next_side(e), tier)
	if s.push_from > 0.0:
		return ElementStrokeFx.cone(f.fx, s, e.global_position, e.attack.aim_dir, d.radius, 360.0, 1.0, tier)
	return ElementStrokeFx.ring(f.fx, s, e.attack.target_point if d.kind == K.SLAM else e.global_position, e.attack.aim_dir, d.radius, d.ring_inner, tier)


## 걸어 둔 획을 맞는 틀의 모습으로 놓아 준다 (없거나 사라졌으면 지금 긋는다).
static func _land(e: Enemy, d: EnemyAttackData, s: ElementStrokeData) -> bool:
	var out: Array = e.get_meta(LEAD, [])
	if out.is_empty() or not out.all(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Node).is_queued_for_deletion()):
		drop(e)
		return not _cast(e, d, s).is_empty()
	e.remove_meta(LEAD)
	var full: float = s.draw_on + (out.back() as ElementStrokeFx).delay
	for fx: ElementStrokeFx in out:
		fx.clock = Callable()
		_pose(e, fx, d)
		fx._t = full
	return true


## 치는 순간 (EnemyAttackFx.strike): 제 획을 그었으면 true — 부르는 쪽은 옛 그림을 안 그린다.
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	var b := of(e)
	var f := Feedback.instance
	if b == null or d == null or e.attack == null or f == null or f.fx == null:
		return false
	var s := brush(e, d)
	if s:
		var ok := _land(e, d, s)
		if d.kind == K.SHOCKWAVE:
			_answer(e, d, null if shoves(b, d) else b.push_hit, e.global_position, d.radius, 0.0)
		elif d.kind == K.SLAM:
			_answer(e, d, b.slam_hit, e.attack.target_point, d.radius, 0.0)
		return ok
	if ChainSnareFx.strike(e, d):
		return true
	var from := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
	if d.kind == K.CHARGE and b.charge and d.length > 1.0:
		return _charge(e, d, b, from)
	if d.kind == K.PULL and b.pull and d.length > 1.0:
		var way := e.attack.aim_dir * pull_reach(from, e.attack.aim_dir, e.attack.target_point, d.length)
		return ElementStrokeFx.band(f.fx, b.pull, from + way, -way, way.length(), d.width * b.pull_wide, FxWeightData.tier_of(e, d), false) != null
	if cuts(b, d):
		var to := from + e.attack.aim_dir * d.length
		StrikeLead.at_hit(_answer.bind(e, d, b.cut_hit, to, d.width * b.cut_hit_k, cut_wait(b)))  # 끝 터짐은 맞는 틀에 (미리 긋는 중이면 붙잡아 둠)
		return ElementStrokeFx.band(f.fx, b.cut, from, to - from, d.length, d.width * b.cut_wide, FxWeightData.tier_of(e, d), false) != null
	return false


## 끌려오는 획이 겨눈 자리 앞에서 멈추는 거리: 영웅 몸을 덮지 않게.
const PULL_GAP := 45.0


## 끌려오는 획의 길이 (순수): 겨눈 자리 바로 앞에서 몸까지, 판정 띠 안에서.
static func pull_reach(from: Vector2, aim: Vector2, target: Vector2, length: float) -> float:
	return clampf((target - from).dot(aim) - PULL_GAP, length * 0.25, length)


## 끝 터짐을 늦추는 초: 붓끝은 빨리 나가 끝에서 느려지니 반이면 거의 끝에 닿는다. 미리 긋는 획은 맞는 틀에 이미 다 그어져 늦추지 않고,
## 겨눔이 바뀌어 맞는 틀에 새로 긋는 획은 붓끝을 기다린다 (12-29).
static func cut_wait(b: EliteBrushData) -> float:
	return 0.0 if StrikeLead.early() else b.cut.draw_on * 0.5


## 곧게 긋는 칼인가 (순수): 가로로 쓰는 띠·비스듬한 띠·미는 찌르기는 아님.
static func slashes(d: EnemyAttackData) -> bool:
	return d.kind == K.THRUST and d.length > 1.0 and not d.swept() and d.band_tilt_deg == 0.0 and d.push_distance <= 0.0


## 이 벌이 이 기술을 제 칼 획으로 긋나 (순수).
static func cuts(b: EliteBrushData, d: EnemyAttackData) -> bool:
	return b != null and b.cut != null and slashes(d) and not b.cut_skips.has(String(d.move_tag))


## 이 벌이 이 기술을 쇠사슬·밧줄로 던지나 (순수, 37): 묶는 올가미·끄는 갈고리.
static func chains(b: EliteBrushData, d: EnemyAttackData) -> bool:
	return b != null and b.chain != null and d != null and d.move_tag == &"창2" and d.length > 1.0 and d.kind in [K.THRUST, K.PULL]


## 돌진: 몸이 가는 동안 길을 따라 끌리고, 멈추는 틀에 땅이 답한다. 벽에 막히면 막힌 데까지만.
static func _charge(e: Enemy, d: EnemyAttackData, b: EliteBrushData, from: Vector2) -> bool:
	var stop := from + e.attack.aim_dir * d.length
	if e.data.boss_feel:
		stop = EnemyActions.charge_stop(e, stop)
	var way := stop - from
	if way.length() <= 1.0:
		return true
	if not ChargeFx.road_only:  # 달리는 돌진은 몸이 닿거나 설 때 (ChargeFx)
		_answer(e, d, b.charge_hit, stop, d.width * b.charge_hit_k, d.charge_time)
	return ElementStrokeFx.band(Feedback.instance.fx, b.charge, from, way, way.length(), d.width * b.charge_wide,
		FxWeightData.tier_of(e, d), false) != null


static func _answer(e: Enemy, d: EnemyAttackData, h: BossHitData, at: Vector2, r: float, wait: float) -> void:
	if h:
		BossHitFx.play(FxWeightData.data().hit(h, FxWeightData.tier_of(e, d)), at, r, 0.0, null, wait)


static var _dressed := {}


## 이 기술만 다른 원소로 입힌 벌 (EliteBrushData.moves_as, 한 번 만들어 둠). 없으면 그대로.
static func dressed(fx: EnemyFxSet, d: EnemyAttackData) -> EnemyFxSet:
	var el := fx.element_set() if fx and d and fx.element == null else null
	var to: BossElementSet = el.elite.moves_as.get(BossElementFx.move_id(d)) if el and el.elite else null
	if to == null:
		return fx
	var key := [fx, to]
	if not _dressed.has(key):
		_dressed[key] = fx.at_home(to)
	return _dressed[key]
