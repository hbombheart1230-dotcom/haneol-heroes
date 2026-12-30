class_name PlumForms
extends RefCounted
## 매화 변형 (32): 완성의 튀는 꽃잎(PetalHop) 대신, 매화가 다 닿은 뒤
## 튀는 꽃잎 (branch_ratio): 넓게의 가지 테에 핀 꽃에서 꽃잎이 떠나 적에서 적으로 튀며 치고, 끝에서 꽃 셋이 핀다. 적마다 한 번.
## 꽃비 (rain_ratio): 가장 센 적 머리 위로 꽃잎이 모여들어 한 덩이로 돌다가 기둥 하나로 쏟아져 크게 친다. 비킨 적은 안 맞는다.

const CHAINS := 5
const HOPS := 5
const HOP := 0.13          ## 한 번 건너는 초
const LEAP := 190.0        ## 한 번에 건너는 끝 px
const TO_BOSS := 0.08
const RAIN: Array[float] = [0.18, 0.35, 0.55]  ## 꽃비: 모이며 한 번, 쏟아지기 시작하며 한 번 스치고, 기둥이 닿아 크게 한 번 (모이기 시작하고부터)
const RAIN_SHARE: Array[float] = [0.15, 0.15, 0.7]
const POUR := 0.27         ## 먼저 모인 꽃잎부터 쏟아지기 시작하는 때 (그림만)
const ROOM := 40.0         ## 맞는 폭: 적 몸에서 이만큼 더
const BESIDE := 0.1


static func on(s: PlumBlossomSkill) -> bool:
	return s.branch_ratio > 0.0 or s.rain_ratio > 0.0


## 매화를 낸 순간 부른다 (wait = 꽃잎이 다 닿는 때). shown = 이번에 선 가지 테 [PlumTree] (부른 뒤에 채워진다).
static func after(s: PlumBlossomSkill, ctx: SkillContext, center: Vector2, wait: float, shown: Array = []) -> void:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	var home := ctx.player.global_position
	var gen := CastLife.zone_of(ctx)
	TickDelay.after(ctx.player.get_parent(), wait, func() -> void:
		if FoeSpot.over(ctx) or CastLife.zone_of(ctx) != gen:  # 쓰러지거나 구역을 넘기면 나오지도 치지도 않는다
			return
		if s.rain_ratio > 0.0:
			_rain(s, ctx, center, home)
		else:
			_leap(s, ctx, center, home, MetaRef.valid(shown[0]) as PlumTree if not shown.is_empty() else null))


static func _leap(s: PlumBlossomSkill, ctx: SkillContext, center: Vector2, home: Vector2, tree: PlumTree = null) -> void:
	var hops := plan(StrongestFoe.fair(ctx.enemies_in_radius(center, FoeSpot.SEEK), home), center)
	var fx := SaPlumFormFx.leap(ctx, center, hops, tree.blossoms() if tree else PackedVector2Array())
	if tree:
		tree.burst_in(maxf(fx.last_hit() - PlumTree.SWELL - PlumTree.HOLD, 0.0) if fx else 0.0)  # 마지막 타에 꽃이 흩어진다 (한두 번만 튀면 나무가 흔들린 뒤, 0.1~0.2초 늦게)
	var dmg := maxi(roundi(s.damage * s.branch_ratio), 1)
	var gen := CastLife.zone_of(ctx)
	for h: Array in hops:
		var ref: WeakRef = weakref(h[1])
		TickDelay.after(ctx.player.get_parent(), HOP * (float(h[2]) + 1.0), func() -> void:
			var en := ref.get_ref() as Enemy
			if en and en.health.is_alive() and not FoeSpot.over(ctx) and CastLife.zone_of(ctx) == gen and not StrongestFoe.within([en] as Array[Enemy], home).is_empty():
				ctx.tick_hit(en, maxi(roundi(dmg * TO_BOSS), 1) if StrongestFoe.rank(en) >= 2 else dmg))


## 건너뛰는 차례 [[어디서, 갈 적, 몇 번째, 앞 꽃의 번호], …]: 매화 가운데서 다섯 갈래로 떠나 가까운 적으로 이어 간다. 한 적은 한 번만. 순수 계산.
static func plan(foes: Array[Enemy], center: Vector2) -> Array:
	var left: Array[Enemy] = []
	for en in foes:
		if en.health.is_alive() and not EnemyLeap.is_hidden(en):
			left.append(en)
	var heads: Array[Vector2] = []
	var last := PackedInt32Array()
	for i in CHAINS:
		heads.append(center)
		last.append(-1)
	var out: Array = []
	for hop in HOPS:
		for i in CHAINS:
			var best: Enemy = null
			var near := INF
			for en in left:
				var d := en.global_position.distance_to(heads[i])
				if hop == 0:  # 첫걸음은 갈래마다 제 방향의 적
					d *= 1.0 + absf(angle_difference((en.global_position - center).angle(), TAU * i / CHAINS))
				if d < near and en.global_position.distance_to(heads[i]) <= (FoeSpot.SEEK if hop == 0 else LEAP):
					near = d
					best = en
			if best:
				out.append([heads[i], best, hop, last[i]])
				last[i] = out.size() - 1
				heads[i] = best.global_position
				left.erase(best)
	return out


static func _rain(s: PlumBlossomSkill, ctx: SkillContext, center: Vector2, home: Vector2) -> void:
	var spot := FoeSpot.pick(ctx, center, FoeSpot.SEEK, ROOM, home)
	if spot == null:
		return
	SaPlumFormFx.rain(ctx, spot, center)
	for i in RAIN.size():
		spot.strike(ctx, RAIN[i], maxi(roundi(s.damage * s.rain_ratio * RAIN_SHARE[i]), 1), BESIDE, i == RAIN.size() - 1)
	TickDelay.after(ctx.player.get_parent(), RAIN[-1], func() -> void:
		if not FoeSpot.over(ctx):
			ctx.shake(0.25))
