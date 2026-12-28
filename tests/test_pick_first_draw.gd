extends GdUnitTestSuite
## PickFirstDraw: 영웅의 패 그림·변형 목록을 모으고, 없는 영웅에는 아무것도 만들지 않는다.

const HEROES := ["res://data/heroes/yi_sun_sin.tres", "res://data/heroes/gwanggaeto.tres", "res://data/heroes/sejong.tres", "res://data/heroes/shin_saimdang.tres"]


func test_null_hero_collects_nothing() -> void:
	assert_array(PickFirstDraw.card_pictures(null)).is_empty()
	assert_array(PickFirstDraw.special_cards(null)).is_empty()


func test_every_hero_has_card_pictures_and_special_cards_are_special() -> void:
	for path: String in HEROES:
		var hero := load(path) as HeroData
		assert_object(hero).is_not_null()
		var pics := PickFirstDraw.card_pictures(hero)
		assert_int(pics.size()).is_greater(0)
		for u in PickFirstDraw.special_cards(hero):
			assert_bool(FormPairArt.special(u)).is_true()
			if FormPairUiData.get_default().art.has(u.id):  # 제 그림은 한 틀 몇 장씩 먼저 그린다
				assert_bool(pics.has(FormPairUiData.get_default().art[u.id])).override_failure_message(String(u.id)).is_true()


func test_run_adds_a_hidden_view_and_frees_it() -> void:
	var host := Node.new()
	add_child(host)
	var hero := load(HEROES[0]) as HeroData
	PickFirstDraw.run(host, hero)
	assert_int(host.get_child_count()).is_equal(1)
	assert_bool(host.get_child(0) is SubViewport).is_true()
	host.free()


func test_grid_and_card_stay_inside_the_hidden_view() -> void:
	var half := float(FxWarmup.SIZE_PX) * 0.5
	var last := PickFirstDraw.GRID_FROM + Vector2(PickFirstDraw.GRID_COLS - 1, PickFirstDraw.GRID_COLS - 1) * PickFirstDraw.GRID_STEP + Vector2(4, 4)
	assert_float(absf(PickFirstDraw.GRID_FROM.x)).is_less_equal(half)
	assert_float(last.x).is_less_equal(half)
	assert_float(last.y).is_less_equal(half)
	assert_float(PickFirstDraw.CARD.position.x).is_greater_equal(-half)
	assert_float(PickFirstDraw.CARD.end.x).is_less_equal(half)
