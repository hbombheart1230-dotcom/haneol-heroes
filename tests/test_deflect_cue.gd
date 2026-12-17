extends GdUnitTestSuite
## 튕겨내기 보이게 (사용자 2026-12-07 '추천대로' A + C + 가장자리, DeflectCue): 데이터 값, 화면 가장자리 자리, 처음 한 번 글, 긴 글이 안 잘림.


func after_test() -> void:
	ArrowDeflect.reset()


func test_values_are_data_and_not_red() -> void:
	var d := ArrowDeflect.get_default()
	assert_object(d.cue_vfx).is_not_null()
	assert_float(d.cue_stop).is_greater(0.0)
	assert_float(d.cue_stop).is_less_equal(0.1)
	assert_object(d.hit_big_vfx).is_not_null()
	assert_float(d.hit_stop).is_greater(0.0)
	assert_str(d.first_label).is_equal("받아치기!")
	assert_int(d.label_times).is_equal(3)  # 판마다 처음 세 번 (12-09 '티 확 나게')
	assert_float(d.edge_time).is_greater(0.0)
	for c in [d.edge_color, d.color]:  # 빨강은 적 예고에만, 금빛은 무력화·기꺾만 (12-17): 쇠빛 흰색
		assert_float((c as Color).g).is_greater(0.6)
		assert_bool((c as Color).b >= (c as Color).r).override_failure_message("금빛 아님").is_true()


## 가장자리 자리: 화면 안이면 없음, 밖이면 그 방향 가장자리 안쪽 margin.
func test_edge_point() -> void:
	var c := Vector2(100, 100)
	var half := Vector2(165, 293)
	assert_object(DeflectCue.edge_point(c, half, Vector2(150, 200), 40.0)).is_null()
	var right: Vector2 = DeflectCue.edge_point(c, half, Vector2(600, 100), 40.0)
	assert_float(right.x).is_equal_approx(100 + 165 - 40, 0.01)
	assert_float(right.y).is_equal_approx(100, 0.01)
	var up: Vector2 = DeflectCue.edge_point(c, half, Vector2(100, -900), 40.0)
	assert_float(up.y).is_equal_approx(100 - 293 + 40, 0.01)
	var diag: Vector2 = DeflectCue.edge_point(c, half, Vector2(1100, 1100), 40.0)  # 대각선: 먼저 닿는 변 (가로)
	assert_float(diag.x).is_equal_approx(100 + 165 - 40, 0.01)
	assert_float((diag - c).normalized().dot(Vector2.ONE.normalized())).is_greater(0.999)


## 처음 한 번 글: 판마다 한 번 (reset이 지움). 영웅이 없으면 아무것도 안 함.
func test_label_once_per_run() -> void:
	var d := ArrowDeflect.get_default()
	ArrowDeflect.reset()
	DeflectCue.on_deflect(d, SkillContext.new(), Vector2.ZERO, Vector2.RIGHT)  # 영웅 없음: 그대로
	assert_bool(DeflectCue.label_shown).is_false()
	DeflectCue.label_shown = true
	DeflectCue.label_count = 3
	ArrowDeflect.reset()
	assert_bool(DeflectCue.label_shown).is_false()
	assert_int(DeflectCue.label_count).is_equal(0)


## 긴 글 (튕겨내기 64px)은 칸을 넓혀 끝 글자까지 그린다 (숫자 칸 160에서 '기'가 잘리던 것).
func test_long_label_not_clipped() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	fx.add_label(Vector2.ZERO, "튕겨내기", Color.WHITE, 64)
	var rec: Dictionary = fx._fx[fx._fx.size() - 1]
	var need := UiStyle.TITLE_FONT.get_string_size("튕겨내기", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	assert_float(float(rec["w"])).is_greater_equal(need)
	fx.add_label(Vector2.ZERO, "가", Color.WHITE, 20)
	assert_float(float(fx._fx[fx._fx.size() - 1]["w"])).is_equal(160.0)  # 짧은 글은 예전 칸


## 멈춤을 끈 쪽(시뮬·도우미 영웅 SkillContext.hit_stop_enabled false)은 튕길 때·맞을 때 멈추지 않는다 (검토).
func test_no_stop_when_hit_stop_disabled() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.hit_stop_enabled = false
	GameTime.reset()
	DeflectCue.on_deflect(ArrowDeflect.get_default(), ctx, Vector2.ZERO, Vector2.RIGHT)
	assert_bool(GameTime.is_stopped()).is_false()
	ctx.hit_stop_enabled = true
	DeflectCue.on_deflect(ArrowDeflect.get_default(), ctx, Vector2.ZERO, Vector2.RIGHT)
	assert_bool(GameTime.is_stopped()).is_true()
	GameTime.reset()
