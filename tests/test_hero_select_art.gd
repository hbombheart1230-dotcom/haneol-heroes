extends GdUnitTestSuite
## 영웅 고르기 '고른 뒤 그림'(select_art): 네 영웅 모두 있고, 서 있는 카드와 같은 크기라 바뀌어도 발끝·크기가 튀지 않는다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func test_every_hero_has_select_art_same_size_as_card() -> void:
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_object(h.select_art).override_failure_message("%s select_art 없음" % id).is_not_null()
		assert_vector(h.select_art.get_size()).override_failure_message("%s 크기 다름" % id).is_equal(h.card_art.get_size())


func test_select_art_feet_on_bottom_row() -> void:
	for id in HEROES:  # 발끝 줄이 서 있는 카드와 1px 안 (고르면 발이 튀지 않게, 메인 2026-12-04)
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_int(absi(_feet_row(h.select_art.get_image()) - _feet_row(h.card_art.get_image()))).override_failure_message("%s 발끝이 카드와 다름" % id).is_less_equal(1)


func _feet_row(img: Image) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				return y
	return -1
