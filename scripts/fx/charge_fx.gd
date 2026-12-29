class_name ChargeFx
extends RefCounted
## 달리는 돌진(ChargeRun: 졸병·정예·중장)의 그림을 몸의 때에 나눠 건다 (36, 12-28 메인): 떠날 때는 길만, 터짐은 몸이 닿은 자리(맞았을 때)나 멈춘 자리에서.
## 예전에는 예고 끝에 다 같이 그려 띠 끝이 몸보다 6~8틀 먼저 터졌다. 달리다 끊기면 터짐은 없다. 그림만 — 판정·때는 읽기만.

const K := EnemyAttackData.Kind
const IMPACT := EnemyFxSet.Slot.IMPACT

## EnemyAttackFx.strike를 부르는 동안만 참: 길만 긋고 터짐은 미룬다.
static var road_only := false


## 달리기 시작 (ChargeRun.launch).
static func launch(e: Enemy, r: ChargeRun) -> void:
	if RiderFx.launch(e, r):  # 말 탄 중장: 갈린 길과 버틴 자리가 따로 있다
		r.burst = true
		return
	road_only = true
	EnemyAttackFx.strike(e)
	road_only = false


## 몸 앞머리 (터짐 자리).
static func front(e: Enemy, r: ChargeRun, body: Vector2) -> Vector2:
	return body + (r.open - r.from).normalized() * e.body_radius * e.size_mult


## 닿았다: 몸 앞머리에서.
static func hit(e: Enemy, r: ChargeRun) -> void:
	_flash(e, r, true)
	_burst(e, r, r.from.lerp(r.base, clampf(r.elapsed / r.time, 0.0, 1.0)), true)


## 미끄러짐까지 끝나 섰다 (트윈의 끝 — 누가 끊었으면 안 온다).
static func stood(e: Enemy, r: ChargeRun) -> void:
	if not e.health.is_dead() and not e.is_stunned():
		_flash(e, r, false)
		_burst(e, r, e.global_position, false)


## 대장이 빗나가 섰다 (BossRun): 터짐만 (땅 울림은 SlamBeat.answer가 제 때에).
static func stopped(e: Enemy, r: ChargeRun) -> void:
	if not e.health.is_dead() and not e.is_stunned():
		_burst(e, r, e.global_position, false)


## '맞았다' 그림(TroopHitFx: 번쩍·붓 호)은 정말 맞은 틀에만, 빗나가 선 자리에는 땅 울림(SlamBeat)과 먼지만 (36, 메인 12-29).
## 끝 틱에는 섰다가 먼저 오고 맞음이 뒤따를 수 있어, 맞음은 늘 그린다. 땅 울림은 한 번.
static func _flash(e: Enemy, r: ChargeRun, landed: bool) -> void:
	if landed or not r.flashed:
		TroopHitFx.strike(e, r.d, int(landed))
	if not r.flashed:
		r.flashed = true
		r.rang = SlamBeat.charge_landed(e, r.d)


static func _burst(e: Enemy, r: ChargeRun, body: Vector2, landed: bool) -> void:
	if r.burst:
		return
	r.burst = true
	if Feedback.instance and Feedback.instance.fx:
		_draw(e, r, front(e, r, body), (r.open - r.from).normalized(), landed)


## 이 돌진은 길 대신 맞는 순간만 그리나 (BossElementFx.burst가 묻는다): 떠날 때는 아무것도 안 그리고 터짐에 맡긴다.
static func holds(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet) -> bool:
	return road_only and (BossHitFx.pick(e, d, fx) is BossHitData or _flow(d, fx) != null) if fx else false


static func _flow(d: EnemyAttackData, fx: EnemyFxSet) -> Resource:
	return fx.element_set().bursts.get(BossElementFx.move_id(d)) if BossElementFx.on(fx) else null


## 터짐 하나: 제 붓의 답 → 기술에 걸린 맞는 순간 → 흐름 터짐 → 맞닿음 그림. 길만 있는 기술 (벤 자국·언 길)은 없음.
static func _draw(e: Enemy, r: ChargeRun, at: Vector2, aim: Vector2, landed: bool) -> void:
	var d := r.d
	var b := EliteBrush.of(e)
	if b and b.charge and d.length > 1.0:
		EliteBrush._answer(e, d, b.charge_hit, at, d.width * b.charge_hit_k, 0.0)
		return
	var fx := EliteBrush.dressed(EnemyAttackFx._fx_of(e), d)
	if CommanderBasic.is_basic(d) or (fx and fx.element_set() and fx.element_set().cut_for(BossElementFx.move_id(d), d)) or RoadFx.of(fx, d):
		return
	var tier := FxWeightData.tier_of(e, d)
	var h: Resource = BossHitFx.pick(e, d, fx) if fx else null
	if h:  # 붓 획·벤 자국이 걸린 기술은 떠날 때 이미 그었다
		if h is BossHitData:
			BossHitFx.play(FxWeightData.data().hit(h as BossHitData, tier), at, d.width)
		return
	if fx and _flow(d, fx):
		FlowBurstFx.play(Feedback.instance.fx, _flow(d, fx), at, aim, d.width)
		return
	if landed:
		_impact(e, d, fx, at, aim)
	elif fx and not r.rang:  # 빗나가 선 자리: 밝은 맞닿음 그림 없이 바닥 먼지만
		GroundHitFx.burst(at, d.width * 0.5, false, false, GroundHitFx.troop_kind())


## 맞닿음 그림 (EnemyAttackFx.strike의 끝과 같은 셈, 자리만 몸 앞머리).
static func _impact(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet, at: Vector2, aim: Vector2) -> void:
	var fr := EnemyAttackFx.frame_of(e.data, fx)
	var t := fr.tier(SkillGrowthData.mode, false) if fr else 0
	var boost := maxf(fx.boost() if fx else 1.0, FxWeightData.data().art_k(t))
	var i := BossElementFx.donut_fit(EnemyAttackFx.pick(d, fx, IMPACT), d, fx.boost() if fx else 1.0)
	i = FxWeightData.data().art(BorrowedMoveLook.timed(fx, d, EnemyAttackFx.framed(i, fx, t, fr)), t)
	if i == null:
		return
	var p := {"strip": false, "pos": at, "dir": aim, "fit": 0.0}
	i = BorrowedMoveLook.snug(fx, d, IMPACT, i, p)
	if i == null:
		return
	BorrowedMoveLook.tip_scatter(fx, d, p)
	ArtTrim.wrap(fx, d, at, e.attack, func() -> void: EnemyAttackFx.play(BossBrush.adopt(i, fx), p, EnemyAttackFx._scale(e, fx),
		fx != null and fx.art_under_bodies, boost, fr.free_radius(i, t) if fr else 0.0))
