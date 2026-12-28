class_name CanvasForms
extends RefCounted
## 화폭 변형 (32): 화폭의 마지막 조임이 끝난 자리에서
## 풀리는 화폭 (unroll_ratio): 닫힌 화폭의 먹이 풀리며 바깥 끝까지 휩쓴다. 먹의 앞이 지나는 적마다 한 번 맞고 졸병은 바깥으로 튄다.
## 조이는 화폭 (clamp_ratio): 풀림의 정반대. 먹 획 셋이 가장 센 적의 둘레를 돌며 감겨 들고, 다 조여진 순간 크게 죈다. 바로 곁의 적은 BESIDE 몫.
## 피해는 물리 틱(TickDelay)으로, 때와 자리는 그림(SaCanvasFormFx)과 같은 셈.

const SPREAD := 0.36                      ## 먹이 끝까지 풀리는 초
const WAVES := 12                         ## 풀리는 동안 맞는지 보는 횟수
const PUSH := 90.0
const TO_BOSS := 0.15                     ## 풀리는 화폭이 대장급에게 주는 몫 (쓸어버리기의 자리는 떼)
const BEATS: Array[float] = [0.3, 0.52, 0.7]  ## 맞는 때 (감기 시작하고부터)
const SHARE: Array[float] = [0.15, 0.2, 0.65]
const ROOM := 120.0                      ## 죄는 폭: 적 몸에서 이만큼 더 (맞는 곳 = 다 감긴 획의 바깥 끝)
const CLEAR := 80.0                      ## 감기 시작할 때 곁의 졸병을 이만큼 밀어낸다 (센 적만 남는다, 피해 없음)
const BESIDE := 0.2


static func on(s: CanvasSkill) -> bool:
	return s.unroll_ratio > 0.0 or s.clamp_ratio > 0.0


## 밀리는 적인가: 대장·중장, 붙박이 물체(깃발·방패·목책·필살 답 물체 = 밀림 배율 0), 솟는 중·숨은 중·공중은 아니다.
static func pushable(en: Enemy) -> bool:
	if CritterSwat.is_boss_tier(en) or (en.data and en.data.knockback_scale <= 0.01):
		return false
	return not (AirJuggle.flying(en) or EnemyLeap.is_hidden(en) or SpawnEntry.rising(en))


## center에 화폭을 펼친 순간 부른다.
static func after(s: CanvasSkill, ctx: SkillContext, center: Vector2, r: float) -> void:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var host := ctx.player.get_parent()
	var gen := CastLife.zone_of(ctx)  # 구역을 넘기면 남은 타를 내지 않는다
	if s.clamp_ratio > 0.0:
		TickDelay.after(host, s.delay + s.form_gap, func() -> void: _clamp(s, ctx, center, r, gen))
	else:
		TickDelay.after(host, s.delay + s.form_gap, func() -> void: _unroll(s, ctx, center, minf(r, s.reach_end()), gen))


## 풀리는 먹의 앞 (끝의 몫, 0~1). 처음에 확 나가 끝에서 눌러앉는다. 그림과 피해가 같이 쓴다.
static func front(k: float) -> float:
	var u := 1.0 - clampf(k, 0.0, 1.0)
	return 1.0 - u * u


static func _unroll(s: CanvasSkill, ctx: SkillContext, center: Vector2, reach: float, gen: int) -> void:
	if CastLife.over(ctx, gen):
		return
	SaCanvasFormFx.unroll(ctx, center, reach)
	var dmg := maxi(roundi(s.power() * s.unroll_ratio), 1)
	var done := {}
	for i in range(1, WAVES + 1):
		var k := float(i) / WAVES
		TickDelay.after(ctx.player.get_parent(), SPREAD * k, func() -> void: _wash(ctx, center, reach, front(k), dmg, done, gen))


## center에서 way 쪽으로 뻗을 수 있는 몫 (0~1): 영웅(home)에서 340 안에서 끝난다. 짝패 먹에서 난 나비의 그림과 피해가 같이 쓴다 (화폭은 놓인 가운데에서 재니 안 쓴다). 순수 계산.
static func room(center: Vector2, home: Vector2, way: Vector2, reach: float) -> float:
	var off := center - home
	var along := off.dot(way)
	var inside := along * along - off.length_squared() + FoeSpot.SEEK * FoeSpot.SEEK
	return clampf((sqrt(maxf(inside, 0.0)) - along) / maxf(reach, 1.0), 0.0, 1.0)


## 먹의 앞(k = 끝까지의 몫) 안쪽의 적 가운데 아직 안 맞은 적. 반환: 맞힌 수 (시험).
static func _wash(ctx: SkillContext, center: Vector2, reach: float, k: float, dmg: int, done: Dictionary, gen: int) -> int:
	if CastLife.over(ctx, gen):
		return 0
	var n := 0
	for en in StrongestFoe.within(ctx.enemies_in_radius(center, reach * k), center, reach + 60.0):  # 여유 = 적 몸
		if done.has(en.get_instance_id()) or not en.health.is_alive() or en._damage_mult <= 0.0 or not en.health.damageable:  # 지금 무적이면 몫을 쓰지 않는다
			continue
		var big := StrongestFoe.rank(en) >= 2
		if not ctx.tick_hit(en, maxi(roundi(dmg * TO_BOSS), 1) if big else dmg):  # 안 맞았으면 몫을 쓰지 않는다
			continue
		done[en.get_instance_id()] = true
		n += 1
		if is_instance_valid(en) and en.health.is_alive() and pushable(en):
			ComboSteps.push_out(en, center, PUSH, 0.0)
	return n


static func _clamp(s: CanvasSkill, ctx: SkillContext, center: Vector2, r: float, gen: int) -> void:
	if CastLife.over(ctx, gen):
		return
	var spot := FoeSpot.pick(ctx, center, r, ROOM, center, s.reach_end())
	if spot == null:
		return
	SaCanvasFormFx.clamp_on(ctx, spot)
	for en in ctx.enemies_in_radius(spot.at, spot.half):
		if en != spot.foe() and en.health.is_alive() and StrongestFoe.rank(en) == 0 and pushable(en):
			ComboSteps.push_out(en, spot.at, CLEAR, 0.0)
	for i in BEATS.size():
		var last := i == BEATS.size() - 1
		spot.strike(ctx, BEATS[i], maxi(roundi(s.power() * s.clamp_ratio * SHARE[i]), 1), BESIDE, last)
	TickDelay.after(ctx.player.get_parent(), BEATS[-1], func() -> void:
		if not FoeSpot.over(ctx):
			ctx.shake(0.25))
