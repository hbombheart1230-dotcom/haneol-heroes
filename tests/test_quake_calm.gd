extends GdUnitTestSuite
## 뇌진격 흔들림 한 번 (12-22 사용자 '3타 뇌진격 흔들림이 계속 크게'): 한 번 내리찍기에 한 번, 더하지 않고 값까지만. 패(타 +1·여진)를 모아도 안 늘어남.


func _fb() -> Feedback:
	var fb := Feedback.new()
	fb.sfx_enabled = false
	add_child(fb)
	auto_free(fb)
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
	for id in ["yi_sun_sin", "sejong", "shin_saimdang"]:
		assert_float((load("res://data/heroes/%s.tres" % id) as HeroData).kit.tap.shake_once).override_failure_message(id).is_equal(0.0)
