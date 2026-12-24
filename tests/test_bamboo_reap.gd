extends GdUnitTestSuite
## 죽림공 대숲 낫질의 잘리는 대 (30, BambooReapFx): 예고 때 서고, 낫날이 지나는 차례대로 베이고, 한 박자 늦게 넘어가고, 윗동은 뒤 굳음 안에 비운다 (낮은 밑동과 잎은 조금 더 남는다).

const CUT := "res://data/vfx/flow/jungnim_reap_cut.tres"
const R := 240.0

var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance


func after_test() -> void:
	Feedback.instance = _was


func _cut() -> BladeCutData:
	return load(CUT)


func test_only_the_spin_has_a_grove() -> void:
	var s: BossElementSet = load("res://data/vfx/element/jungnim_leaves.tres")
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	assert_object(s.cut_for("대숲 낫질", d).grove).is_not_null()
	assert_object(s.cut_for("beat_claw1", d).grove).is_null()


## 한 그루씩 떨어져 숨을 자리로 안 보인다: 한 대가 필살의 막는 폭의 1/7보다 가늘고, 대 사이가 대 폭의 두 배 넘게 빈다. 판정 원 안에만 선다.
func test_stems_stand_apart_and_inside() -> void:
	var g := _cut().grove
	var n: BambooReapFx = auto_free(BambooReapFx.make(g, R, -1.0))
	assert_int(n.feet.size()).is_between(11, 12)
	var answer: PilsalAnswerData = load("res://data/combat/pilsal_answer/jungnim_bamboo.tres")
	assert_float(g.half_px.y).is_less(answer.lure_px / 7.0)
	for i in n.feet.size():
		assert_float(n.feet[i].length()).is_between(R * 0.5, R)
		assert_float(n.talls[i]).is_between(g.cut_px * 1.5, 250.0)
		for j in i:
			assert_float(n.feet[i].distance_to(n.feet[j])).is_greater(g.half_px.y * 6.0)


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


## 한 박자가 있고, 마지막 대까지 치고 나서 0.95초 (이 기술의 뒤 굳음 0.9초쯤) 안에 눕고 옅어진다.
func test_the_beat_comes_late_but_the_tops_clear_in_the_recovery() -> void:
	var c := _cut()
	var g := c.grove
	assert_float(g.beat).is_between(0.1, 0.2)
	assert_float(c.draw + g.beat + g.slide * 0.6 + g.fall + g.rest + g.fade).is_less_equal(0.95)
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


## 무대에서 자료를 따라가면 대숲까지 닿아 셰이더가 미리 데워진다.
func test_warmed_up_with_the_stage() -> void:
	var found := FxWarmup.collect([load("res://data/stages/chochungdo2_garden.tres")])
	assert_array(found["flow"]).contains([BambooReapFx.SHADER])


func _mantis(world: Node2D) -> Enemy:
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	world.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	for p: EnemyAttackData in e.data.patterns:
		for x: EnemyAttackData in [p, p.follow_up, p.follow_up.follow_up if p.follow_up else null]:
			if x and x.move_name == "대숲 낫질" and x.kind == EnemyAttackData.Kind.CONE:
				e.attack.data = x
	return e


func _windup(e: Enemy, serial: int) -> BambooReapFx:
	e.attack.windup_serial = serial
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.aim_dir = Vector2.DOWN
	BossElementFx.windup(e)
	var n := MetaRef.live(e, BambooReapFx.META) as BambooReapFx
	if n:
		n.set_process(false)
	return n


## 진짜 대장으로: 예고에 서고, 끊기면 도로 들어가고, 치면 베이고, 대장이 없어지면 함께 치운다.
func test_real_boss_stands_cuts_and_clears() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var e := _mantis(world)
	assert_int(e.attack.data.kind).is_equal(EnemyAttackData.Kind.CONE)
	assert_str(e.attack.data.move_name).is_equal("대숲 낫질")
	var n := _windup(e, 5)
	assert_object(n).is_not_null()
	assert_bool(BambooReapFx.standing(e)).is_true()
	e.attack.state = EnemyAttack.State.READY  # 끊김
	assert_bool(BambooReapFx.standing(e)).is_false()
	n._process(0.01)
	n._process(BambooReapFx.WITHER + 0.01)
	assert_bool(n.is_queued_for_deletion()).is_true()
	var m := _windup(e, 6)
	assert_object(m).is_not_same(n)
	assert_bool(BladeCutFx.strike(e, e.attack.data)).is_true()
	assert_float(m._hit).is_equal(0.0)
	e.attack.state = EnemyAttack.State.RECOVER
	m._process(0.3)
	assert_bool(m.is_queued_for_deletion()).is_false()
	var k := _windup(e, 7)
	e.attack.state = EnemyAttack.State.RECOVER  # 낫 말고 다른 그림이 대신 친 때
	k._process(0.01)
	assert_float(k._gone).is_greater_equal(0.0)
	var old := _windup(e, 8)
	var l := _windup(e, 9)  # 한 프레임 안에 끊기고 바로 새 예고: 옛 대숲만 들어간다
	old._process(0.01)
	l._process(0.01)
	assert_float(old._gone).is_greater_equal(0.0)
	assert_float(l._gone).is_less(0.0)
	e.free()
	l._process(0.01)
	l._process(BambooReapFx.WITHER + 0.01)
	assert_bool(l.is_queued_for_deletion()).is_true()
