extends GdUnitTestSuite
## 갈로한 올가미 낚기 (30, LassoSnareFx): 돌리다 → 치는 순간 맞는 원에 눕고 → 조인다. 걸리면 팽팽, 빗나가면 되감김, 끊기면 떨어짐.

const MOVE := "올가미 낚기"

var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance


func after_test() -> void:
	Feedback.instance = _was


func _boss() -> Enemy:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/boss_general.tres") as EnemyData
	world.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	for ph: BossPhaseData in e.data.phases:
		for a: EnemyAttackData in ph.patterns:
			if a.move_name == MOVE:
				e.attack.data = a
	return e


func _windup(e: Enemy, serial: int, left: float) -> LassoSnareFx:
	e.attack.windup_serial = serial
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.target_point = Vector2(0, 260)
	e.attack.aim_dir = Vector2.DOWN
	e.attack._windup_total = e.attack.data.windup
	e.attack._timer = left
	BossElementFx.windup(e)
	var v := MetaRef.live(e, LassoSnareFx.META) as LassoSnareFx
	if v:
		v.set_process(false)
	return v


## 돌리는 고리는 커지고, 던지면 치는 순간 고리가 맞는 원에 꼭 맞게 눕는다.
func test_noose_grows_then_lands_on_the_hit_circle() -> void:
	var e := _boss()
	assert_str(e.attack.data.move_name).is_equal(MOVE)
	var v := _windup(e, 3, 0.85)
	assert_object(v).is_not_null()
	v._process(0.01)
	var small := v.loop.x
	e.attack._timer = 0.3
	v._process(0.01)
	assert_float(v.loop.x).is_greater(small * 1.5)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.SPIN)
	e.attack._timer = v.data.fly * 0.5
	v._process(0.01)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.FLY)
	e.attack._timer = 0.0
	v._process(0.01)
	assert_vector(v.tip).is_equal_approx(e.attack.target_point, Vector2.ONE)
	assert_vector(v.loop).is_equal_approx(Vector2.ONE * e.attack.data.radius, Vector2.ONE)


## 진짜 치는 길로: 빈 고리는 다 조인 뒤 되감겨 사라진다. 옛 그림은 안 나온다 (burst가 true).
func test_a_miss_closes_and_reels_back() -> void:
	var e := _boss()
	var v := _windup(e, 4, 0.0)
	e.attack.state = EnemyAttack.State.RECOVER
	assert_bool(BossElementFx.burst(e, e.attack.data, e.data.attack_fx)).is_true()
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.CINCH)
	v._process(v.data.cinch + 0.01)
	assert_float(v.loop.x).is_less(30.0)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.REEL)
	v._process(v.data.reel + 0.01)
	assert_bool(v.is_queued_for_deletion()).is_true()


## 예고가 끊기거나 새 예고면 줄이 떨어지고 치운다. 대장이 없어져도.
func test_a_broken_windup_drops_the_rope() -> void:
	var e := _boss()
	var v := _windup(e, 5, 0.5)
	e.attack.state = EnemyAttack.State.READY
	v._process(0.01)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.DROP)
	v._process(v.data.drop + 0.01)
	assert_bool(v.is_queued_for_deletion()).is_true()
	var old := _windup(e, 6, 0.5)
	var now := _windup(e, 7, 0.5)
	old._process(0.01)
	now._process(0.01)
	assert_int(old.phase).is_equal(LassoSnareFx.Phase.DROP)
	assert_int(now.phase).is_equal(LassoSnareFx.Phase.SPIN)
	e.free()
	now._process(0.01)
	assert_int(now.phase).is_equal(LassoSnareFx.Phase.DROP)


func test_only_this_move_and_warmed_up() -> void:
	var s: BossElementSet = load("res://data/vfx/element/galohan_earth.tres")
	assert_array(s.snares.keys()).contains_exactly([MOVE])
	var found := FxWarmup.collect([load("res://data/enemies/boss_general.tres")])
	assert_array(found["flow"]).contains([RopeStrand.SHADER])
