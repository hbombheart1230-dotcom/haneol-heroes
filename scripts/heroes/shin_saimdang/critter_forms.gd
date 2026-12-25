class_name CritterForms
extends RefCounted
## 풀벌레 변형 (32): 완성의 갈라지는 나비 대신
## 번지는 나비 (flutter_ratio): 한 번 부를 때 한 번, 처음 두 입 문 적(대장급은 첫 입)에게서 나비들이 옆 적으로 날아가 앉으며 물고, 거기서 다음 적으로 또 번진다.
## 한 놈 물기 (prey_ratio): 작은 나비들이 한 물결로 가장 센 적 하나에게 쏟아져 문다. 큰 벌레도 그 적만 문다 (one_target).
## 피해는 물리 틱(TickDelay)으로, 때는 그림(SaFlutterFx)과 같은 셈. 그림이 없는 시뮬에서도 같다.

const FIRST := 4         ## 첫 나비 수 (앉은 뒤 저마다 하나씩 더)
const JUMP := 380.0
const BACK := 4          ## 옆 적이 이보다 적으면 모자란 만큼은 물린 적에게 되돌아와 문다 (대장 곁에 졸병 하나뿐이어도 헛되지 않게)
const ALONE := 1.3       ## 되돌아온 한 입의 몫
const TO_BOSS := 0.45    ## 대장급에게는 이 몫만 (쓸어버리기의 자리는 떼)
const SIZE := 112.0
const PREY_AT := 0.13    ## 부른 뒤 물결이 떠나는 때
const PREY := 8          ## 물결의 나비 수, 저마다 PREY_BITES번 문다 (SaFlutterFx.BITE초마다)
const PREY_BITES := 2
const PREY_SIZE := 62.0
const TO_TROOP := 0.33   ## 가장 센 적이 졸병뿐이면 이 몫만 (몰아치기의 자리는 센 적)


static func on(s: CritterSkill) -> bool:
	return s.flutter_ratio > 0.0 or s.prey_ratio > 0.0


## 벌레를 부를 때. 반환: 큰 벌레가 두 입 물면 부를 것 (없으면 빈 Callable).
static func start(s: CritterSkill, ctx: SkillContext) -> Callable:
	if s.prey_ratio > 0.0:
		_prey(s, ctx)
	elif s.flutter_ratio > 0.0:
		var used := [false]
		return func(from: Enemy) -> void:
			if not used[0]:
				used[0] = true
				spread(s, ctx, from)
	return Callable()


## 물린 적에게서 번진다. 반환: 날아간 나비 수 (시험).
static func spread(s: CritterSkill, ctx: SkillContext, from: Enemy) -> int:
	var host := _host(ctx)
	if host == null or not is_instance_valid(from):
		return 0
	var hops := SaFlutterFx.hops_of(from, ctx.enemies_in_radius(from.global_position, JUMP * 2.0).filter(_alive), FIRST, JUMP)
	for i in range(hops.size(), BACK):
		hops.append([from.global_position + Vector2.from_angle(TAU * i / BACK + 0.5) * 120.0, from.global_position, 0.06 * i, from])
	for h: Array in hops:
		var k := ALONE if h[3] == from else TO_BOSS if StrongestFoe.rank(h[3]) >= 2 else 1.0
		TickDelay.after(host, float(h[2]) + SaFlutterFx.FLY, _bite.bind(ctx, weakref(h[3]), _dmg(s, s.flutter_ratio * k)))
	SaFlutterFx.spread(ctx, from.global_position, hops, SIZE)
	return hops.size()


static func _prey(s: CritterSkill, ctx: SkillContext) -> void:
	var host := _host(ctx)
	if host == null:
		return
	var foes := ctx.enemies_in_radius(ctx.player.global_position, 520.0)
	var foe := StrongestFoe.of(foes)
	for e in foes:  # 큰 벌레가 고르는 차례와 같게 (CritterPile.one_target: 중장병이 정예보다 앞선다)
		if foe and e.health.is_alive() and CritterPile.rank(e) > CritterPile.rank(foe):
			foe = e
	if foe == null:
		return
	ctx.player.set_meta(CritterPile.ONE, foe)  # 큰 벌레도 이 적부터
	var dmg := _dmg(s, s.prey_ratio * (1.0 if CritterPile.rank(foe) > 0 else TO_TROOP))
	var ref: WeakRef = weakref(foe)
	for i in PREY:
		for k in PREY_BITES:
			TickDelay.after(host, PREY_AT + 0.045 * i + SaFlutterFx.FLY_IN + SaFlutterFx.BITE * k, _bite.bind(ctx, ref, dmg))
	TickDelay.after(host, PREY_AT, func() -> void:
		var f := ref.get_ref() as Enemy
		if f and is_instance_valid(ctx.player):
			SaFlutterFx.prey(ctx, f, f.body_radius * f.size_mult + 26.0, PREY, PREY_SIZE))


static func _dmg(s: CritterSkill, ratio: float) -> int:
	return maxi(roundi(s.damage * s.bite_scale * ratio), 1)


## 나비 한 입: 졸병만 움찔 (정예 이상은 벌레의 사이 입처럼 피해만).
static func _bite(ctx: SkillContext, ref: WeakRef, dmg: int) -> void:
	var t := ref.get_ref() as Enemy
	if t == null or not is_instance_valid(ctx.player) or not t.health.is_alive():
		return
	t.soft_hit = StrongestFoe.rank(t) > 0
	ctx.tick_hit(t, dmg, false)
	t.soft_hit = false


static func _alive(e: Enemy) -> bool:
	return e.health.is_alive()


static func _host(ctx: SkillContext) -> Node:
	return ctx.player.get_parent() if ctx and is_instance_valid(ctx.player) and ctx.player.is_inside_tree() else null
