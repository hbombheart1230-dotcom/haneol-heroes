extends FormGroundRig
## 사임당 짝패 '먹에서 난 나비' (32): 발묵의 먹이 걷힐 때 큰 나비 한 마리가 떼 위를 한 번 쓴다. 적마다 한 번, 벌레가 아니다, 3초에 한 번.

const PAIR := &"pair_ink"
const LINE: Array[Vector2] = [Vector2(-100, 0), Vector2(100, 0)]

var _clock := 0.0


func before_test() -> void:
	super()
	_clock = 100.0
	EnemyAttack.clock = func() -> float: return _clock


func after_test() -> void:
	EnemyAttack.clock = Callable()
	super()


func _eff() -> SynergyInkButterfly:
	return player.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"sa_pair_ink")[0].effect


## 먹 없이 나비만 낸다.
func _rise(foes: Array) -> bool:
	var rb := _build(SA, {})
	enemies.clear()
	for f: Array in foes:
		_foe(f[0], f[1])
	ctx.skill = rb.hero.kit.dash
	return _eff().rise(ctx, PackedVector2Array(LINE), player.global_position)


func _wait(secs: float) -> void:
	for i in ceili(secs * 60.0):
		await get_tree().physics_frame


func _n(i: int) -> int:
	return int(enemies[i].get_meta(&"n"))


func test_the_pair_needs_a_finished_ink_and_a_critter_card() -> void:
	var rb := _full(&"dash", &"")
	assert_int(PairCards.ready(rb, {}).size()).is_equal(0)
	rb.apply(_card(rb.hero, &"critter_more"))
	assert_array(PairCards.ready(rb, {}).map(func(u: UpgradeDef) -> String: return String(u.id))).is_equal(["pair_ink"])
	rb.apply(_card(rb.hero, PAIR))
	assert_bool(SynergyState.is_active(&"sa_pair_ink")).is_true()


func test_it_sweeps_the_crowd_once_each() -> void:
	assert_bool(_rise([[Vector2(90, 30), SOLDIER], [Vector2(190, -40), SOLDIER], [Vector2(230, 20), UnframedBoss.of(BOSS)], [Vector2(-230, 0), SOLDIER], [Vector2(0, 600), SOLDIER]])).is_true()
	await _wait(0.1)
	assert_int(_n(0) + _n(1) + _n(2)).is_equal(0)  # 접히는 동안은 안 친다
	await _wait(1.0)
	assert_array([_n(0), _n(1), _n(2), _n(3), _n(4)]).is_equal([1, 1, 1, 0, 0])
	var ink := ctx.skill as InkBleedSkill
	assert_int(int(enemies[0].get_meta(&"raw"))).is_equal(_eff().damage_to(ink, enemies[0]))
	assert_int(int(enemies[2].get_meta(&"raw"))).is_equal(_eff().damage_to(ink, enemies[2]))
	assert_int(get_children().filter(func(c: Node) -> bool: return c is SummonCritter).size()).is_equal(0)  # 붙는 벌레가 아니다


func test_its_strike_puts_no_mark_of_its_own_on_every_foe() -> void:
	var ink := _build(SA, {}).hero.kit.dash as InkBleedSkill
	assert_object(ink.vfx_hit).is_not_null()
	assert_object(SynergyInkButterfly.bare(ink).vfx_hit).is_null()
	assert_int(SynergyInkButterfly.bare(ink).soldier_fill.size()).is_equal(0)  # 좁아진 먹길의 졸병 채움은 나비에게 안 간다
	assert_object(ink.vfx_hit).is_not_null()  # 발묵 자신은 그대로


func test_a_lone_far_foe_is_not_missed() -> void:
	assert_bool(_rise([[Vector2.from_angle(TAU / 32.0) * 335.0, SOLDIER]])).is_true()
	await _wait(1.1)
	assert_int(_n(0)).is_equal(1)


## 내달리고 멈춘 자리에서 340 안만: 먹 길 가운데에서 재면 뒤쪽 450까지 맞았다 (통합 검토 12-26).
func test_only_foes_within_340_of_where_the_dash_stopped() -> void:
	var rb := _build(SA, {})
	enemies.clear()
	_foe(Vector2(-400, 0), SOLDIER)
	ctx.skill = rb.hero.kit.dash
	player.set("_dash_start_pos", Vector2(-240, 0))
	_eff().on_cast(ctx, 0.0)
	await _wait((ctx.skill as InkBleedSkill).duration + 1.4)
	assert_int(_n(0)).is_equal(0)
	for i in 16:  # 나비 그림도 거기서 끝난다
		var dir := Vector2.from_angle(TAU * i / 16.0)
		assert_float((Vector2(-120, 0) + dir * _eff().room(Vector2(-120, 0), Vector2.ZERO, dir)).length()).is_less(StrongestFoe.PICK + 0.5)


func test_a_fallen_hero_ends_the_flight() -> void:
	assert_bool(_rise([[Vector2(200, 0), SOLDIER]])).is_true()
	await _wait(0.2)
	player.health.current = 0
	await _wait(0.9)
	assert_int(_n(0)).is_equal(0)


func test_nobody_near_or_only_hidden_foes_means_no_butterfly() -> void:
	assert_bool(_rise([[Vector2(0, 600), SOLDIER]])).is_false()
	var e := _foe(Vector2(90, 0), SOLDIER)
	e.health.damageable = false
	assert_bool(_eff().rise(ctx, PackedVector2Array(LINE), player.global_position)).is_false()


func test_it_waits_for_the_ink_and_rests_three_seconds() -> void:
	var rb := _build(SA, {})
	enemies.clear()
	_foe(Vector2(60, 0), SOLDIER)
	ctx.skill = rb.hero.kit.dash
	var ink := ctx.skill as InkBleedSkill
	_eff().on_cast(ctx, 1.0)
	_eff().on_cast(ctx, 1.0)  # 쉬는 동안은 또 안 부른다
	await _wait(ink.duration - 0.2)
	assert_int(_n(0)).is_equal(0)
	await _wait(1.4)
	assert_int(_n(0)).is_equal(1)
	_clock += _eff().lock + 0.05
	_eff().on_cast(ctx, 1.0)
	await _wait(ink.duration + 1.2)
	assert_int(_n(0)).is_equal(2)


func test_the_ink_lands_where_the_skill_lays_it() -> void:
	var rb := _build(SA, {})
	var ink := rb.hero.kit.dash as InkBleedSkill
	ctx.skill = ink
	player.set("_dash_start_pos", player.global_position + Vector2(-330, 90))  # 긴 내닫기
	var line := SynergyInkButterfly.path_of(ctx, ink)
	assert_float(line[0].distance_to(line[1])).is_greater(ink.min_length)
	ink.cast(ctx, 0.0)
	var pools := get_children().filter(func(c: Node) -> bool: return c is DamageZone)
	assert_vector((pools[0] as Node2D).global_position).is_equal_approx(line[0], Vector2.ONE)
	assert_vector((pools[-1] as Node2D).global_position).is_equal_approx(line[1], Vector2.ONE)
	assert_int(SynergyInkButterfly.lift_ink(ctx)).is_equal(0)  # 갓 번진 먹은 그대로


## 넓게를 고른 먹은 붓길과 베낀 꽃으로 그린다: 나비가 떠나면 제 붓길이 옅어지고 (아직 치는 자리는 보인다), 완성의 마지막 타는 붓끝의 적을 친다 (독립 검토 12-26).
func test_the_brush_path_folds_away_and_the_last_stroke_lands() -> void:
	var ink := _full(&"dash", &"").hero.kit.dash as InkBleedSkill
	ctx.skill = ink
	assert_bool(ink.washed()).is_true()
	assert_object(ink._bloom_of(ink.finale_vfx)).is_not_same(ink.finale_vfx)
	var a := player.global_position
	var path := SaInkPathFx.new()  # 시험 판에는 효과 층이 없어 start가 안 그린다
	path.ctx = ctx
	ctx.add_to_world(path, a)
	SynergyInkButterfly.lift_ink(ctx)
	assert_float(path._thin_at).is_less(0.0)  # 갓 그은 획은 그대로
	path._t = 1.0
	SynergyInkButterfly.lift_ink(ctx)
	var was := path.shade()
	path._t = 1.0 + SaInkPathFx.GONE
	assert_float(path.shade()).is_between(0.3, was * 0.4)  # 옅게, 그러나 아직 보인다
	path.free()
	enemies.clear()
	_foe(a + Vector2(60, 0), SOLDIER)
	_foe(a + Vector2(90, 20), UnframedBoss.of(BOSS))
	assert_int(ink._last_stroke(ctx, a + Vector2(70, 0), a)).is_equal(2)
	var whole := roundi(ink.finale_damage * ink.fill_k() * ink.wash_burst)
	assert_int(int(enemies[1].get_meta(&"raw"))).is_equal(whole)  # 대장급은 온전히
	assert_int(int(enemies[0].get_meta(&"raw"))).is_equal(ink.filled(roundi(ink.finale_damage * ink.fill_k() * ink.wash_burst * ink.wash_crowd), enemies[0]))


## 붓길의 띠는 한 번만 셈한다: 그어지는 동안의 그물이 다 그은 그물과 같은 점을 쓰고, 셰이더 배열 안에 든다.
func test_the_brush_path_is_built_once() -> void:
	for whole in [false, true]:
		var path: SaInkPathFx = auto_free(SaInkPathFx.new())
		path.wide = 170.0
		path._plan(Vector2(260, -40), 4, whole)
		path._build()
		path._build_tips()
		assert_int(path._reach.size()).is_between(20, SaInkPathFx.MOST)
		assert_int(path._edge.size()).is_equal(path._reach.size())
		assert_int(path._uv.size()).is_equal(path._ink.pts.size())
		assert_int(path._raw.size()).is_equal(path._ink.pts.size())
		assert_float(path._uv[-1].y).is_equal(2.0 * path._reach.size() - 1.0)
		_push_frames(whole)
	assert_vector(SaInkPathFx.grown(0.0)).is_equal(Vector4.ZERO)
	assert_float(SaInkPathFx.grown(SaInkPathFx.TIP + 1.0 / 60.0).w).is_equal(0.0)  # 끝의 획은 자라기 전에 셈이 끝나 있다
	assert_vector(SaInkPathFx.grown(SaInkPathFx.FLICK)).is_equal_approx(Vector4.ONE, Vector4.ONE * 0.001)


## 틀을 밀어 본다: 끝의 획은 (2~4장의 가는 획도 완성의 갈래도) TIP에 한 번만 늘고, 다 그으면 셰이더를 뗀다.
func _push_frames(whole: bool) -> void:
	var go: SaInkPathFx = auto_free(SaInkPathFx.new())
	go.wide = 170.0
	go._plan(Vector2(260, -40), 4, whole)
	go._build()
	go._low = Node2D.new()
	go.add_child(go._low)
	go._low.material = ShaderMaterial.new()
	(go._low.material as ShaderMaterial).shader = SaInkPathFx.GROW
	go._hand()
	var body := go._reach.size()
	var grew := 0
	for i in 30:
		var was := go._reach.size()
		go._process(1.0 / 60.0)
		if go._reach.size() != was:
			grew += 1
			assert_float(go._t).is_equal_approx(SaInkPathFx.TIP, 1.0 / 30.0)
		assert_bool(go._low.material == null).is_equal(go._t >= SaInkPathFx.FLICK)
	assert_int(grew).is_equal(1)
	assert_int(go._reach.size()).is_greater(body)


func test_it_folds_shut_and_opens_as_wings() -> void:
	assert_float(InkButterflyFx.spread_at(0.0)).is_equal_approx(1.0, 0.001)
	assert_float(InkButterflyFx.spread_at(InkButterflyFx.SHUT)).is_less(0.2)
	assert_float(InkButterflyFx.spread_at(InkButterflyFx.LIFT)).is_equal_approx(1.0, 0.03)
	assert_float(InkButterflyFx.LIFT).is_between(0.25, 0.41)
	for wing in 2:
		for s: float in [0.0, 0.5, 1.0]:
			for w: float in [-1.0, 0.0, 1.0]:
				var wet := InkButterflyFx.point_at(wing, s, w, 0.0, 240.0)
				assert_float(wet.y).is_between(-0.01, InkButterflyFx.POOL * 1.1)
				assert_float(absf(wet.x)).is_less(125.0)
				assert_float(InkButterflyFx.point_at(wing, s, w, 1.0, 240.0).length()).is_less(InkButterflyFx.SIZE * 1.25)


func test_the_hero_shows_above_the_wings() -> void:
	_build(SA, {})
	var fx: InkButterflyFx = auto_free(InkButterflyFx.new())
	fx._hero = player
	var skip := fx._covers()
	assert_float(InkButterflyFx._seen(player.global_position + Vector2(0, -60), skip)).is_equal(0.0)
	assert_float(InkButterflyFx._seen(player.global_position + Vector2(0, -130), skip)).is_equal(0.0)
	assert_float(InkButterflyFx._seen(player.global_position + Vector2(90, -60), skip)).is_equal(1.0)


func test_the_boss_body_stays_clear() -> void:
	var skip := [[Vector2(50, 0), Vector2(40, 60)]]
	assert_float(InkButterflyFx._seen(Vector2(50, 0), skip)).is_equal(0.0)
	assert_float(InkButterflyFx._seen(Vector2(150, 0), skip)).is_equal(1.0)


## 가만히 선 판에서 완성한 발묵과 견준 몫: 떼 1.05~1.15. 대장 몫은 움직이는 판의 1.1~1.2배에 맞춰 (메인 12-26), 서면 1.4배까지. [form-ground] 줄에 수를 남긴다.
func test_the_pair_adds_a_measured_share() -> void:
	for g: Array in [["떼", _ring(12, 110.0), 1.05, 1.15], ["대장", [[Vector2(-60, 0), UnframedBoss.of(BOSS)]], 1.06, 1.4]]:
		var sums := []
		for on: bool in [false, true]:
			var rb := _full(&"dash", &"")
			enemies.clear()
			for f: Array in g[1]:
				_foe(f[0], f[1])
			VfxRng.seed_for_test(3)
			FightRng.seed_run(3)
			ctx.skill = rb.hero.kit.dash
			ctx.skill.cast(ctx, 0.0)
			if on:
				_clock += 10.0
				_eff().on_cast(ctx, 0.0)
			await _wait(6.0)
			sums.append(enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"raw")), 0))
			for e: Enemy in enemies:
				e.free()
			player.free()
			for c in get_children():
				if c is DamageZone or c is TickDelay:
					c.free()
		VfxRng.reset()
		var k := float(sums[1]) / maxf(sums[0], 1.0)
		print("[form-ground] 먹에서 난 나비 %s: %s (%.2f배)" % [g[0], sums, k])
		assert_float(k).override_failure_message("%s %.2f" % [g[0], k]).is_between(g[2], g[3])
