class_name CritterForms
extends RefCounted
## 풀벌레 변형 (32): 완성의 갈라지는 나비 대신
## 번지는 나비 (flutter_ratio): 한 번 부를 때 한 번, 처음 두 입 문 적(대장급은 첫 입)에게서 나비들이 옆 적으로 날아가 앉으며 물고, 거기서 다음 적으로 또 번진다.
## 한 놈 물기 (prey_ratio): 작은 나비들이 한 물결로 가장 센 적 하나에게 쏟아져 문다. 큰 벌레도 그 적만 문다 (one_target).
## 대장·중장에게 (메인 12-26, 풀벌레 너프 역사): 한 입마다 boss_bite_scale을 받고, 털기와 지우기에 끊겨 흩어진다 (BossShake·CritterSwat과 같은 때).
## 대신 문 입이 큰 나비의 모인 힘으로 쌓여 매화를 낼 때 돌려받는다 (CritterPile.keep, 체력 12% 상한 그대로).
## 피해는 물리 틱(TickDelay)으로, 때는 그림(SaFlutterFx)과 같은 셈. 그림이 없는 시뮬에서도 같다.

const FIRST := 4         ## 첫 나비 수 (앉은 뒤 저마다 하나씩 더)
const JUMP := 380.0
const BACK := 4          ## 옆 적이 이보다 적으면 모자란 만큼은 물린 적에게 되돌아와 문다 (대장 곁에 졸병 하나뿐이어도 헛되지 않게)
const ALONE := 1.3       ## 되돌아온 한 입의 몫 (졸병)
const SHAKE := 0.25      ## 대장급은 물결이 닿고 이 초 뒤 떨쳐 낸다 (BossBreakData.shake_delay)
const TO_ELITE := 0.3    ## 정예에게는 이 몫만
const SIZE := 112.0
const PREY_AT := 0.13    ## 부른 뒤 물결이 떠나는 때
const PREY := 8          ## 물결의 나비 수, 저마다 PREY_BITES번 문다 (SaFlutterFx.BITE초마다)
const PREY_BITES := 2
const PREY_SIZE := 62.0
const TO_TROOP := 1.6    ## 가장 센 적이 졸병뿐일 때 (물결이 하나에만 쏟아져, 떼에서 완성의 0.7~0.85배가 되게)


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
		var k := s.flutter_to_boss * s.boss_bite_scale if CritterSwat.is_boss_tier(h[3]) else TO_ELITE if StrongestFoe.rank(h[3]) > 0 else ALONE if h[3] == from else 1.0  # 혼자 남은 대장도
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
		if foe and e.health.is_alive() and not EnemyLeap.is_hidden(e) and CritterPile.rank(e) > CritterPile.rank(foe):
			foe = e
	if foe == null:
		return
	ctx.player.set_meta(CritterPile.ONE, foe)  # 큰 벌레도 이 적부터
	var dmg := _dmg(s, s.prey_ratio * (1.0 if CritterPile.rank(foe) > 0 else TO_TROOP))
	var tier := CritterSwat.is_boss_tier(foe)
	if tier:
		dmg = _dmg(s, s.prey_ratio * s.boss_bite_scale * s.prey_to_boss)
	var ref: WeakRef = weakref(foe)
	var wave := {"off": false, "fx": null, "from": EnemyAttack.now_sec()}
	for i in PREY:
		for k in PREY_BITES:
			TickDelay.after(host, PREY_AT + 0.045 * i + SaFlutterFx.FLY_IN + SaFlutterFx.BITE * k, func() -> void:
				if tier and _shaken(ref, wave):
					return
				var at := ref.get_ref() as Enemy
				var hp := at.health.current if at else 0
				if _bite(ctx, ref, dmg) and tier and at.health.current < hp:  # 안 다친 입(뛰어오른 대장 따위)은 안 쌓인다
					CritterPile.keep(ctx.player, ref.get_ref(), s.prey_hold))
	TickDelay.after(host, PREY_AT, func() -> void:
		wave["from"] = EnemyAttack.now_sec()
		var f := ref.get_ref() as Enemy
		if f and is_instance_valid(ctx.player):
			wave["fx"] = SaFlutterFx.prey(ctx, f, f.body_radius * f.size_mult + 26.0, PREY, PREY_SIZE))
	if tier:
		TickDelay.after(host, PREY_AT + 0.045 * (PREY - 1) + SaFlutterFx.FLY_IN + SHAKE, func() -> void:
			var f := ref.get_ref() as Enemy
			if f and not BossBreak.broken(f):
				_scatter(wave))


## 대장급이 이 물결을 떨쳐 냈나: 물결이 떠난 뒤 털거나 한 방을 쳤으면 (CritterSwat.SHOOK) 그 자리에서 흩어진다.
static func _shaken(ref: WeakRef, wave: Dictionary) -> bool:
	var f := ref.get_ref() as Enemy
	if f and not wave["off"] and float(f.get_meta(CritterSwat.SHOOK, -INF)) > float(wave["from"]):
		_scatter(wave)
	return wave["off"]


static func _scatter(wave: Dictionary) -> void:
	wave["off"] = true
	if is_instance_valid(wave["fx"]):
		(wave["fx"] as SaFlutterFx).scatter()


static func _dmg(s: CritterSkill, ratio: float) -> int:
	return maxi(roundi(s.damage * s.bite_scale * ratio), 1)


## 나비 한 입: 졸병만 움찔 (정예 이상은 벌레의 사이 입처럼 피해만).
static func _bite(ctx: SkillContext, ref: WeakRef, dmg: int) -> bool:
	var t := ref.get_ref() as Enemy
	if t == null or not is_instance_valid(ctx.player) or not t.health.is_alive():
		return false
	t.soft_hit = StrongestFoe.rank(t) > 0
	var ok := ctx.tick_hit(t, dmg, false)
	t.soft_hit = false
	return ok


static func _alive(e: Enemy) -> bool:
	return e.health.is_alive()


static func _host(ctx: SkillContext) -> Node:
	return ctx.player.get_parent() if ctx and is_instance_valid(ctx.player) and ctx.player.is_inside_tree() else null
