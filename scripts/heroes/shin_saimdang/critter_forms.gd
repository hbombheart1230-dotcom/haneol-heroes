class_name CritterForms
extends RefCounted
## 풀벌레 변형 (32): 완성의 갈라지는 나비 대신
## 번지는 나비 (flutter_ratio): 한 번 부를 때 한 번, 처음 두 입 문 적(대장급은 첫 입)에게서 큰 나비 셋이 옆 적에서 적으로 건너가며 물고, 지나간 자리의 먹 줄에 떼가 꿰인다 (SaThreadFx).
## 한 놈 물기 (prey_ratio): 작은 나비들이 한 물결로 가장 센 적 하나에게 쏟아져 문다. 큰 벌레도 그 적만 문다 (one_target).
## 대장·중장에게 (메인 12-26, 풀벌레 너프 역사): 한 입마다 boss_bite_scale을 받고, 털기와 지우기에 끊겨 흩어진다 (BossShake·CritterSwat과 같은 때).
## 대신 물결이 닿을 때마다 한 번, 정해진 힘이 큰 나비 몫으로 남아 매화를 낼 때 돌려받는다 (prey_hold, CritterPile.keep, 체력 12% 상한 그대로).
## 입마다 남기던 것은 한 물결로 문턱을 넘겨 매화마다 큰 나비가 터졌다 (45초에 두 번 → 다섯 번, 대장에게 완성의 두 배, 12-28).
## 피해는 물리 틱(TickDelay)으로, 때는 그림(SaFlutterFx)과 같은 셈. 그림이 없는 시뮬에서도 같다.

const THREADS := 3       ## 번지는 나비의 수와, 하나가 꿰는 적의 수
const LINKS := 5
const REACH := 340.0     ## 영웅에게서, 그리고 떠난 적에게서 이 안의 적만. 고를 때는 화면 안의 적만 (StrongestFoe.fair), 문 뒤에는 화면 밖이라도 (within)
const SHAKE := 0.25      ## 대장급은 물결이 닿고 이 초 뒤 떨쳐 낸다 (BossBreakData.shake_delay)
const TO_ELITE := 0.5    ## 정예에게는 이 몫만
const SIZE := 150.0
const PREY_AT := 0.13    ## 부른 뒤 물결이 떠나는 때
const PREY := 8          ## 물결의 나비 수, 저마다 PREY_BITES번 문다 (SaFlutterFx.BITE초마다)
const PREY_BITES := 2
const PREY_SIZE := 62.0
const BESIDE := 300.0
const TO_TROOP := 0.95    ## 가장 센 적이 졸병뿐일 때 (물결이 하나에만 쏟아져, 떼에서 완성의 0.7~0.85배가 되게)


static func on(s: CritterSkill) -> bool:
	return s.flutter_ratio > 0.0 or s.prey_ratio > 0.0


## 벌레를 부를 때. 반환: 큰 벌레가 두 입 물면 부를 것 (없으면 빈 Callable).
static func start(s: CritterSkill, ctx: SkillContext) -> Callable:
	if s.prey_ratio > 0.0:
		_prey(s, ctx)
	elif s.flutter_ratio > 0.0:
		var used := [false]
		return func(from: Enemy) -> bool:  # false = 못 번졌으니 그 벌레의 다음 입에 다시 (CritterBite.bite)
			if used[0]:
				return true
			var root := _root(ctx, from)
			if root == null:
				return false
			used[0] = true
			spread(s, ctx, root)
			return true
	return Callable()


## 번지기 시작할 적: 물린 적이 범위 안이면 그 적, 벌레가 멀리 가서 물었으면 거기서 가장 가까운 범위 안의 적 (없으면 다음 입을 기다린다).
static func _root(ctx: SkillContext, from: Enemy) -> Enemy:
	if _host(ctx) == null or not is_instance_valid(from):
		return null
	var home := ctx.player.global_position
	if _fair(from, home):
		return from
	var best: Enemy = null
	for e in StrongestFoe.fair(ctx.enemies_in_radius(home, REACH), home):
		if open(e) and (best == null or e.global_position.distance_squared_to(from.global_position) < best.global_position.distance_squared_to(from.global_position)):
			best = e
	return best


## 물린 적에게서 번진다: 큰 나비 셋이 저마다 옆 적 네다섯을 차례로 물며 꿰어 간다 (적마다 한 입, 대장·중장은 건너뛴다). 반환: 문 적의 수 (시험).
static func spread(s: CritterSkill, ctx: SkillContext, from: Enemy) -> int:
	var host := _host(ctx)
	if host == null or not is_instance_valid(from):
		return 0
	var at := from.global_position
	var home := ctx.player.global_position
	var foes := StrongestFoe.fair(ctx.enemies_in_radius(home, REACH), home).filter(func(e: Enemy) -> bool:
		return e != from and open(e) and not CritterSwat.is_boss_tier(e) and e.global_position.distance_to(at) <= REACH)
	_store(s, ctx, from)
	var stops: Array[PackedVector2Array] = []
	var prey: Array[Array] = []  # stops와 나란히: 그 자리에서 물 적
	var bitten := 0
	if foes.is_empty():
		if CritterSwat.is_boss_tier(from):
			return 0
		for i in THREADS:  # 홀로 선 적: 셋이 한 바퀴씩 돌아와 문다
			stops.append(PackedVector2Array([at, at + Vector2.from_angle(TAU * i / THREADS + 0.5) * 110.0, at]))
			prey.append([null, null, from])
			TickDelay.after(host, SaThreadFx.LEG * 2.0, _bite.bind(ctx, weakref(from), _thread_dmg(s, from), home))
			bitten += 1
	for chain: Array in chains_of(at, foes):
		var way := PackedVector2Array([at])
		for e: Enemy in chain:
			way.append(e.global_position)
			TickDelay.after(host, SaThreadFx.LEG * (way.size() - 1), _bite.bind(ctx, weakref(e), _thread_dmg(s, e), home))
			bitten += 1
		stops.append(way)
		prey.append([null] + chain)
	SaThreadFx.cast(ctx, at, stops, SIZE, prey)
	return bitten


## 번지는 나비는 대장급을 물지 않는 대신, 한 부름에 한 번 그 대장에게 모인 힘 (flutter_hold)을 남긴다: 매화를 내면 큰 나비로 돌아온다 (CritterPile.keep, 12% 상한 그대로).
## 꿸 적이 없는 대장 혼자인 판에서도 (거기서 패가 헛것이 되지 않게).
static func _store(s: CritterSkill, ctx: SkillContext, from: Enemy) -> void:
	var to: Enemy = null
	for e: Enemy in [from] + ctx.enemies_in_radius(ctx.player.global_position, REACH):
		if not open(e) or not _fair(e, ctx.player.global_position) or not CritterSwat.is_boss_tier(e) or not e.health.damageable:
			continue
		if to == null or CritterPile.rank(e) > CritterPile.rank(to) or (CritterPile.rank(e) == CritterPile.rank(to) and CritterPile.held(ctx.player, e) > CritterPile.held(ctx.player, to)):  # 계급이 같으면 모으던 쪽에 이어서
			to = e
	if to:
		CritterPile.keep(ctx.player, to, s.flutter_hold)


static func _thread_dmg(s: CritterSkill, e: Enemy) -> int:
	return _dmg(s, s.flutter_ratio * (TO_ELITE if StrongestFoe.rank(e) > 0 else 1.0))


## 나비 셋의 차례: 가까운 적부터 THREADS × LINKS까지, 둘레의 방향으로 셋으로 나눠 (줄이 안 엉키게) 저마다 가까운 적에서 다음 적으로.
static func chains_of(at: Vector2, foes: Array) -> Array:
	var near := foes.duplicate()
	near.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(at) < y.global_position.distance_squared_to(at))
	near = near.slice(0, THREADS * LINKS)
	near.sort_custom(func(x: Node2D, y: Node2D) -> bool: return (x.global_position - at).angle() < (y.global_position - at).angle())
	var cut := 0  # 가장 빈 방향에서 끊는다
	var gap := -1.0
	for i in near.size():
		var g := fposmod((near[i].global_position - at).angle() - (near[i - 1].global_position - at).angle(), TAU)
		if g > gap:
			gap = g
			cut = i
	near = near.slice(cut) + near.slice(0, cut)
	var out: Array = []
	for i in THREADS:
		var left: Array = near.slice(near.size() * i / THREADS, near.size() * (i + 1) / THREADS)
		var chain: Array = []
		var here := at
		while not left.is_empty():
			var best: Node2D = left[0]
			for e: Node2D in left:
				if e.global_position.distance_squared_to(here) < best.global_position.distance_squared_to(here):
					best = e
			left.erase(best)
			chain.append(best)
			here = best.global_position
		if not chain.is_empty():
			out.append(chain)
	return out


static func _prey(s: CritterSkill, ctx: SkillContext) -> void:
	var host := _host(ctx)
	if host == null:
		return
	var home := ctx.player.global_position
	var foes := StrongestFoe.fair(ctx.enemies_in_radius(home, REACH), home)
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
	var hold := s.prey_hold_elite if not tier and CritterPile.rank(foe) > 0 else 0.0
	var ref: WeakRef = weakref(foe)
	var wave := {"off": false, "to": null, "fx": null, "from": EnemyAttack.now_sec(), "kept": not tier}
	for i in PREY:
		for k in PREY_BITES:
			TickDelay.after(host, PREY_AT + SaFlutterFx.STAGGER * i + SaFlutterFx.FLY_IN + SaFlutterFx.BITE * k, func() -> void:
				if tier and _shaken(ctx, ref, wave, home):
					if wave["to"]:  # 떨쳐진 나비는 곁의 다른 적으로 옮겨 앉아 마저 문다
						_bite(ctx, wave["to"], _dmg(s, s.prey_ratio * TO_TROOP), home)
					return
				var at := ref.get_ref() as Enemy
				if not _bite(ctx, ref, dmg, home) or not at.health.damageable:  # 맞지 않는 동안(뛰어오른 대장 따위)의 입은 안 쌓인다. 갑옷에 막혀 0이 된 입은 쌓인다
					return
				if hold > 0.0:
					CritterPile.keep(ctx.player, at, hold)
				elif not wave["kept"]:
					wave["kept"] = true
					CritterPile.keep(ctx.player, at, s.prey_hold))
	TickDelay.after(host, PREY_AT, func() -> void:
		wave["from"] = EnemyAttack.now_sec()
		var f := ref.get_ref() as Enemy
		if f and is_instance_valid(ctx.player):
			wave["fx"] = SaFlutterFx.prey(ctx, f, f.body_radius * f.size_mult + 26.0, PREY, PREY_SIZE))
	if tier:
		TickDelay.after(host, PREY_AT + SaFlutterFx.STAGGER * (PREY - 1) + SaFlutterFx.FLY_IN + SHAKE, func() -> void:
			var f := ref.get_ref() as Enemy
			if f and not BossBreak.broken(f):
				_scatter(ctx, f, wave, home))


## 대장급이 이 물결을 떨쳐 냈나: 물결이 떠난 뒤 털거나 한 방을 쳤으면 (CritterSwat.SHOOK) 그 자리에서 흩어진다.
static func _shaken(ctx: SkillContext, ref: WeakRef, wave: Dictionary, home: Vector2) -> bool:
	var f := ref.get_ref() as Enemy
	if f and not wave["off"] and float(f.get_meta(CritterSwat.SHOOK, -INF)) > float(wave["from"]):
		_scatter(ctx, f, wave, home)
	return wave["off"]


## 떨쳐진 물결: 곁(BESIDE)에 대장급 아닌 적이 있으면 그리로 옮겨 앉고, 없으면 흩어진다.
static func _scatter(ctx: SkillContext, f: Enemy, wave: Dictionary, home: Vector2) -> void:
	if wave["off"]:
		return
	wave["off"] = true
	var to: Enemy = null
	for e: Enemy in StrongestFoe.fair(ctx.enemies_in_radius(f.global_position, BESIDE), home):
		if e != f and open(e) and not CritterSwat.is_boss_tier(e) and (to == null or e.global_position.distance_squared_to(f.global_position) < to.global_position.distance_squared_to(f.global_position)):
			to = e
	if to:
		wave["to"] = weakref(to)
	if is_instance_valid(wave["fx"]):
		if to:
			(MetaRef.valid(wave["fx"]) as SaFlutterFx).move_to(to, to.body_radius * to.size_mult + 26.0)
		else:
			(MetaRef.valid(wave["fx"]) as SaFlutterFx).scatter()


static func _dmg(s: CritterSkill, ratio: float) -> int:
	return maxi(roundi(s.damage * s.bite_scale * ratio), 1)


## 나비 한 입: 졸병만 움찔 (중장병·정예 이상은 벌레의 사이 입처럼 피해만). 영웅이 쓰러지면 남은 입은 없다. home = 기술을 낸 자리: 그새 범위(REACH)를 벗어난 적은 안 문다. 화면 밖은 문다.
static func _bite(ctx: SkillContext, ref: WeakRef, dmg: int, home: Vector2) -> bool:
	var t := ref.get_ref() as Enemy
	if t == null or not is_instance_valid(ctx.player) or ctx.player.is_dead() or not t.health.is_alive() or t.global_position.distance_to(home) > REACH:
		return false
	t.soft_hit = CritterPile.rank(t) > 0
	var ok := ctx.tick_hit(t, dmg, false)
	t.soft_hit = false
	return ok


static func _alive(e: Enemy) -> bool:
	return e.health.is_alive()


## 나비가 갈 만한 적: 살아 있고, 숨지 않았고, 목책 같은 세움 것이 아니다 (StrongestFoe와 같게).
static func open(e: Enemy) -> bool:
	return _alive(e) and not EnemyLeap.is_hidden(e) and (e.data == null or e.data.auto_target)


static func _fair(e: Enemy, home: Vector2) -> bool:
	return not StrongestFoe.fair([e] as Array[Enemy], home).is_empty()


static func _host(ctx: SkillContext) -> Node:
	return ctx.player.get_parent() if ctx and is_instance_valid(ctx.player) and ctx.player.is_inside_tree() else null
