extends GdUnitTestSuite
## 죽림공 대숲 낫질의 잘리는 대 (30, BambooReapFx): 예고 때 서고, 낫날이 지나는 차례대로 베이고, 한 박자 늦게 넘어가고, 다음 공격 전에 비운다.

const CUT := "res://data/vfx/flow/jungnim_reap_cut.tres"
const R := 240.0


func _cut() -> BladeCutData:
	return load(CUT)


func test_only_the_spin_has_a_grove() -> void:
	var s: BossElementSet = load("res://data/vfx/element/jungnim_leaves.tres")
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	assert_object(s.cut_for("대숲 낫질", d).grove).is_not_null()
	assert_object(s.cut_for("beat_claw1", d).grove).is_null()


## 가늘고 많아 숨을 자리로 안 보인다: 한 대가 필살의 막는 폭의 1/10보다 가늘고, 대 사이가 대 폭의 네 배 넘게 빈다. 판정 원 안에만 선다.
func test_stems_are_thin_many_and_inside() -> void:
	var g := _cut().grove
	var n: BambooReapFx = auto_free(BambooReapFx.make(g, R, -1.0))
	assert_int(n.feet.size()).is_greater_equal(12)
	var answer: PilsalAnswerData = load("res://data/combat/pilsal_answer/jungnim_bamboo.tres")
	assert_float(g.half_px).is_less(answer.lure_px * 0.1)
	for i in n.feet.size():
		assert_float(n.feet[i].length()).is_between(R * 0.5, R)
		assert_float(n.talls[i]).is_between(g.cut_px * 1.5, 250.0)
		for j in i:
			assert_float(n.feet[i].distance_to(n.feet[j])).is_greater(g.half_px * 8.0)


## 베이는 때 = 낫날의 끝이 그 각에 닿는 때 (BladeCutFx와 같은 셈).
func test_each_stem_is_cut_when_the_blade_gets_there() -> void:
	var c := _cut()
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var aim := Vector2.DOWN.rotated(0.4)
	var blade := BladeCutFx.cone(world, c, Vector2.ZERO, aim, R, 360.0, -1.0)
	blade.set_process(false)
	for s: float in [0.35, 0.5, 0.7, 0.9, 0.98]:
		var foot := blade.at(s, 0.0).rotated(aim.angle())
		var t := BambooReapFx.cut_time(foot, aim.angle(), -1.0, c.start_k, c.draw)
		assert_float(BladeCutFx.at_time(c, t).x).override_failure_message("길 %.2f" % s).is_equal_approx(s, 0.01)
	assert_float(BambooReapFx.cut_time(blade.at(0.1, 0.0).rotated(aim.angle()), aim.angle(), -1.0, c.start_k, c.draw)).is_equal(0.0)


## 한 박자가 있고, 마지막 대까지 치고 나서 0.9초 (이 기술의 뒤 굳음) 안에 눕고 옅어진다.
func test_the_beat_comes_late_but_clears_before_the_next_move() -> void:
	var c := _cut()
	var g := c.grove
	assert_float(g.beat).is_between(0.1, 0.2)
	assert_float(c.draw + g.beat + g.slide * 0.6 + g.fall - 0.05 + g.fade).is_less_equal(0.9)
	for a in 24:
		assert_float(absf(BambooReapFx.fall_dir(Vector2.from_angle(TAU * a / 24.0), -1.0).x)).is_greater(0.3)


## 예고가 끊기면 베이지 않고 도로 들어가 사라진다. 베이면 다 끝난 뒤 사라진다.
func test_leaves_when_the_windup_is_gone_or_done() -> void:
	var c := _cut()
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var n := BambooReapFx.make(c.grove, R, -1.0)
	world.add_child(n)
	n.set_process(false)
	n._process(0.1)  # 붙잡은 적이 없다 = 끊김
	n._process(0.2)
	assert_bool(n.is_queued_for_deletion()).is_true()
	var m := BambooReapFx.make(c.grove, R, -1.0)
	world.add_child(m)
	m.set_process(false)
	m.reap(c, Vector2.ZERO, 0.0)
	m._process(c.grove.life(c.draw) - 0.05)
	assert_bool(m.is_queued_for_deletion()).is_false()
	m._process(0.1)
	assert_bool(m.is_queued_for_deletion()).is_true()


func test_warmed_up_with_the_stage() -> void:
	assert_object(FxWarmup.flow_shader(_cut().grove)).is_same(BambooReapFx.SHADER)


## 대가 선 예고에는 몸 둘레를 도는 잎 장식이 없다 (붉은 원이 묻히지 않게). 끊긴 뒤에는 없는 것으로 센다.
func test_standing_only_while_the_windup_is_held() -> void:
	var who: Node2D = auto_free(Node2D.new())
	assert_bool(is_instance_valid(MetaRef.live(who, BambooReapFx.META))).is_false()
	assert_str(FileAccess.get_file_as_string("res://scripts/fx/boss_element_fx.gd")).contains("if BambooReapFx.standing(e) or")
