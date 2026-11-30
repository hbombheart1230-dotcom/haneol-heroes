extends GdUnitTestSuite
## 영웅 고르기 '고른 뒤 그림'(select_art): 네 영웅 모두 있고, 서 있는 카드와 같은 크기라 바뀌어도 발끝·크기가 튀지 않는다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func test_every_hero_has_select_art_same_size_as_card() -> void:
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_object(h.select_art).override_failure_message("%s select_art 없음" % id).is_not_null()
		assert_vector(h.select_art.get_size()).override_failure_message("%s 크기 다름" % id).is_equal(h.card_art.get_size())


func test_select_art_feet_on_bottom_row() -> void:
	for id in HEROES:
		var img := (load("res://data/heroes/%s.tres" % id) as HeroData).select_art.get_image()
		var y := img.get_height() - 1
		var solid := 0
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				solid += 1
		assert_int(solid).override_failure_message("%s 맨 아래 줄이 비었음 (발끝이 떠 있음)" % id).is_greater(0)
