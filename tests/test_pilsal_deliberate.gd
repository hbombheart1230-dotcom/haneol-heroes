extends GdUnitTestSuite
## 알고 하는 필살 답 (12-22 사용자 "그냥 뚜까패다보면 얻어걸림"): 답 물체는 대장에게서 멀리, 곁에 서서 친 것만, 여럿을 한꺼번에 세우지 않는다.

const DIR := "res://data/combat/pilsal_answer/"
const FAR := ["kurushima_hook", "murongxi_seals", "soda_keg"]
## 대장에게 붙어 패는 손이 서는 거리: 가장 큰 대장 몸(구루시마 111) + 칼이 가장 긴 사임당 230의 절반.
const HUG := 226.0


func _d(id: String) -> PilsalAnswerData:
	return load(DIR + id + ".tres") as PilsalAnswerData


func test_hugging_the_boss_is_never_close_enough() -> void:
	for id in FAR:
		var d := _d(id)
		assert_float(d.near_px).override_failure_message(id).is_greater(0.0)
		assert_float(d.break_seconds).override_failure_message(id).is_greater(0.0)
		assert_bool(d.stand_still).override_failure_message(id).is_true()
		var far := d.min_boss_px * 0.95 if d.min_boss_px > 0.0 else 111.0 + d.hook_gap
		var hug := HUG if id == "kurushima_hook" else 72.0 + 115.0
		assert_float(far - hug).override_failure_message(id).is_greater_equal(d.near_px)


func test_only_one_thing_to_break_at_a_time() -> void:
	for id in FAR:
		var d := _d(id)
		assert_bool(d.count == 1 or d.one_by_one).override_failure_message(id).is_true()
		assert_int(d.count).override_failure_message(id).is_less_equal(2)  # 사용자 (와키): "3개나 꺽어야니"


func _space(boss: Vector2) -> PilsalPushPlan.Space:
	var s := PilsalPushPlan.Space.new()
	s.boss = boss
	s.boss_r = 60.0
	return s


func test_far_spot_keeps_away_from_boss_and_rocks() -> void:
	var s := _space(Vector2.ZERO)
	var at := PilsalFarSpot.pick(Vector2(0, 120), Vector2.DOWN, 420.0, 320.0, Rect2(), s)
	assert_vector(at).is_equal_approx(Vector2(0, 540), Vector2(0.1, 0.1))
	var back := PilsalFarSpot.pick(Vector2(0, 120), Vector2.UP, 200.0, 320.0, Rect2(), s)  # 대장 쪽을 바라면 돌아서라도 멀리
	assert_float(back.length()).is_greater_equal(320.0)
	s.rocks = PackedVector3Array([Vector3(0, 500, 60)])
	var by := PilsalFarSpot.pick(Vector2(0, 120), Vector2.DOWN, 420.0, 320.0, Rect2(), s)
	assert_float(by.distance_to(Vector2(0, 500))).is_greater(80.0)


## 곧장 걸어갈 수 있는 자리를 먼저 고른다 (항아리·전장 밖을 가로지르지 않게).
func test_far_spot_has_a_clear_walk() -> void:
	var s := _space(Vector2.ZERO)
	s.rocks = PackedVector3Array([Vector3(0, 330, 40)])  # 영웅과 곧은 자리 사이에 항아리
	var hero := Vector2(0, 120)
	assert_bool(PilsalFarSpot.clear_walk(hero, Vector2(0, 540), s)).is_false()
	var at := PilsalFarSpot.pick(hero, Vector2.DOWN, 420.0, 360.0, Rect2(), s, hero)
	assert_bool(at.is_finite()).is_true()
	assert_bool(PilsalFarSpot.clear_walk(hero, at, s)).is_true()


## 거인 몸 그림 뒤에는 놓지 않는다 (소다 12-22 영상: 영웅이 위쪽이면 통이 몸 뒤에 묻힘).
func test_far_spot_is_never_behind_the_giant() -> void:
	var s := _space(Vector2.ZERO)
	var px := (load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData).look_size
	var box := PilsalPushPlan.GIANT_BOX
	s.hide = Rect2(-px * box.x, -px * box.y, px * box.x * 2.0, px * box.y)
	for i in 16:
		var hero := Vector2.from_angle(TAU * i / 16.0) * 190.0
		var at := PilsalFarSpot.pick(hero, hero, 420.0, 360.0, Rect2(), s, hero)
		assert_bool(at.is_finite()).override_failure_message("%d" % i).is_true()
		assert_bool(s.hidden(at)).override_failure_message("%d %s" % [i, at]).is_false()


## 화면에 다 안 들어가면 화면 조건만 푼다, 걸을 곳이 없으면 없음.
func test_far_spot_falls_back_past_the_view() -> void:
	var s := _space(Vector2.ZERO)
	var at := PilsalFarSpot.pick(Vector2(0, 120), Vector2.DOWN, 420.0, 320.0, Rect2(-20, -20, 40, 40), s)
	assert_bool(at.is_finite()).is_true()
	s.area = PackedVector2Array([Vector2(-50, -50), Vector2(50, -50), Vector2(50, 50), Vector2(-50, 50)])
	assert_bool(PilsalFarSpot.pick(Vector2.ZERO, Vector2.DOWN, 420.0, 320.0, Rect2(), s).is_finite()).is_false()


func test_close_enough() -> void:
	var d := _d("murongxi_seals")
	var w: Node2D = auto_free(Node2D.new())
	var p: Node2D = auto_free(Node2D.new())
	p.position = Vector2(d.near_px - 1.0, 0)
	assert_bool(PilsalChainGauge.close_enough(d, w, p)).is_true()
	p.position = Vector2(d.near_px + 1.0, 0)
	assert_bool(PilsalChainGauge.close_enough(d, w, p)).is_false()
	assert_bool(PilsalChainGauge.close_enough(PilsalAnswerData.new(), w, p)).is_true()  # 규칙 없는 답은 그대로


## 창 안에서 대장이 쓰러지면 남은 답이 걷힌다: 둘째 도장이 시체 곁에 솟지 않는다 (12-22 검토).
func test_dead_boss_leaves_nothing_behind() -> void:
	var b := auto_free(load("res://scenes/enemy.tscn").instantiate()) as Enemy
	b.data = load("res://data/enemies/yodong_murongxi.tres")
	add_child(b)
	b.set_physics_process(false)
	b.set_meta(BossPilsalAnswer.UNTIL, EnemyAttack.now_sec() + 5.0)
	b.set_meta(BossPilsalAnswer.TARGETS, [])
	b.set_meta(BossPilsalAnswer.STAND, true)
	b.set_meta(PilsalSequence.MORE, 1)
	b.health.current = 0
	BossPilsalAnswer.tick(b)
	assert_bool(BossPilsalAnswer.answering(b)).is_false()
	assert_int(PilsalSequence.more(b)).is_equal(0)
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).is_false()


## 다른 대장 답은 그대로: 새 규칙 칸이 모두 꺼져 있다.
func test_other_answers_untouched() -> void:
	for id in ["waki_banners", "oshiwake_fire_arrow", "shimazu_counter"]:
		var d := _d(id)
		assert_float(d.near_px).override_failure_message(id).is_equal(0.0)
		assert_float(d.min_boss_px).override_failure_message(id).is_equal(0.0)
		assert_bool(d.one_by_one).override_failure_message(id).is_false()
		assert_bool(d.stand_still).override_failure_message(id).is_false()
