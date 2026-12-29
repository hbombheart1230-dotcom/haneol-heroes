class_name InkForms
extends RefCounted
## 발묵 변형 (32): 완성의 둘째 획 대신
## 흩뿌린 먹 (spatter_ratio): 길 끝에서 먹 획이 사방으로 고르게 뻗어 떨어진 자리에서 또 바깥으로 튄다. 획에 닿은 적이 물결마다 한 번 맞고 느려진다.
## 터지는 먹 (burst_ratio): 번진 먹이 가장 센 적의 발밑으로 모여 솟구친다. 바로 곁의 적과 졸병은 BESIDE 몫 (센 적을 노리는 변형이라 떼에서는 완성보다 약하다).
## 피해는 물리 틱(TickDelay)으로, 때는 그림(SaInkThrowFx)과 같은 셈.

const ARMS := 7
const NEAR := 180.0      ## 첫 방울이 떨어지는 거리
const FAR := 300.0       ## 또 튄 방울이 떨어지는 거리 (튀는 끝까지 화면 끝 340 안)
const FLAT := Vector2(1.0, 0.9)
const SPATTER_AT := 0.2
const WAVE := 0.42       ## 첫 물결과 둘째 물결 사이(초)
const HALF := 45.0       ## 획 옆으로 닿는 폭
const TO_BOSS := 0.05    ## 대장급에게는 이 몫만 (쓸어버리기의 자리는 떼)
const SLOW_TIME := 1.0
const BURST_AT := 0.17
const SEEK := 340.0
const TALL := 250.0
const BESIDE := 0.05


static func on(s: InkBleedSkill) -> bool:
	return s.spatter_ratio > 0.0 or s.burst_ratio > 0.0


static func cast(s: InkBleedSkill, ctx: SkillContext, a: Vector2, b: Vector2) -> void:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var host := ctx.player.get_parent()
	var gen := CastLife.zone_of(ctx)
	if s.burst_ratio > 0.0:
		TickDelay.after(host, BURST_AT, func() -> void: _gather(s, ctx, a, b, gen))
		return
	var home := ctx.player.global_position  # 늘 영웅 둘레 (겨눈 내닫기의 길 끝은 영웅에서 멀 수 있다): 그림도 맞는 자리도 340 안
	var drops := drops_of(home, (b - a).angle())
	var dmg := maxi(roundi(s.damage * s.spatter_ratio), 1)
	TickDelay.after(host, SPATTER_AT, func() -> void:
		if not CastLife.over(ctx, gen):
			SaInkThrowFx.spatter(ctx, home, drops))
	for wave in 2:
		var mine := drops.filter(func(d: Array) -> bool: return (float(d[2]) >= WAVE) == (wave == 1))
		TickDelay.after(host, SPATTER_AT + WAVE * wave + SaInkThrowFx.FLY, _splash.bind(s, ctx, mine, dmg, home, gen))


## 획들 [[떠나는 자리, 떨어지는 자리, 떠나는 때, 그림 굵기 (닿는 폭은 HALF)], …]: 팔 ARMS개가 고르게, 저마다 떨어진 자리에서 바깥으로 또 하나.
static func drops_of(at: Vector2, face: float) -> Array:
	var out: Array = []
	for wave in 2:
		for i in ARMS:
			var way := face + TAU * i / ARMS
			var near := NEAR + 25.0 * (i % 2)
			if wave == 0:
				out.append([at + Vector2.from_angle(way) * FLAT * 20.0, at + Vector2.from_angle(way) * FLAT * near, 0.0, 60.0])
			else:
				out.append([at + Vector2.from_angle(way) * FLAT * (near - 45.0), at + Vector2.from_angle(way + (0.1 if i % 2 == 0 else -0.1)) * FLAT * FAR, WAVE, 52.0])
	return out


## 물결 하나: 획에 닿은 적마다 한 번 (home = 기술을 낸 영웅 자리에서 340 안). 반환: 맞힌 수 (시험).
static func _splash(s: InkBleedSkill, ctx: SkillContext, drops: Array, dmg: int, home: Vector2, gen: int) -> int:
	if CastLife.over(ctx, gen):
		return 0
	var done := {}
	for d: Array in drops:
		for en in StrongestFoe.within(ctx.enemies_near_segment(d[0], d[1], HALF), home):
			if not done.has(en) and en.health.is_alive():
				done[en] = true
				en.slow(s.slow_factor, SLOW_TIME)
				ctx.tick_hit(en, maxi(roundi(dmg * TO_BOSS), 1) if StrongestFoe.rank(en) >= 2 else dmg, false)
	return done.size()


static func _gather(s: InkBleedSkill, ctx: SkillContext, a: Vector2, b: Vector2, gen: int) -> void:
	if CastLife.over(ctx, gen):
		return
	var home := ctx.player.global_position
	var foe := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_near_segment(a, b, SEEK * 0.6), home))  # 터지는 자리가 닿고 보이는 적만 (긴 내닫기 뒤쪽의 적은 안 고른다)
	if foe == null:  # 모일 적이 없으면 길의 먹만 남는다
		return
	var body := foe.body_radius * foe.size_mult + 20.0
	SaInkThrowFx.burst(ctx, foe, body, TALL, home)
	var spot := [foe.global_position]
	var dmg := maxi(roundi(s.damage * s.burst_ratio), 1)
	var ref: WeakRef = weakref(foe)
	TickDelay.after(ctx.player.get_parent(), SaInkThrowFx.LOCK, func() -> void:  # 터질 자리는 여기서 정해진다 (그 뒤로 떠나면 안 맞는다)
		var f := ref.get_ref() as Enemy
		if f:
			spot[0] = leash(home, f.global_position))
	TickDelay.after(ctx.player.get_parent(), SaInkThrowFx.BOOM, func() -> void:
		if CastLife.over(ctx, gen):
			return
		var f := ref.get_ref() as Enemy
		for en in StrongestFoe.within(ctx.enemies_in_radius(spot[0], body + 30.0), home):
			if not en.health.is_alive():
				continue
			if en == f and StrongestFoe.might(en) > 0:
				ctx.unfilled().hit(en, dmg)  # 졸병 채움은 떼의 몫: 중장병에게 가는 큰 한 방에는 안 붙는다
			else:
				ctx.hit(en, maxi(roundi(dmg * BESIDE), 1), en == f))


## 먹이 따라가는 끝: 기술을 낸 자리에서 SEEK 안.
static func leash(home: Vector2, at: Vector2) -> Vector2:
	return home + (at - home).limit_length(SEEK)
