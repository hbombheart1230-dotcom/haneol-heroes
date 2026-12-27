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
	var found := FxWarmup.collect([load("res://data/vfx/enemy/galohan_snare.tres")])  # 이 자료 하나로도 (갈로한의 다른 줄이 이미 데우므로)
	assert_array(found["flow"]).contains([RopeStrand.SHADER])


func _hero(e: Enemy, at: Vector2) -> Player:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	e.get_parent().add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = at
	e.target = p
	return p


func _caught(e: Enemy, serial: int, src: Object) -> LassoSnareFx:
	var v := _windup(e, serial, 0.0)
	e.attack.state = EnemyAttack.State.RECOVER
	LassoSnareFx.strike(e, e.attack.data)
	assert_vector(v.tip).is_equal(e.attack.target_point)  # 치는 순간 = 맞는 원 그대로
	assert_vector(v.loop).is_equal(Vector2.ONE * e.attack.data.radius)
	var g := (e.target as Player).cc_guard
	g.tick(99.0)
	assert_bool(g.root(src, 0.8, 0.5)).is_true()
	v._process(v.data.cinch + 0.01)
	return v


## 정말 묶였을 때만 허리에 조이고 팽팽하다: 풀리면 줄이 떨어지고, 자국은 원의 가운데가 아니라 영웅의 발밑이다.
func test_a_catch_holds_until_the_root_ends() -> void:
	var e := _boss()
	var p := _hero(e, Vector2(90, 220))
	var v := _caught(e, 11, e)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.HOLD)
	assert_vector(v.stood).is_equal(p.global_position)
	v._process(0.1)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.HOLD)
	assert_float(v.floor_y).is_equal_approx(p.global_position.y, 0.1)
	v._process(e.attack.data.root_time - v.data.cinch - 0.1)  # 묶인 동안은 끝까지 쥔다
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.HOLD)
	p.cc_guard.free_root()  # 내닫기로 풀림
	v._process(0.01)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.DROP)
	var w := _caught(e, 16, e)  # 영웅의 시계가 멈춰 묶임이 안 끝나도 줄은 놓는다
	w._process(e.attack.data.root_time + 0.2)
	assert_int(w.phase).is_equal(LassoSnareFx.Phase.DROP)


## 대장이 화면 위쪽이면 줄 끝은 영웅의 머리 뒤로, 아래쪽이면 앞으로.
func test_the_rope_passes_behind_the_head_when_the_boss_is_farther() -> void:
	var e := _boss()
	_hero(e, Vector2(0, 260))
	var v := _caught(e, 17, e)
	v._process(0.05)
	var last := v.rope.points.size() - 1
	assert_int(LassoSnarePaint.behind_from(v)).is_less(last)
	e.global_position = Vector2(0, 520)
	v._process(0.05)
	assert_int(LassoSnarePaint.behind_from(v)).is_equal(last)


## 쓰러진 영웅, 남이 건 묶기, 사라진 영웅에게는 줄이 남지 않는다.
func test_the_rope_never_stays_on_the_wrong_hero() -> void:
	var e := _boss()
	var p := _hero(e, Vector2(0, 250))
	var other: Node = auto_free(Node.new())
	assert_int(_caught(e, 12, other).phase).is_equal(LassoSnareFx.Phase.REEL)
	var v := _caught(e, 13, e)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.HOLD)
	p.health.current = 0
	assert_bool(p.is_dead()).is_true()
	v._process(0.01)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.DROP)
	p.health.current = p.health.max
	var w := _caught(e, 14, e)
	p.free()
	w._process(0.01)
	assert_int(w.phase).is_equal(LassoSnareFx.Phase.DROP)


## 누운 고리는 자로 그린 원이 아니지만 맞는 넓이를 그대로 말한다: 어디서나 판정 반지름의 90~105%, 평균은 97~101%, 가장 넓은 곳과 좁은 곳이 6% 넘게 다르다.
func test_the_noose_is_uneven_but_tells_the_true_width() -> void:
	for s in 40:
		var kin := TAU * s / 40.0
		for knot_at: float in [0.0, 1.7, -2.6]:
			var lo := INF
			var hi := 0.0
			var sum := 0.0
			var pts := LassoSnarePaint.ring(Vector2(30, 40), Vector2(130, 130), 0.0, 0.0, TAU, 0.0, 0.0, knot_at, 1.0, kin)
			for i in pts.size() - 1:
				var r := pts[i].distance_to(Vector2(30, 40)) / 130.0
				lo = minf(lo, r)
				hi = maxf(hi, r)
				sum += r
			assert_float(lo).is_greater_equal(0.9)
			assert_float(hi).is_less_equal(1.05)
			assert_float(sum / (pts.size() - 1)).is_between(0.97, 1.01)
			assert_float(hi - lo).is_greater(0.06)
			assert_vector(pts[0]).is_equal_approx(pts[-1], Vector2(0.1, 0.1))  # 이음매가 없다
	var c := LassoSnarePaint.coarse(0.0, TAU, 33, 1.0, 1.0, 2.0)
	assert_float(c[0].x).is_equal_approx(c[32].x, 0.001)


## 늦게 치기면 그만큼 더 돌리다 던진다.
func test_a_late_strike_keeps_spinning() -> void:
	var e := _boss()
	var v := _windup(e, 15, 0.05)
	e.attack.late_hold = 0.5
	e.attack._holding = false
	e.attack._chain_hit = false
	v._process(0.01)
	assert_int(v.phase).is_equal(LassoSnareFx.Phase.SPIN)


## 광폭 "올가미 던지기" (33, 띠로 당기기): 같은 고리가 띠 위의 겨눈 자리에 눕고, 맞았을 때만 감긴다. 띠 밖으로는 안 나간다.
func test_the_frenzy_pull_throws_the_same_noose_along_its_lane() -> void:
	var e := _boss()
	var d := e.data.boss_feel.frenzy_pull
	for hit: bool in [true, false]:
		e.attack.data = BossFrenzyShove.settled(d, 1.0)  # 게임이 끼우는 사본
		var v := _windup(e, 20 + int(hit), 0.0)
		assert_object(v).is_not_null()
		assert_bool(v.line).is_true()
		v._process(0.01)
		assert_vector(v.land).is_equal_approx(e.global_position + Vector2(0, 260), Vector2.ONE)
		assert_float(v.radius).is_equal(d.width * 0.5)
		e.attack.target_point = Vector2(0, d.length * 3.0)
		assert_float(v._spot(e.attack).distance_to(e.global_position)).is_less_equal(d.length + 1.0)
		var p: Player = auto_free((load("res://scenes/player.tscn") as PackedScene).instantiate())
		e.get_parent().add_child(p)
		e.target = p
		e.attack.last_hit = hit
		assert_bool(LassoSnareFx.strike(e, e.attack.data)).is_true()
		v._process(v.data.cinch + 0.01)
		assert_int(v.phase).is_equal(LassoSnareFx.Phase.HOLD if hit else LassoSnareFx.Phase.REEL)
		v._process(v._hold_max + 0.01)
		assert_int(v.phase).is_not_equal(LassoSnareFx.Phase.HOLD)
