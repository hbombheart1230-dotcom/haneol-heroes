class_name CritterBite
extends RefCounted
## 풀벌레의 한 입 (SummonCritter의 규칙을 나눈 것): 멈칫, 피해 배율, 둘레 물기, 마지막에 터지기, 지나간 자리 느림.


## 닿은 적 t를 한 번 문다.
static func bite(c: SummonCritter, t: Enemy) -> void:
	var free := c._hopping and CritterPile.rank(t) == 0  # 옮겨 앉아 무는 한 입: 졸병만
	c._side = c.side_k if c.side_k > 1.0 and c.roam and not c.scattered and heavy_near(c) else 1.0
	t.soft_hit = soft(c, t)
	var bit := c.ctx.tick_hit(t, damage(c, t), c.is_last_bite())
	t.soft_hit = false
	if bit:  # 사라지기 전 마지막 물기는 크게
		c.hits += 0 if free else 1
		if c.on_second.is_valid() and (c.hits >= 2 or CritterSwat.is_boss_tier(t)):  # 대장급은 둘째 입 전에 털어 낸다 (BossShake 0.25초): 첫 입에
			var went: Variant = c.on_second.call(t)
			if not (went is bool and not went):  # false = 번질 적이 아직 범위에 없다: 다음 입에 다시
				c.on_second = Callable()
		CritterBossRules.slow_on_bite(c, t)
		area(c, t)
		if c.pop_dmg > 0 and c.bites > 0 and c.hits >= c.bites:
			pop(c, t)
		CritterBiteFx.play(c, t)
	c._hopped = c._hopped + 1 if free else 0
	c._hopping = bit and c._hopped < c.hops and (c.bites <= 0 or c.hits < c.bites) and CritterAim.hop_on(c, t)
	c._cd = 0.0 if c._hopping else c.bite_gap(t)


## 큰 벌레들이 묶일 중장병 (대장급 아닌 갑옷 졸병)이 둘레에 있나.
static func heavy_near(c: SummonCritter) -> bool:
	return c.ctx.enemies_in_radius(c.global_position, c.seek_radius).any(func(e: Enemy) -> bool:
		return e.health.is_alive() and CritterPile.rank(e) == 2 and not CritterSwat.is_boss_tier(e))


## 이번 물기가 피해만 주는지 (적이 멈칫하지 않음, flinch).
static func soft(c: SummonCritter, t: Enemy) -> bool:
	if c.boss_soft and CritterSwat.is_boss_tier(t):
		return true
	if c.one and CritterPile.rank(t) == 2:  # 한 놈 물기: 한 적에게 붙어 되풀이되니 중장·중장병은 마지막 입에도 움찔하지 않는다
		return true
	if c.flinch == 0 or c.is_last_bite():
		return false
	if c.flinch == 1:
		return c.hits > 0
	return t.reaction != null and t.reaction.tier != HitReaction.Tier.TRASH


## 이 적을 물 때 피해: 우두머리(is_boss)나 중간 우두머리(boss_feel이 있는 정예 — 스포너가 박자·연출을 붙이는 쪽)면 boss_scale배
## (남은 소수는 다음 물기로 넘겨 평균이 정확히 배율, 최소 1). 물결 안 정예(boss_feel 없음)·잡몹은 그대로 (사용자 2026-12-01).
## 모든 적에게 bite_scale배를 먼저 곱한다 (사용자 2026-12-02 시험판 11 "풀벌레 딜 확 내려" → ×0.5).
static func damage(c: SummonCritter, t: Enemy) -> int:
	var boss := t != null and t.data != null and (t.data.is_boss or t.data.boss_feel != null)
	var scale := c.bite_scale * (c.boss_scale if boss and c.boss_scale < 1.0 else 1.0) * (c.boss_k if boss else c.heavy_k if CritterPile.rank(t) == 2 else c.elite_k if CritterPile.rank(t) == 1 else maxf(c.troop_k, c._side))
	if is_equal_approx(scale, 1.0) or t == null or (c.spilled and not c.back and t.data != null and t.data.is_boss and not BossBreak.broken(t)):  # 줄이면 갑옷에 0이 된다
		return c.damage  # 갈라진 나비는 안 무너진 대장에게 반값을 안 거친다 (29·30부터: 갑옷 뒤 한 입 1)
	if boss:  # 우두머리급: 그 적에게 준 피해의 평균이 정확히 배율 (Codex 2026-12-01) — 다른 적이면 0부터
		var id := t.get_instance_id()
		if id != c._carry_id:
			c._carry_id = id
			c._scale_carry = 0.0
		c._scale_carry += c.damage * scale
		var nb := floori(c._scale_carry + 0.0001)
		c._scale_carry -= nb
		return maxi(1, nb)
	c._trash_carry += c.damage * scale  # 잡몹·물결 정예: 대상이 바뀌어도 이어 간다 (매번 바꿔 물면 내림만 되어 ×0.4가 되던 것, 독립 검토 8cd7cd3f)
	var nt := floori(c._trash_carry + 0.0001)
	c._trash_carry -= nt
	return maxi(1, nt)


## 마지막 한 입에 톡 터짐: 문 적 둘레 pop_radius 안 살아 있는 적 모두(대장 포함)에게 pop_dmg, 먹물 한 번 튐. 반환: 맞힌 수 (시험).
static func pop(c: SummonCritter, t: Enemy) -> int:
	var n := 0
	for en in c.ctx.enemies_in_radius(t.global_position, c.pop_radius):
		if en.health.is_alive() and c.ctx.hit(en, c.pop_dmg, false):
			n += 1
	if c.swat_vfx:
		Feedback.vfx_burst(c.swat_vfx, t.global_position, Vector2.ZERO, 0, c.pop_radius)
	return n


## 지나간 자리 느림: 이 자리 반경 안 살아 있는 적을 잠깐 느리게 (피해 없음). 반환: 느리게 한 수 (시험).
static func trail_slow_at(c: SummonCritter, at: Vector2) -> int:
	if c.trail_slow_radius <= 0.0 or c.trail_slow >= 1.0 or c.ctx == null:
		return 0
	var n := 0
	for en in c.ctx.enemies_in_radius(at, c.trail_slow_radius):
		if en.health.is_alive() and not CritterSwat.is_boss_tier(en):  # 우두머리급은 물 때 느림만 (꼬리로 늘 느려지지 않게)
			en.slow(c.trail_slow, c.trail_slow_time)
			n += 1
	return n


## 범위로 물기: 문 적 둘레 bite_radius 안 다른 살아 있는 적(우두머리급 빼고)에게 같은 한 입 (가벼운 물기, 마지막 크게는 문 적만). 반환: 더 문 수 (시험).
static func area(c: SummonCritter, t: Enemy) -> int:
	if c.bite_radius <= 0.0 or c.ctx == null or not is_instance_valid(t):
		return 0
	var n := 0
	for en in c.ctx.enemies_in_radius(t.global_position, c.bite_radius):
		if en == t or not en.health.is_alive() or CritterSwat.is_boss_tier(en) or (c.one and not StrongestFoe.seen(en)):
			continue  # 우두머리급은 범위 물기에서 뺀다: 옆 잡몹을 문 풀벌레가 털기를 피해 우두머리를 같이 물던 것 (검토, 사용자 '보스에 너무 강함')
		en.soft_hit = soft(c, en)
		if c.ctx.tick_hit(en, damage(c, en), false):
			n += 1
		en.soft_hit = false
	return n
