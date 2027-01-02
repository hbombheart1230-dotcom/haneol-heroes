extends GdUnitTestSuite
## 해시계 넓게 = 판이 커지고, 깨질 때 판 위의 떼를 제자리에서 한 번 더 친다 (32, SundialBreak).

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0

var _all: Array = []


func _ctx() -> SkillContext:
	var p := Player.new()
	p.hero = SJ.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	p.facing = Vector2.RIGHT
	var c := SkillContext.new()
	c.player = p
	c.world = self
	c.hit_stop_enabled = false
	_all = []
	c.enemy_source = func() -> Array: return _all
	return c


func _soldier(at: Vector2, data := "waegun_soldier") -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/%s.tres" % data)
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 99999
	e.health.current = 99999
	_all.append(e)
	return e


func test_no_card_no_break() -> void:
	var c := _ctx()
	assert_object(SundialBreak.start(c, c.player.hero.kit.counter as SundialSkill, Vector2.ZERO, {}, 0)).is_null()


func test_break_hits_each_foe_on_the_plate_once_after_the_turn() -> void:
	for c_big: Array in [[2, 0], [2, 50], [0, 50]]:  # [넓게 장 수, 완성의 한 방]
		var cards: int = c_big[0]
		var big: int = c_big[1]
		var c := _ctx()
		var s := c.player.hero.kit.counter as SundialSkill
		c.skill = s
		var on: Array[Enemy] = [_soldier(Vector2(150, 0)), _soldier(Vector2(-150, 60), "heavy")]
		var want := roundi(big * s.crowd_share(on[0]) + s.damage * s.break_share * cards)
		var out := _soldier(Vector2(s.radius + 200.0, 0))
		var bosses: Array[Enemy] = [_soldier(Vector2(60, 60), "boss_general"), _soldier(Vector2(-60, 60), "waegun_elite")]
		var ghost := _soldier(Vector2(0, -90))  # 무적
		ghost._damage_mult = 0.0
		var rim := _soldier(Vector2(0, s.radius - 4.0))
		on[0]._damage_mult = 2.0
		var d := SundialBreak.start(c, s, Vector2.ZERO, SundialBreak.mults_of(on), cards, big)
		on[0]._damage_mult = 1.0
		d.set_physics_process(false)
		var wait := s.vfx_impact.piece_sweep
		for i in floori(wait / DT):
			d.tick(DT)
		assert_int(on[0].health.current).is_equal(99999)  # 바늘이 도는 동안은 치지 않는다
		for i in 10:
			d.tick(DT)
		assert_int(99999 - on[0].health.current).is_equal(want * 2)
		assert_int(99999 - on[1].health.current).is_equal(want)
		for e in bosses:
			assert_int(99999 - e.health.current).is_equal(big)  # 완성의 한 방은 대장도 맞는다, 넓게의 몫과 떼의 배율은 없이
		for e: Enemy in [out, ghost] + ([] if big > 0 else bosses):
			assert_int(e.health.current).is_equal(99999)
		assert_int(rim.health.current).is_less(99999)
		assert_vector(c.origin).is_equal(Vector2.INF)  # 때린 쪽 자리를 되돌린다
		var plain := _soldier(Vector2(0, s.radius + 400.0))  # 여느 기술 타를 맞은 졸병
		c.hit(plain, 1, false)
		for e: Enemy in [on[0], rim]:  # 제자리에서 크게 움찔만 (유성·성좌진으로 이어 치게)
			assert_bool(e.launch.active()).is_false()
			assert_float(e.reaction._k).is_equal_approx(plain.reaction._k * s.break_flinch, 0.001)


## 완성의 한 방은 바늘의 몫을 옮긴 것: 바늘에 맞고 판 밖으로 걸어 나간 대장도 받아, 한 적이 받는 합이 그대로다. 넓게의 몫은 판 위에서만.
func test_the_finale_follows_whoever_the_hands_hit() -> void:
	for walks: bool in [false, true]:
		var c := _ctx()
		var s := c.player.hero.kit.counter as SundialSkill
		c.skill = s
		s.vfx_level = SkillRows.pack(2, 3, 3)
		s.more_sweeps = 3
		s.finale_share = 0.45
		var boss := _soldier(Vector2(40, 0), "boss_general")
		var foe := _soldier(Vector2(-40, 0))
		var run := s.cast(c, 0.0)
		for i in ceili((s.vfx_impact.piece_sweep + 0.02) / DT):
			run.tick(DT)
			await get_tree().physics_frame
		if walks:
			boss.global_position = Vector2(s.radius + 400.0, 0)
			foe.global_position = Vector2(-s.radius - 400.0, 0)
		for i in 20:
			await get_tree().physics_frame
		var sum := 0
		var crowd := 0
		for hit in s.hit_list():
			sum += hit
			crowd += roundi(hit * s.crowd_share(foe))
		assert_int(sum).is_equal(66)  # 30 + 12 × 3 (거듭 쓸기 셋)
		assert_int(99999 - boss.health.current).override_failure_message("걸어 나감 %s" % walks).is_equal(sum)
		if walks:
			assert_int(99999 - foe.health.current).is_equal(crowd)
		else:
			assert_int(99999 - foe.health.current).is_greater(crowd)


## 바늘을 모두 무적으로 넘기고 나간 대장은 완성의 한 방도 안 받는다 (따라가는 것은 바늘에 맞은 적뿐).
func test_the_finale_leaves_who_dodged_every_hand() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.counter as SundialSkill
	c.skill = s
	s.finale_share = 0.45
	var boss := _soldier(Vector2(40, 0), "boss_general")
	var keep := boss.health.modifiers.duplicate()
	for k in [HealthActionType.Enum.NONE, HealthActionType.Enum.KINETIC]:
		boss.health.modifiers[k] = HealthModifier.new(0, 0.0)
	var run := s.cast(c, 0.0)
	for i in ceili((s.vfx_impact.piece_sweep + 0.02) / DT):
		run.tick(DT)
		await get_tree().physics_frame
	boss.health.modifiers = keep
	boss.global_position = Vector2(s.radius + 400.0, 0)
	for i in 20:
		await get_tree().physics_frame
	assert_int(boss.health.current).is_equal(99999)


## 진짜로 쓰면: 가운데(겨눈) 적이 바늘에 맞아 반격 배율이 풀려도, 깨지는 한 방은 누른 순간의 배율로 온다.
func test_cast_keeps_the_press_mult_for_the_aimed_foe() -> void:
	var c := _ctx()
	var s := c.player.hero.kit.counter as SundialSkill
	c.skill = s
	s.vfx_level = SkillRows.pack(2, 2, 0)
	var e := _soldier(Vector2.ZERO)
	e._damage_mult = 1.5
	e.health.damaged.connect(func(_e: Node, _k: int, _a: int, _i: int, _m: float, _p: int) -> void: e._damage_mult = 1.0)
	s.cast(c, 0.0)
	for i in ceili((s.vfx_impact.piece_sweep + s.break_after) / DT) + 20:
		await get_tree().physics_frame
	# 배율은 표만 흉내 낸 것이라 바늘 한 방은 그대로, 깨지는 한 방만 1.5배로 온다 (배율을 늦게 적으면 1배)
	assert_int(99999 - e.health.current).is_equal(roundi(s.damage * s.crowd_share(e)) + roundi(s.damage * s.break_share * 2 * 1.5))


## 판 조각은 넓게 장마다 더 멀리 튀고, 넓게가 없으면 예전 그대로.
func test_plate_scatters_farther_per_wide_card() -> void:
	var d: SkillVfxData = (SJ as HeroData).kit.counter.vfx_impact
	assert_float(d.wide_scatter).is_greater(0.0)
	var want := {0: 0.0, SkillRows.pack(4, 0, 4): 0.0, SkillRows.pack(1, 1, 0): d.wide_scatter, SkillRows.pack(4, 4, 0): d.wide_scatter * 4.0}
	var pc: VfxPieces = auto_free(VfxPieces.new())
	for level: int in want:
		pc.pieces(d, Vector2.ZERO, Vector2.UP, level, 400.0)
		assert_float(float(pc._sets[-1]["scatter"])).is_equal_approx(want[level], 0.001)


## 더 튀는 몫은 깨지는 한 방과 함께 시작한다 (먼저 흩어지면 빈 판이 때리는 것처럼 보인다).
func test_plate_bursts_together_with_the_strike() -> void:
	var s := (SJ as HeroData).kit.counter as SundialSkill
	var d := s.vfx_impact
	assert_float(d.wide_scatter_after).is_equal(s.break_after)
	var at := d.piece_sweep + s.break_after
	assert_float(VfxPiecesDraw.wide_push(d, 100.0, at - DT)).is_equal(0.0)
	assert_float(VfxPiecesDraw.wide_push(d, 100.0, at + DT * 2)).is_greater(40.0)
	assert_float(VfxPiecesDraw.wide_push(d, 100.0, at + VfxPiecesDraw.WIDE_PUSH)).is_equal_approx(100.0, 0.001)


## 넓게 0~4장 어디서나 판 그림의 끝 = 맞는 끝 + 적 몸 (화면 상한에 깎이지 않는다, 보이는 가로 661px 기준).
func test_the_plate_reaches_its_hit_edge_at_every_width() -> void:
	var s := (SJ as HeroData).kit.counter.duplicate() as SundialSkill
	var d := s.vfx_impact
	var feel := SkillStageFeel.get_default()
	for wide in 5:
		s.radius = 220.0 + 22.5 * wide
		FxCoverage.cap_k = s.wide_k()
		var pl := FxCoverage.plan(d, SkillRows.pack(1, wide, 0), s.radius + s.ring_edge_px, feel, 661.0)
		FxCoverage.cap_k = 1.0
		assert_float(float(pl["size"]) * d.art_fill * 0.5).override_failure_message("넓게 %d" % wide).is_equal_approx(s.radius + s.ring_edge_px, 0.5)
