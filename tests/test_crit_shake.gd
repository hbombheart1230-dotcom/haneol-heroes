extends GdUnitTestSuite
## 크리티컬(큰 금빛 숫자) 화면 흔들림 (40, 사용자 "크리티컬 카메라 흔들림이 너무 심하다"): 작게, 한 번에 여럿을 맞혀도 쌓이지 않게.

const MAX_PX := 5.0  # 한 틀에 몇이 맞든 화면이 움직이는 끝 (밀림 + 떨림, 영웅 크기에 견줘 작은 툭)


func _fb() -> Feedback:
	var fb := Feedback.new()
	fb.sfx_enabled = false
	add_child(auto_free(fb))
	return fb


## 밀림 + 떨림의 최대 이동(px).
func _peak(fb: Feedback) -> float:
	return fb._kick.length() + pow(fb.trauma, fb.feel.shake_exponent) * fb.max_shake


func _skill_hits(fb: Feedback, n: int, damage: int) -> float:
	fb.trauma = 0.0
	fb._kick = Vector2.ZERO
	for i in n:
		SkillStageFx.on_hit(null, Vector2.ZERO, Vector2.RIGHT, damage, 1)
	return _peak(fb)


func _heavy(fb: Feedback, n: int = 1) -> float:
	fb.trauma = 0.0
	fb._kick = Vector2.ZERO
	for i in n:
		RangedFeel.heavy(null, Vector2.RIGHT)
	return _peak(fb)


## 연속 타격의 한 틱이 n명을 함께 맞힘 (광개토 벼락 길 등).
func _ticks(fb: Feedback, n: int) -> float:
	fb.trauma = 0.0
	fb._kick = Vector2.ZERO
	var ctx := SkillContext.new()
	ctx.player = auto_free(Player.new())
	ctx.origin = Vector2.ZERO
	for i in n:
		var en: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
		add_child(en)
		en.global_position = Vector2(100, 0)
		SkillMultiHit.tick(ctx, en)
	return _peak(fb)


## 내리꽂힌 n명이 함께 땅에 닿음 (광개토 띄워서 패기).
func _slams(fb: Feedback, n: int) -> float:
	fb.trauma = 0.0
	fb._kick = Vector2.ZERO
	for i in n:
		var en: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
		add_child(en)
		en.global_position = Vector2(100 + 40 * i, 0)
		auto_free(AirSlamFx.on_land(en))
	return _peak(fb)


func test_slam_landing_does_not_stack() -> void:
	var fb := _fb()
	var one := _slams(fb, 1)
	var five := _slams(fb, 5)
	print("[slam-shake] 1명 %.2fpx, 5명 %.2fpx" % [one, five])
	assert_float(one).is_between(0.5, MAX_PX)
	assert_float(five).is_equal_approx(one, 0.01)


func test_crit_moves_the_screen_a_little() -> void:
	var fb := _fb()
	var got := {"heavy": _heavy(fb), "skill1": _skill_hits(fb, 1, 80), "skill5": _skill_hits(fb, 5, 80), "skill15": _skill_hits(fb, 15, 80),
		"heavy5": _heavy(fb, 5), "tick1": _ticks(fb, 1), "tick15": _ticks(fb, 15)}
	print("[crit-shake] ", got)
	for k: String in got:
		assert_float(got[k]).override_failure_message("%s %.1fpx" % [k, got[k]]).is_between(0.5, MAX_PX)
	assert_float(got["skill15"]).is_equal_approx(got["skill5"], 0.01)  # 적 수만큼 쌓이지 않음
	assert_float(got["heavy5"]).is_equal_approx(got["heavy"], 0.01)  # 여러 발이 함께 맞아도 한 발 몫
	assert_float(got["tick15"]).is_equal_approx(got["tick1"], 0.01)


## 이미 더 크게 밀린 화면(정예 처치 등)은 크리티컬이 줄이지도 키우지도 않는다.
func test_crit_keeps_a_bigger_push() -> void:
	var fb := _fb()
	fb.kick(Vector2.RIGHT, 12.0)
	SkillStageFx.on_hit(null, Vector2.ZERO, Vector2.RIGHT, 80, 1)
	assert_float(fb._kick.length()).is_equal_approx(12.0, 0.01)
