extends GdUnitTestSuite
## 부서지는 용 (32 아스트라 12-26): 맞는 자리 = 그려진 덩이가 덮는 자리.

func test_covered_only_inside_a_lump() -> void:
	var lumps: Array[Vector2] = [Vector2(0.0, 300.0), Vector2(deg_to_rad(90.0), 200.0)]
	var c := Vector2.ZERO
	assert_bool(HaeryongForms._covered(lumps, c, Vector2(250.0, 10.0), 20.0)).is_true()
	assert_bool(HaeryongForms._covered(lumps, c, Vector2(350.0, 0.0), 10.0)).is_false()  # 끝 밖
	assert_bool(HaeryongForms._covered(lumps, c, Vector2(250.0, 250.0), 10.0)).is_false()  # 덩이 사이
	assert_bool(HaeryongForms._covered(lumps, c, Vector2(0.0, 150.0), 10.0)).is_true()
