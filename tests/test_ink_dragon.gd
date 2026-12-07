extends GdUnitTestSuite
## 해룡참 먹 용 (사용자 12-08 "평타랑 비슷하고 비루하다"): 칼끝에서 솟은 바다 용이 부채를 휘감고 지나가고, 지나간 자리 적이 맞는다.
## 판정(부채 안 적)·피해 그대로, 맞는 차례만 용 머리가 지나가는 각도 순.

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _haeryong() -> HaeryongSkill:
	return YI.kit.tap as HaeryongSkill


func test_dragon_is_on_in_data_with_brush_art() -> void:
	var s := _haeryong()
	assert_object(s.dragon).is_not_null()
	assert_object(s.dragon.head_tex).is_not_null()
	assert_object(s.dragon.body_tex).is_not_null()
	assert_float(s.dragon.sweep_time).is_greater(0.0)
	assert_object(s.fan).is_not_null()  # 판정 부채(각도·닿는 끝)는 그대로 부채 데이터


func test_pass_time_follows_the_sweep_side() -> void:
	var d := _haeryong().dragon
	var half := deg_to_rad(75.0)
	# 오른쪽을 볼 때: 아래 끝(+각)에서 시작해 위 끝(-각)에서 끝난다 (영웅 아래로 가라앉아 끝나지 않게)
	assert_float(InkDragonFx.pass_time(d, Vector2.RIGHT, half, half)).is_equal_approx(0.0, 0.001)
	assert_float(InkDragonFx.pass_time(d, Vector2.RIGHT, half, 0.0)).is_equal_approx(d.sweep_time * 0.5, 0.001)
	assert_float(InkDragonFx.pass_time(d, Vector2.RIGHT, half, -half)).is_equal_approx(d.sweep_time, 0.001)
	# 왼쪽을 볼 때도 위 끝에서 끝난다 (왼쪽에선 위 끝 = +각)
	assert_float(InkDragonFx.pass_time(d, Vector2.LEFT, half, half)).is_equal_approx(d.sweep_time, 0.001)
	# 부채 밖 여유각은 양 끝에 붙는다
	assert_float(InkDragonFx.pass_time(d, Vector2.RIGHT, half, -half - 0.15)).is_equal_approx(d.sweep_time, 0.001)


func test_path_rises_from_blade_then_leaves_forward() -> void:
	var fx := InkDragonFx.new()
	fx.data = _haeryong().dragon
	fx.reach = 220.0
	var r := fx.reach * fx.data.radius_k
	assert_float(fx.point(0.0).length()).is_less(r * 0.6)  # 칼끝 가까이서 솟음
	assert_float(fx.point(0.5).length()).is_between(r - fx.data.wobble_px - 1.0, r + fx.data.wobble_px + 1.0)
	assert_float(fx.point(1.0 + fx.data.body_len).length()).is_greater(r)  # 끝에서 앞(적 쪽)으로 나감
	assert_float(fx.point(0.5).length()).is_less(fx.reach)  # 그림이 판정 끝 안
	fx.free()


func test_life_covers_sweep_tail_and_fade() -> void:
	var fx := InkDragonFx.new()
	fx.data = _haeryong().dragon
	assert_float(fx.life()).is_greater(fx.data.sweep_time)
	assert_float(fx.life()).is_less(1.0)  # 4타 박자 안에서 끝난다
	fx.free()
