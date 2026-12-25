class_name CanvasForms
extends RefCounted
## 화폭 변형 (32): 완성의 작은 화폭(twin) 대신, 큰 화폭의 마지막 조임과 먹 휘감김이 끝난 자리에서
## 겹화폭 (unroll_ratio): 안으로 감겼던 먹이 반대로 풀리며 바깥 끝까지 휩쓴다. 먹의 앞이 지나는 적마다 한 번 맞고 졸병은 바깥으로 튄다.
## 조이는 병풍 (clamp_ratio): 먹 획이 가장 센 적의 양옆에 병풍처럼 서서 세 번 좁혀 들고, 마지막에 맞부딪친다. 바로 곁의 적은 BESIDE 몫.
## 피해는 물리 틱(TickDelay)으로, 때와 자리는 그림(SaCanvasFormFx)과 같은 셈.

const SEEK := 340.0
const SPREAD := 0.36                      ## 먹이 끝까지 풀리는 초
const WAVES := 12                         ## 풀리는 동안 맞는지 보는 횟수
const PUSH := 90.0
const TO_BOSS := 0.3                      ## 겹화폭이 대장급에게 주는 몫 (쓸어버리기의 자리는 떼)
const STAND := 0.18                       ## 병풍이 다 서는 초
const BEATS: Array[float] = [0.3, 0.52, 0.7]  ## 조이는 때 (서기 시작하고부터)
const SHARE: Array[float] = [0.22, 0.28, 0.5]
const LOCK := 0.1                         ## 닿기 이만큼 전에 자리를 못박는다
const BESIDE := 0.2


static func on(s: CanvasSkill) -> bool:
	return s.unroll_ratio > 0.0 or s.clamp_ratio > 0.0


## center에 화폭을 펼친 순간 부른다.
static func after(s: CanvasSkill, ctx: SkillContext, center: Vector2, r: float) -> void:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var host := ctx.player.get_parent()
	if s.clamp_ratio > 0.0:
		TickDelay.after(host, s.delay + s.curl_secs * 0.5, func() -> void: _clamp(s, ctx, center, r))
	else:
		TickDelay.after(host, s.delay + s.curl_secs, func() -> void: _unroll(s, ctx, center, minf(r, SEEK)))


## 풀리는 먹의 앞 (끝의 몫, 0~1). 처음에 확 나가 끝에서 눌러앉는다. 그림과 피해가 같이 쓴다.
static func front(k: float) -> float:
	var u := 1.0 - clampf(k, 0.0, 1.0)
	return 1.0 - u * u


static func _unroll(s: CanvasSkill, ctx: SkillContext, center: Vector2, reach: float) -> void:
	if not is_instance_valid(ctx.player):
		return
	SaCanvasFormFx.unroll(ctx, center, reach)
	var dmg := maxi(roundi(s.damage * s.damage_mult * s.unroll_ratio), 1)
	var done := {}
	for i in range(1, WAVES + 1):
		var k := float(i) / WAVES
		TickDelay.after(ctx.player.get_parent(), SPREAD * k, func() -> void: _wash(ctx, center, reach * front(k), dmg, done))


## 먹의 앞 안쪽의 적 가운데 아직 안 맞은 적. 반환: 맞힌 수 (시험).
static func _wash(ctx: SkillContext, center: Vector2, at: float, dmg: int, done: Dictionary) -> int:
	if not is_instance_valid(ctx.player):
		return 0
	var n := 0
	for en in ctx.enemies_in_radius(center, at):
		if done.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		done[en.get_instance_id()] = true
		n += 1
		var big := StrongestFoe.rank(en) >= 2
		ctx.tick_hit(en, maxi(roundi(dmg * TO_BOSS), 1) if big else dmg)
		if is_instance_valid(en) and en.health.is_alive() and CanvasSwirl.draggable(en):
			ComboSteps.push_out(en, center, PUSH, 0.0)
	return n


static func _clamp(s: CanvasSkill, ctx: SkillContext, center: Vector2, r: float) -> void:
	if not is_instance_valid(ctx.player):
		return
	var home := ctx.player.global_position
	var near: Array[Enemy] = []
	for e in ctx.enemies_in_radius(center, r):
		if e.global_position.distance_to(home) <= SEEK:
			near.append(e)
	var foe := StrongestFoe.of(near)
	if foe == null:
		return
	var half := foe.body_radius * foe.size_mult + 24.0
	var fx := SaCanvasFormFx.clamp_on(ctx, foe, half, home, center, r)
	var dmg := s.damage * s.damage_mult * s.clamp_ratio
	var spot := [foe.global_position]
	var ref: WeakRef = weakref(foe)
	var host := ctx.player.get_parent()
	for i in BEATS.size():
		TickDelay.after(host, BEATS[i] - LOCK, func() -> void:
			var f := ref.get_ref() as Enemy
			if f:
				spot[0] = InkForms.leash(home, f.global_position))
		var last := i == BEATS.size() - 1
		var part := maxi(roundi(dmg * SHARE[i]), 1)
		TickDelay.after(host, BEATS[i], func() -> void: _snap(ctx, ref, spot[0], half, part, last))
	if fx:
		fx.spot = spot


## 한 번 조임: 못박은 자리에 아직 있는 적만 맞는다. 반환: 맞힌 수 (시험).
static func _snap(ctx: SkillContext, ref: WeakRef, at: Vector2, half: float, dmg: int, last: bool) -> int:
	if not is_instance_valid(ctx.player):
		return 0
	var f := ref.get_ref() as Enemy
	var n := 0
	for en in ctx.enemies_in_radius(at, half):
		if not en.health.is_alive():
			continue
		n += 1
		if en == f:
			ctx.hit(en, dmg, last)
		else:
			ctx.tick_hit(en, maxi(roundi(dmg * BESIDE), 1))
	if last and n > 0:
		ctx.shake(0.25)
	return n
