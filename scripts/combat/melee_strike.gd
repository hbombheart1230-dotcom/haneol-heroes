class_name MeleeStrike
extends RefCounted
## 칼이 닿는 순간 (AutoAttack에서 나눔, 파일 400줄 규칙 — build/plan/file_size_review.md P1): 그때 부채꼴 안의 적에게 피해·넉백,
## 칼이 박히는 멈춤, 대상 잡기. 상태(_swing_dir·_since_strike·chain_step…)와 melee_swung 신호는 AutoAttack에 그대로 (RangedShot과 같은 방식).


static func strike(a: AutoAttack, from: Vector2, enemy_list: Array) -> void:
	var d := a.stats()
	a._swing_time = 0.12
	var heavy := a.is_heavy()  # 연계 마지막: 피해·넉백 배율, 잡몹 넘어짐 (B4·B8)
	var dmg := roundi(d.melee_damage * (d.heavy_damage_mult if heavy else 1.0))
	var kb := d.melee_knockback * (d.heavy_knockback_mult if heavy else 1.0) * ComboSteps.at(d.step_knockback_mults, a.chain_step, 1.0)
	a._since_strike = 0.0
	var hits := Targeting.in_arc(enemy_list, from, a._swing_dir, d.melee_range * ComboSteps.at(d.step_range_mults, a.chain_step, 1.0),
		d.melee_arc_degrees * ComboSteps.at(d.step_arc_mults, a.chain_step, 1.0))  # 타별 모양 (3타 좁고 길게)
	add_close(a, d, from, enemy_list, hits)
	hits.assign(hits.filter(func(e: Node2D) -> bool: return not (e is Enemy and ShieldScreen.covers(e, from))))  # 방패 벽 뒤의 활병: 평타는 앞의 방패에 막힌다
	var bite_t := bite(a, hits)  # 휘두름 한 번에 멈춤 한 번 (피해·처치 멈춤보다 먼저 건다)
	for e in hits:
		var h := e.get_node_or_null("Health") as Health
		var en := e as Enemy
		if en:
			en.heavy_pending = heavy
			en.hit_power = HitReaction.Power.HEAVY if heavy else HitReaction.Power.LIGHT
			en.hit_crowd = hits.size()  # 여럿을 한 번에 베면 경직이 짧다
		HitBlow.set_side(HitBlow.of_step(d, a.chain_step), from, en)  # 이 타의 칼 쪽: 맞은 적장의 몸·쓰러진 잡몹 그림
		if h:
			var prev_from := HeroRally.from
			HeroRally.from = a.player  # 되찾기: 영웅이 준 피해만 센다 (안에서 다른 피해가 나도 앞 값으로 되돌림)
			var out := SynergyState.on_melee(a.player, en, dmg) if en else dmg  # 갈래 규칙 칼자국 (칼로 벤 수)
			var by_was := DealtBy.enter(a.player, DealtBy.BASIC)
			h.damage(out)
			DealtBy.leave(by_was)
			HeroRally.from = prev_from
		if en:
			en.heavy_pending = false
			en.hit_power = HitReaction.Power.LIGHT
			en.hit_crowd = 1
			ComboSteps.push(en, from, kb, heavy, d)  # 피격 반응: 툭 밀려남 (타별 배율), 3타 크게 날리기 (있으면)
			AirJuggle.on_melee(en, d, heavy)  # 띄워서 패기: 2타 다시 띄움·3타 내리꽂기 (평타 데이터에 있을 때만)
			HitImpact.on_enemy(en, from, a.chain_step, d.swing_color)  # 닿는 자리 섬광·튐 줄기 (한 타 충격)
			if heavy:
				HardHit.on_hit(a.player, en, from)  # 단단한 적에 3타: 묵직함 (영웅 데이터, 피해 그대로)
		HitBlow.clear()
	if not hits.is_empty():
		HitImpact.on_swing(a.chain_step)  # 퍽 소리 (타마다 음높이) + 짧은 진동
		ImpactFx.melee_hit(from + a._swing_dir * d.melee_range * 0.5, a._swing_dir, d, heavy)  # 무기 소리·강타 흔들림
		if d.melee_recoil > 0.0:  # 칼이 닿은 반동 (Hollow Knight식)
			a.player.apply_recoil(-a._swing_dir * d.melee_recoil)
	if bite_t > 0.0:
		for e in hits:  # 맞은 몹도 같은 길이로 멈추고 떨다가 풀릴 때 밀린다 (피해 멈춤을 덮어씀)
			if e is Enemy and is_instance_valid(e):
				(e as Enemy).bite(bite_t, a.player.hero.blade_bite.jitter_px)
	if heavy and not hits.is_empty():
		ink_pool(a, from, d)
	a.last_heavy = heavy
	if a.swing_manual and a.player.hero:
		a.lock.on_contact(a.player.hero.combo_lock, a.player, hits, a._swing_dir)  # 대상 잡기 · 살짝 끌려 붙기
	a.melee_swung.emit(a._swing_dir, hits.size())
	a.queue_redraw()


## 부채꼴이 놓친 붙은 적과 겨눈 적을 더한다 (BasicAttackData.close_gap·aimed_gap). 뒤쪽 적은 아니다.
static func add_close(a: AutoAttack, d: BasicAttackData, from: Vector2, enemy_list: Array, hits: Array[Node2D]) -> void:
	if a.player == null or (d.close_gap < 0.0 and d.aimed_gap < 0.0):
		return
	var reach := d.melee_range * ComboSteps.at(d.step_range_mults, a.chain_step, 1.0)
	for n in enemy_list:
		var e := (n if is_instance_valid(n) else null) as Enemy
		if e == null or hits.has(e) or EnemyLeap.is_hidden(e):
			continue
		var off := e.global_position - from
		var room := off.length() - e.body_radius * e.size_mult - a.player.body_radius
		if room > 0.0 and off.length() > reach:  # 몸이 큰 대장이라도 이 타의 사거리는 그대로
			continue
		var turn := rad_to_deg(absf(a._swing_dir.angle_to(off)))
		var close := room <= d.close_gap and turn <= d.close_arc * 0.5
		if not close and d.aimed_gap >= 0.0 and is_same(e, a.aimed):  # 칠 때 앞에 있던 적: 몸이 겹쳤으면 지나쳐도 맞는다
			close = room <= 0.0 or room <= d.aimed_gap and turn <= d.aimed_arc * 0.5
		if close:
			hits.append(e)


## 칼이 박히는 멈춤 (BladeBiteData, 영웅에 있을 때만): 맞은 게 있으면 이번 타 길이로 한 번. 반환: 멈춤(초), 없으면 0.
static func bite(a: AutoAttack, hits: Array) -> float:
	var b := a.player.hero.blade_bite if a.player and a.player.hero else null
	if b == null or not b.enabled or hits.is_empty():
		return 0.0
	var t := b.stop_for(a.chain_step)
	return t if a.player.bite.start(b, t) else 0.0


## 3타 먹 웅덩이 (BasicAttackData.heavy_pool_time > 0): 느려짐만, 피해 없음. 반환: 놓았는지 (시험).
static func ink_pool(a: AutoAttack, at: Vector2, d: BasicAttackData) -> bool:
	if d.heavy_pool_time <= 0.0 or a.player == null:
		return false
	var c := a.player.get_node_or_null("SkillCaster") as SkillCaster
	if c == null:
		return false
	var ctx := c.context()
	var z := DamageZone.new()
	z.ctx = ctx
	z.radius = d.heavy_pool_radius
	z.duration = d.heavy_pool_time
	z.interval = 0.2
	z.damage = 0
	z.slow_factor = d.heavy_pool_slow
	z.color = d.heavy_pool_color
	ctx.add_to_world(z, at)
	return true
