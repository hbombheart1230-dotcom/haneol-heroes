extends GdUnitTestSuite
## 오이당 혀 (30, FrogTongue · BossSwallowView): 그림만 — 치는 때에 끝이 닿고, 늘면 가늘고 줄면 굵고, 실은 끊기고, 다 지워진다.

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const FROG := preload("res://data/enemies/cc_frog.tres")
const DT := 1.0 / 60.0

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	Rig.teardown()


func _tongue_move() -> EnemyAttackData:
	for a: EnemyAttackData in FROG.phases[0].patterns + FROG.patterns:
		if a and a.debuff and a.debuff.kind == BossDebuffData.Kind.SWALLOW:
			return a
	return null


func test_flesh_keeps_its_volume() -> void:
	assert_float(FrogTongue.thick(500.0)).is_less(FrogTongue.thick(250.0))
	assert_float(FrogTongue.thick(250.0)).is_less(FrogTongue.thick(90.0))
	assert_float(FrogTongue.thick(0.0)).is_less_equal(1.25)


func test_strands_break_and_everything_clears() -> void:
	var n := FrogTongue.make(auto_free(Node2D.new()))
	n.shoot(Vector2.ZERO, Vector2(0, 400))
	n.step(DT, Vector2.ZERO, Vector2(0, 400), 0.5)
	n.stick(Vector2(0, 440))
	assert_bool(n.bare()).is_false()
	for i in 60:  # 가까이서 당겨 줄이 안 늘어나도 (실이 남지 않는다)
		n.step(DT, Vector2.ZERO, Vector2(0, maxf(400.0 - 5.0 * i, 380.0)), 0.5)
	assert_bool(n.bare()).is_true()
	assert_bool(n._rope.points[9].is_finite()).is_true()


## 예고 동안은 안 보이다가 치기 직전에 떠나, 치는 순간 끝이 영웅에게 닿아 있다. 판정이 읽는 값은 하나도 안 바뀐다.
func test_tip_arrives_when_the_blow_lands() -> void:
	var a := _tongue_move()
	assert_object(a).is_not_null()
	var b := rig.boss(FROG)
	b.set_process(false)
	rig.player.global_position = b.global_position + Vector2(0, 400)
	b.attack.data = a
	b.attack.state = EnemyAttack.State.WINDUP
	b.attack.late_hold = 0.0
	b.attack._holding = false
	b.attack.aim_dir = Vector2.DOWN
	b.attack._timer = 0.5
	var v := BossSwallowView.make(b)
	v.set_process(false)
	v._process(DT)
	assert_bool(v._tongue.visible).is_false()
	b.attack._timer = BossSwallowView.SHOOT * 0.5
	v._process(DT)
	assert_bool(v._tongue.visible).is_true()
	var hero := rig.player.global_position + BossSwallowView.CHEST
	assert_float(v._tongue.tip.distance_to(hero)).is_greater(40.0)
	b.attack._timer = 0.0001
	v._process(DT)
	assert_float(v._tongue.tip.distance_to(hero)).is_less(6.0)
	assert_float(b.attack._timer).is_equal_approx(0.0001, 0.00001)
	assert_vector(b.attack.aim_dir).is_equal(Vector2.DOWN)
	v.free()


func test_tongue_is_warmed() -> void:
	assert_array(FxWarmup.collect([FROG])["flow"]).contains([FrogTongue.SHADER])


func _pose(p: Player) -> Array:
	var v := p.get_node("PlayerView") as Node2D
	return [v.position, v.scale, v.modulate, v.z_index, v.rotation]


## 붙잡힌 영웅의 그림은 뱉을 때도, 대장이나 판이 사라질 때도 처음 그대로 돌아온다.
func test_hero_picture_always_comes_back() -> void:
	if rig.player.get_node_or_null("PlayerView") == null:
		var stand := Node2D.new()
		stand.name = "PlayerView"
		rig.player.add_child(stand)
	var was := _pose(rig.player)
	for how: String in ["spit", "free"]:
		var b := rig.boss(FROG)
		b.set_process(false)
		b.attack.data = _tongue_move()
		var v := BossSwallowView.make(b)
		v.set_process(false)
		v.gulp(rig.player, 0.25)
		for i in 8:
			v._process(DT)
		assert_array(_pose(rig.player)).is_not_equal(was)
		if how == "spit":
			v.spit(Vector2.DOWN)
		v.free()
		assert_array(_pose(rig.player)).is_equal(was)


## 예고가 끊기면 나가던 혀도 없어지고, 늦게 치기는 그 한 박자까지 기다린다.
func test_tongue_follows_the_windup() -> void:
	var b := rig.boss(FROG)
	b.set_process(false)
	b.attack.data = _tongue_move()
	b.attack.state = EnemyAttack.State.WINDUP
	b.attack.aim_dir = Vector2.DOWN
	b.attack._holding = false
	b.attack._chain_hit = false
	b.attack.late_hold = 0.3
	b.attack._timer = 0.02
	var v := BossSwallowView.make(b)
	v.set_process(false)
	v._process(0.06)
	assert_bool(v._tongue.visible).is_false()
	b.attack.late_hold = 0.0
	v._process(DT)
	assert_bool(v._tongue.visible).is_true()
	b.attack.state = EnemyAttack.State.READY
	v._process(DT)
	assert_bool(v.is_queued_for_deletion()).is_true()
