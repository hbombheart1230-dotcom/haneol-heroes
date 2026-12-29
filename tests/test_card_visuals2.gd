extends GdUnitTestSuite
## 강화 패 그림 2차 (#229 ②): 판정·수치 그대로, 그림만.
##  - 파도격 긴 물길·벽력돌파 넓은 벼락: 띠 폭 = 판정 폭 + 적 몸 둘 (예전 고정 130·150)
##  - 사방 검기: 작은 물결 날 그림 (판정 원 안)

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func test_band_width_follows_hit_width() -> void:
	assert_float((YI.kit.dash as PadoSkill).strip_edge_px).is_greater(0.0)


func test_radial_blades_have_art_inside_their_hit() -> void:
	var c := YI.kit.counter as CounterSlashSkill
	assert_object(c.blade_art).is_not_null()
	assert_str(c.blade_art.resource_path).ends_with("wave_band.png")  # 29의 물결 붓 한 띠 (한 붓, 12-27). 물마루 덩이 그림 금지 (12-22)
	assert_float(c.blade_art_size.x).is_greater_equal(c.blade_art_size.y * 6.0)  # 덩어리로 안 보이게 길쭉하게 (37: 굵기 상한 대신 비율, 길이도 같이 늘었다)
	assert_float(c.blade_art_size.y * 0.5 * 1.3).is_less_equal(12.0 * 1.3 + 22.0)  # 판정 원 + 적 몸 안
