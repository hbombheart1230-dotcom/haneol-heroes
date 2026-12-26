class_name CanvasForms
extends RefCounted
## 화폭 변형 (32): 완성의 작은 화폭(twin) 대신, 큰 화폭의 마지막 조임과 먹 휘감김이 끝난 자리에서
## 풀리는 화폭 (unroll_ratio): 안으로 감겼던 먹이 반대로 풀리며 바깥 끝까지 휩쓴다. 먹의 앞이 지나는 적마다 한 번 맞고 졸병은 바깥으로 튄다.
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


## center에 화폭을 펼친 순간 부른다.
static func after(s: CanvasSkill, ctx: SkillContext, center: Vector2, r: float) -> void:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var host := ctx.player.get_parent()
	var home := ctx.player.global_position
	if s.clamp_ratio > 0.0:
		TickDelay.after(host, s.delay + s.curl_secs * 0.8, func() -> void: _clamp(s, ctx, center, r, home))
	else:
		TickDelay.after(host, s.delay + s.curl_secs, func() -> void: _unroll(s, ctx, center, minf(r, FoeSpot.SEEK), home))


## 풀리는 먹의 앞 (끝의 몫, 0~1). 처음에 확 나가 끝에서 눌러앉는다. 그림과 피해가 같이 쓴다.
static func front(k: float) -> float:
	var u := 1.0 - clampf(k, 0.0, 1.0)
	return 1.0 - u * u


static func _unroll(s: CanvasSkill, ctx: SkillContext, center: Vector2, reach: float, home: Vector2) -> void:
	if FoeSpot.over(ctx):
		return
	SaCanvasFormFx.unroll(ctx, center, reach, home)
	var dmg := maxi(roundi(s.damage * s.damage_mult * s.unroll_ratio), 1)
	var done := {}
	for i in range(1, WAVES + 1):
		var k := float(i) / WAVES
		TickDelay.after(ctx.player.get_parent(), SPREAD * k, func() -> void: _wash(ctx, center, reach, front(k), dmg, done, home))


## center에서 way 쪽으로 뻗을 수 있는 몫 (0~1): 끌어 조준한 화폭도 영웅(home)에서 340 안에서 끝난다. 그림과 피해가 같이 쓴다. 순수 계산.
static func room(center: Vector2, home: Vector2, way: Vector2, reach: float) -> float:
	var off := center - home
	var along := off.dot(way)
	var inside := along * along - off.length_squared() + FoeSpot.SEEK * FoeSpot.SEEK
	return clampf((sqrt(maxf(inside, 0.0)) - along) / maxf(reach, 1.0), 0.0, 1.0)


## 먹의 앞(k = 끝까지의 몫) 안쪽, 화면 안의 적 가운데 아직 안 맞은 적. 반환: 맞힌 수 (시험).
static func _wash(ctx: SkillContext, center: Vector2, reach: float, k: float, dmg: int, done: Dictionary, home: Vector2) -> int:
	if FoeSpot.over(ctx):
		return 0
	var n := 0
	for en in StrongestFoe.fair(ctx.enemies_in_radius(center, reach * k), home):
		if en.global_position.distance_to(center) - ctx.edge_of(en) > reach * k * room(center, home, center.direction_to(en.global_position), reach):
			continue
		if done.has(en.get_instance_id()) or not en.health.is_alive() or en._damage_mult <= 0.0 or not en.health.damageable:  # 지금 무적이면 몫을 쓰지 않는다
			continue
		done[en.get_instance_id()] = true
		n += 1
		var big := StrongestFoe.rank(en) >= 2
		ctx.tick_hit(en, maxi(roundi(dmg * TO_BOSS), 1) if big else dmg)
		if is_instance_valid(en) and en.health.is_alive() and CanvasSwirl.draggable(en):
			ComboSteps.push_out(en, center, PUSH, 0.0)
	return n


static func _clamp(s: CanvasSkill, ctx: SkillContext, center: Vector2, r: float, home: Vector2) -> void:
	if FoeSpot.over(ctx):
		return
	var spot := FoeSpot.pick(ctx, center, r, ROOM, home)
	if spot == null:
		return
	SaCanvasFormFx.clamp_on(ctx, spot)
	for en in ctx.enemies_in_radius(spot.at, spot.half):
		if en != spot.foe() and en.health.is_alive() and StrongestFoe.rank(en) == 0 and CanvasSwirl.draggable(en):
			ComboSteps.push_out(en, spot.at, CLEAR, 0.0)
	for i in BEATS.size():
		var last := i == BEATS.size() - 1
		spot.strike(ctx, BEATS[i], maxi(roundi(s.damage * s.damage_mult * s.clamp_ratio * SHARE[i]), 1), BESIDE, last)
	TickDelay.after(ctx.player.get_parent(), BEATS[-1], func() -> void:
		if not FoeSpot.over(ctx):
			ctx.shake(0.25))
