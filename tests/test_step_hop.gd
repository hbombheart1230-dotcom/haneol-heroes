extends GdUnitTestSuite
## 메뚜기 걷기 통통 (StepHop, 12-28): 그림만 뜨고 자리·빠르기는 그대로, 몸 키의 1/8 아래, 진짜 뛰기보다 훨씬 낮게.

const HOPPER := preload("res://data/enemies/cc2_hopper_a.tres")


func test_arc_rests_on_ground_then_rises() -> void:
	assert_float(StepHop.arc(0.0)).is_equal(0.0)
	assert_float(StepHop.arc(StepHop.GROUND)).is_equal(0.0)
	assert_float(StepHop.arc(1.0)).is_equal(0.0)
	assert_float(StepHop.arc((1.0 + StepHop.GROUND) * 0.5)).is_equal_approx(1.0, 0.001)


## 멈추면 뜬 박을 마저 내려와 땅에 서 있는다.
func test_stop_lands_and_stays() -> void:
	var u := 0.6
	var top := StepHop.arc(u)
	for i in 30:
		var v := StepHop.next(u, 1.0 / 60.0, 0.32, false)
		assert_float(absf(StepHop.arc(v) - StepHop.arc(u))).is_less(0.35)  # 툭 떨어지지 않는다
		u = v
	assert_float(top).is_greater(0.5)
	assert_float(u).is_equal(0.0)


func test_low_and_far_below_real_hop() -> void:
	var sheet := HOPPER.sprite_sheet
	var body := float(sheet.cell_size(0)) * HOPPER.sprite_scale * HOPPER.art_scale * 0.7
	assert_float(HOPPER.step_hop_px).is_greater(0.0)
	assert_float(HOPPER.step_hop_px).is_less(body / 8.0)
	assert_float(HOPPER.step_hop_px).is_less(HOPPER.behaviour.hop_height * 0.25)


## 그림만 뜬다: 걷는 갱신에서 그림은 오르내리고 몸 자리와 빠르기는 그대로. 넘어짐·날아감이면 바로 땅.
func test_only_the_picture_moves() -> void:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = HOPPER
	add_child(e)
	e.set_physics_process(false)
	var at := e.global_position
	e.velocity = Vector2(150, 0)
	var hi := 0.0
	for i in 40:
		StepHop.tick(e, 1.0 / 60.0, true, false)
		hi = maxf(hi, StepHop.lift(e))
	assert_float(hi).is_between(HOPPER.step_hop_px * 0.9, HOPPER.step_hop_px)
	assert_vector(e.global_position).is_equal(at)
	assert_vector(e.velocity).is_equal(Vector2(150, 0))
	StepHop.tick(e, 1.0 / 60.0, true, true)
	assert_float(StepHop.lift(e)).is_equal(0.0)
