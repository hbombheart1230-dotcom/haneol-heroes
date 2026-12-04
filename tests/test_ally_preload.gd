extends GdUnitTestSuite
## 같이 싸우기 영웅이 2D로 그려지면 준비될 때 시트 전체를 미리 읽는다 (누르는 틀에 읽으면 끊김, Codex 15.1). 3D면 잔상 한 장만.


func test_heroes_with_models_are_3d_and_unknown_ones_are_2d() -> void:
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	assert_bool(HomeSummonButton._ally_is_3d(yi)).is_equal(Live3DSwitch.enabled())
	var fake := yi.duplicate() as HeroData
	fake.id = &"no_such_hero_3d"
	assert_bool(HomeSummonButton._ally_is_3d(fake)).is_false()
