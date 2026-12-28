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
		assert_int(PickFirstDraw.card_pictures(hero).size()).is_greater(0)
		for u in PickFirstDraw.special_cards(hero):
			assert_bool(FormPairArt.special(u)).is_true()


func test_run_adds_a_hidden_view_and_frees_it() -> void:
	var host := Node.new()
	add_child(host)
	var hero := load(HEROES[0]) as HeroData
	PickFirstDraw.run(host, hero)
	assert_int(host.get_child_count()).is_equal(1)
	assert_bool(host.get_child(0) is SubViewport).is_true()
	host.free()
