extends GdUnitTestSuite
## 이야기 장면 그림은 이야기 화면에서 처음 쓸 때 읽는다 (IntroSlide.image_path): 영웅 자료를 읽어도 네 영웅 이야기 그림이 오르지 않게. 끊김 12-04.


## 이야기 자료는 그림을 바로 물지 않는다 (물면 영웅 자료를 읽을 때 다 올라간다).
func test_story_files_hold_paths_not_textures() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/intro"):
		if not f.ends_with(".tres"):
			continue
		var text := FileAccess.get_file_as_string("res://data/intro/" + f)
		assert_bool(text.contains('type="Texture2D"')).override_failure_message(f).is_false()
		var d := load("res://data/intro/" + f) as IntroData
		for s in d.slides:
			assert_str(s.image_path).override_failure_message(f).is_not_empty()
			assert_bool(ResourceLoader.exists(s.image_path)).override_failure_message(s.image_path).is_true()
		n += 1
	assert_int(n).is_greater_equal(5)


## image는 처음 부를 때 경로에서 읽고, 옛 자료처럼 바로 넣은 그림도 그대로.
func test_image_loads_from_path_on_first_use() -> void:
	var s := IntroSlide.new()
	s.image_path = "res://assets/intro/yi_sun_sin/s1.png"
	assert_object(s.image).is_not_null()
	assert_object(s.image).is_same(load(s.image_path))
	var t := IntroSlide.new()
	var tex := PlaceholderTexture2D.new()
	t.image = tex
	assert_object(t.image).is_same(tex)
	assert_object(IntroSlide.new().image).is_null()
