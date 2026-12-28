extends GdUnitTestSuite
## 중장의 치는 순간이 정말 제 그림으로 이어지는지 (12-25 검토: 열쇠만 보던 시험은 이어 주는 길이 끊겨도 통과했다).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BLADES := ["waegun_elite", "my_vice_admiral", "noryang_lantern", "tsushima_ronin", "fg_rider", "cc_mantis", "cc2_mantis", "mk_mantis_chief"]
const SPINS := ["waegun_elite", "cc_mantis", "tsushima_ronin"]

var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	var fb := auto_free(Feedback.new()) as Feedback
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb


func after_test() -> void:
	Feedback.instance = _was
	EnemyAttack.active_windups = 0


func _enemy(id: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.attack.aim_dir = Vector2.DOWN
	return e


func _cuts() -> Array[BladeCutFx]:
	var out: Array[BladeCutFx] = []
	for n in Feedback.instance.fx.get_children():
		if n is BladeCutFx and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _cone(deg: float) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.CONE
	a.radius = 200.0
	a.angle_degrees = deg
	return a


func test_every_blade_captain_draws_its_own_cut() -> void:
	for id: String in BLADES:
		var e := _enemy(id)
		var before := _cuts().size()
		assert_bool(BossHitFx.strike(e, _cone(110.0), e.data.attack_fx)).override_failure_message(id).is_true()
		var want := BossHitFx.blade(e.data.attack_fx, e.data.id, 110.0)
		assert_int(_cuts().size() - before).override_failure_message(id).is_equal(want.lines)  # 쌍낫 둘, 발톱 셋
		assert_object(_cuts()[-1].source).is_same(want)


## 한 바퀴 도는 베기는 어느 순간에도 온 고리가 아니다 (200도까지) — 꼬리가 먼저 마르고 안에서 감겨 나온다.
func test_full_spins_never_close_into_a_ring() -> void:
	for id: String in SPINS:
		var e := _enemy(id)
		var c := BossHitFx.blade(e.data.attack_fx, e.data.id, 360.0)
		assert_object(c).override_failure_message(id).is_not_same(BossHitFx.blade(e.data.attack_fx, e.data.id, 110.0))
		assert_float(c.span * 360.0).is_less_equal(200.0)  # 가는 획은 300도여도 고리로 보였다 (12-25 화면)
		assert_float(c.hold).is_less(0.0)
		assert_float(c.spiral).is_greater(0.2)
		assert_int(c.lines).is_equal(1)
		assert_bool(BossHitFx.strike(e, _cone(360.0), e.data.attack_fx)).is_true()
		assert_object(_cuts()[-1].source).is_same(c)


## 뽑기에 한 바퀴 베기를 새로 넣으면 도는 획도 같이 있어야 한다.
func test_captains_with_a_drawn_spin_have_a_spin_cut() -> void:
	for id: String in BLADES:
		var path := "res://data/enemies/draw/%s_pool.tres" % id
		if not FileAccess.file_exists(path):
			continue
		var spins := FileAccess.get_file_as_string(path).contains("spin.tres")
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		if spins:
			assert_float(BossHitFx.blade(d.attack_fx, d.id, 360.0).span).override_failure_message(id).is_less(1.0)


## 같은 이름의 기술을 적마다 따로 거는 길 ("이름@적")도 정말 그린다.
func test_named_hits_reach_the_screen() -> void:
	for id: String in ["jurchen_elite", "fg_driver", "tsushima_sand", "cc2_toad", "waegun_drummer"]:
		var e := _enemy(id)
		var n := 0
		for p: EnemyAttackData in (e.data.patterns if not e.data.patterns.is_empty() else [e.data.attack]):
			var h := BossHitFx.found(e.data.attack_fx, "%s@%s" % [BossElementFx.move_id(p), id])
			if h == null:
				h = BossHitFx.found(e.data.attack_fx, BossElementFx.move_id(p))
			if h is BossHitData:
				assert_bool(BossHitFx.strike(e, p, e.data.attack_fx)).override_failure_message("%s %s" % [id, p.move_name]).is_true()
				n += 1
		assert_int(n).override_failure_message(id).is_greater(0)
