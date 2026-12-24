extends GdUnitTestSuite
## 필살 마지막 타의 끝 (12-24 사용자 "맞는 건지 마는 건지 모르겠네"): 맞음·막음·피함을 모든 대장 한 곳에서.

const SODA := "res://data/combat/boss_frame_soda.tres"


func test_soda_final_blow_is_a_sword_sweep() -> void:
	var f := load(SODA) as BossFrameData
	assert_object(f.pilsal_sweep).is_not_null()
	assert_int(f.pilsal_range_kind).is_equal(PilsalRange.Kind.FAN)
	var d: EnemyAttackData = (load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData).boss_feel.big_beat.attack
	assert_float(d.leap_shadow_grow).is_between(0.1, 0.6)
	while d.follow_up:
		d = d.follow_up
	assert_str(String(d.live_anim)).is_equal("l_sweep")  # 외치지 않고 휘두른다


func test_fire_reaches_the_hero_when_it_strikes_and_never_the_back() -> void:
	var f := load(SODA) as BossFrameData
	var c := Vector2(100, 40)
	var dir := Vector2.RIGHT
	var tip := c + dir * f.pilsal_range_exit
	var half := PI - deg_to_rad(f.pilsal_range_size)
	var s: PilsalSweepData = f.pilsal_sweep
	assert_float(PilsalFireSweep.way(-dir, half, s.side, 0.5).angle_to(c - tip)).is_equal_approx(0.0, 0.001)
	assert_float(FlowRibbonFx.at_time(s.ribbon, s.ribbon.draw * 0.5).x).is_between(0.45, 0.6)  # 칠 때 불 머리 = 영웅 자리
	for i in s.pops:
		var out := PilsalFireSweep.way(-dir, half, s.side, (i + 0.5) / s.pops)
		assert_bool(PilsalShape.inside(PilsalRange.Kind.FAN, c, dir, f.pilsal_range_exit, tip + out * (s.pop_at + s.pop_px), f.pilsal_range_size)).is_true()


func test_flame_stands_up_from_its_line() -> void:
	for ends: Array in [[Vector2(-40, 0), Vector2(40, 0)], [Vector2(40, 0), Vector2(-40, 0)], [Vector2(0, 0), Vector2(5, -90)], [Vector2(0, -90), Vector2(3, 0)]]:
		var x := FlowTongue.frame_of(ends[0], ends[1], 50.0)
		assert_vector(x * Vector2(0, 1)).is_equal_approx(ends[0], Vector2(0.01, 0.01))
		assert_vector(x * Vector2(1, 1)).is_equal_approx(ends[1], Vector2(0.01, 0.01))
		assert_float((x * Vector2(0.5, 0) - x * Vector2(0.5, 1)).y).is_less(0.0)


func test_every_boss_has_its_own_bits() -> void:
	var d := PilsalHitLookData.get_default()
	assert_int(d.bosses.size()).is_equal(12)
	for id: String in d.bosses:
		var ed := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_str(String(ed.id)).is_equal(id)
		assert_int(int(d.look(ed.id)["n"])).is_between(4, 16)
	assert_float(d.fly_time + d.down_time).is_less(0.601)  # 그 뒤 바로 조작
	assert_float(PilsalResult.palette(null).body.a).is_equal(1.0)


func test_block_word_is_not_doubled() -> void:
	assert_int(PilsalResult.guards(null)).is_equal(0)
	assert_bool(GuardStroke.small).is_true()


func test_big_loss_stays_on_the_bar_before_it_drops() -> void:
	var v := HpViewState.new()
	v.tick(0.016, 100, 100)
	HpViewState.hold_chunk(10.0)
	v.tick(0.1, 60, 100)
	assert_float(v.shown).is_equal(1.0)
	HpViewState.hold_chunk(-1.0)
	v.tick(0.1, 60, 100)
	assert_float(v.shown).is_less(1.0)


func test_shield_breaks_toward_the_blow() -> void:
	for i in PilsalShieldBreak.PIECES:
		assert_vector(PilsalShieldBreak.piece(i, 0.0)).is_equal(Vector3.ZERO)
		assert_float(PilsalShieldBreak.piece(i, 1.0).x).is_greater(40.0)  # 받아 낸 쪽으로 튕긴다
