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


## 12-25 사용자 "저 큰 폭풍 뭐야? 계속 나오잖아": 친 뒤 띠가 마르면 쓸기도 걷힌다 (다시 긋지 않는다).
func test_fire_sweep_is_drawn_once_and_goes_away() -> void:
	var v := PilsalFireSweep.new()
	v.d = (load(SODA) as BossFrameData).pilsal_sweep
	v._e = weakref(self)
	add_child(v)
	v.strike()
	var first := v._ribbon
	assert_object(first).is_not_null()
	for i in 6000:
		await get_tree().process_frame
		if not is_instance_valid(v):
			break
		for c in v.get_children():
			if c is FlowRibbonFx:
				assert_bool(c == first).override_failure_message("띠를 다시 그었다").is_true()
		if v._t > 6.0:
			break
	var gone := not is_instance_valid(v)
	if not gone:
		v.free()
	assert_bool(gone).override_failure_message("친 뒤에도 쓸기가 남아 있다").is_true()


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


## 네 영웅 모두 제 색으로 선다 (12-24: 없는 칸을 읽어 방패가 아예 안 나오던 것을 영상에서 찾음).
func test_every_hero_raises_a_shield_in_its_own_colour() -> void:
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var p: Player = auto_free(Player.new())
		p.hero = load("res://data/heroes/%s.tres" % id)
		var s := PilsalShieldBreak.play(p, Vector2.LEFT)
		assert_object(s).is_not_null()
		assert_float(s.position.x).is_less(0.0)  # 맞은 쪽 앞에
		assert_bool(s.color.r > 0.6 and s.color.g < 0.35 and s.color.b < 0.35).override_failure_message(id).is_false()  # 빨강은 예고만


func test_shield_cracks_are_jagged_and_do_not_cross() -> void:
	for u in PilsalShieldBreak.DEEP + 1:
		assert_float(PilsalShieldBreak.cut(0, u)).is_equal(0.0)
		assert_float(PilsalShieldBreak.cut(PilsalShieldBreak.PIECES, u)).is_equal(1.0)
		for j in PilsalShieldBreak.PIECES:
			assert_float(PilsalShieldBreak.cut(j + 1, u)).is_greater(PilsalShieldBreak.cut(j, u))
	assert_float(PilsalShieldBreak.cut(2, 0)).is_not_equal(PilsalShieldBreak.cut(2, 1))
