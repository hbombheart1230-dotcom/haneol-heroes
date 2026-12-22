extends GdUnitTestSuite
## 뇌진격 흔들림 한 번 (12-22 사용자 '3타 뇌진격 흔들림이 계속 크게'): 한 번 내리찍기에 한 번, 더하지 않고 값까지만. 패(타 +1·여진)를 모아도 안 늘어남.


func _fb() -> Feedback:
	var fb := Feedback.new()
	fb.sfx_enabled = false
	add_child(auto_free(fb))
	return fb


func _quake() -> QuakeSkill:
	return ((load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.tap as QuakeSkill).duplicate() as QuakeSkill


func test_shake_to_never_adds() -> void:
	var fb := _fb()
	Feedback.shake_to(0.5)
	assert_float(fb.trauma).is_equal(0.5)
	Feedback.shake_to(0.5)
	assert_float(fb.trauma).is_equal(0.5)
	Feedback.shake_to(0.2)
	assert_float(fb.trauma).is_equal(0.5)


## 최대 약 7px, 0.2초쯤에 끝.
func test_peak_and_length() -> void:
	var fb := _fb()
	var q := _quake()
	assert_float(q.shake_once).is_greater(0.0)
	assert_float(pow(q.shake_once, Feedback.feel_data().shake_exponent) * fb.max_shake).is_between(4.0, 7.5)
	assert_float(q.shake_once / fb.shake_decay).is_less_equal(0.21)


## 뒤 박자(타 +1 패 포함)·맞은 적마다·칼 박힘은 흔들지 않는다.
func test_other_sources_are_silent() -> void:
	var fb := _fb()
	var q := _quake()
	var ctx := SkillContext.new()
	ctx.skill = q
	for i in 5:
		q._ring(ctx, Vector2.ZERO, 1.0, 0.35)
	SkillStageFx.on_hit(q.vfx_hit, Vector2.ZERO, Vector2.RIGHT, 500, 9, &"", true)
	assert_float(fb.trauma).is_equal(0.0)
	assert_vector(fb._kick).is_equal(Vector2.ZERO)
	q.shake_once = 0.0  # 끄면 예전처럼 쌓인다
	q._ring(ctx, Vector2.ZERO, 1.0, 0.35)
	assert_float(fb.trauma).is_greater(0.4)


## 다른 기술은 그대로 (기본 0).
func test_off_by_default() -> void:
	assert_float(SkillDef.new().shake_once).is_equal(0.0)
	assert_float((load("res://data/heroes/sejong.tres") as HeroData).kit.tap.shake_once).is_equal(0.0)


## 순신 해룡참·사임당 풀벌레 (시안 12-22): 처음 닿을 때 한 번, 같은 발동의 둘째 닿음은 안 흔들고, 멈칫·소리 값은 그대로.
func test_contact_finishers_shake_once() -> void:
	for id in ["yi_sun_sin", "shin_saimdang"]:
		var hero := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_bool(hero.kit.tap.shake_on_contact).override_failure_message(id).is_true()
		var fb := _fb()
		var p := Player.new()
		var e := Enemy.new()
		var ctx := SkillContext.new()
		ctx.skill = hero.kit.tap
		ctx.player = p
		ctx.hit_stop_enabled = false
		ctx.finisher_bite = FinisherBite.for_hero(hero)
		FinisherBite.on_contact(ctx, e)
		assert_float(fb.trauma).override_failure_message(id).is_equal_approx(hero.kit.tap.shake_once, 0.001)
		fb.trauma = 0.0
		FinisherBite.on_contact(ctx, e)
		assert_float(fb.trauma).is_equal(0.0)
		p.free()
		e.free()
		fb.free()


## 사용자가 고른 4타 흔들림 (12-23): 순신 중간 (약 10px), 사임당 줄임 (약 7px).
func test_finisher_shake_is_what_the_user_chose() -> void:
	var fb := _fb()
	for c: Array in [["yi_sun_sin", 0.66, 9.0, 12.0], ["shin_saimdang", 0.5, 4.0, 7.5]]:
		var s := (load("res://data/heroes/%s.tres" % c[0]) as HeroData).kit.tap.shake_once
		assert_float(s).override_failure_message(c[0]).is_equal_approx(c[1], 0.001)
		assert_float(pow(s, Feedback.feel_data().shake_exponent) * fb.max_shake).override_failure_message(c[0]).is_between(c[2], c[3])


## 땅 갈라짐: 획은 예전(5~9)보다 적고 0.5초 안에 사라지며, 갈래 끝은 모두 맞는 원 끝 둘레(0.88~1.02배)에 모인다.
func test_cracks_end_at_the_hit_circle() -> void:
	var d := _quake().earth
	assert_float(d.draw + d.hold + d.dry).is_less_equal(0.5)
	for stage in 5:
		assert_int(d.branches_by_stage[stage]).is_less(EarthCrackData.new().branches_by_stage[stage])
		for s in 6:
			for p: Dictionary in QuakeEarthFx.plan(d, stage, 200.0, s):
				if float(p["at"]) > 0.0:
					continue  # 곁가지
				var pts: PackedVector2Array = p["pts"]
				assert_float(pts[pts.size() - 1].length()).is_between(150.0, 204.0)
