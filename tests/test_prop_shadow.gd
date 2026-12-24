extends GdUnitTestSuite
## 소품 바닥 그림자 (PropShadow, 12-24): 그림자 영역 셈, 그림자 그림이 있는 것·없는 것, 굽는 스크립트와 같은 넓힘 값.


func test_rect_grows_sides_and_below_only() -> void:
	var r := PropShadow.rect_of(Rect2(100, 200, 80, 40))
	assert_float(r.position.x).is_equal_approx(100.0 - 80.0 * PropShadow.SIDE, 0.001)
	assert_float(r.position.y).is_equal_approx(200.0, 0.001)
	assert_float(r.size.x).is_equal_approx(80.0 * (1.0 + PropShadow.SIDE * 2.0), 0.001)
	assert_float(r.size.y).is_equal_approx(40.0 * (1.0 + PropShadow.BELOW), 0.001)


func test_standing_prop_has_shadow_with_matching_canvas() -> void:
	var tex := load("res://assets/props/tsushima/powder_keg.png") as Texture2D
	var s := PropShadow.of(tex)
	assert_object(s).is_not_null()
	# 절반 해상도, 소품 캔버스를 양옆 SIDE·아래 BELOW 넓힌 비율
	var want := Vector2(tex.get_width() * (1.0 + PropShadow.SIDE * 2.0), tex.get_height() * (1.0 + PropShadow.BELOW))
	assert_float(s.get_width() / float(s.get_height())).is_equal_approx(want.x / want.y, 0.03)


func test_lying_prop_and_other_art_have_no_shadow() -> void:
	assert_object(PropShadow.of(load("res://assets/props/hansan/rope.png") as Texture2D)).is_null()
	assert_object(PropShadow.of(load("res://assets/vfx/brush_splat.png") as Texture2D)).is_null()
	assert_object(PropShadow.of(null)).is_null()


func test_bake_script_uses_same_growth() -> void:
	var src := FileAccess.get_file_as_string("res://tools/art/prop_shadows.py")
	assert_bool(src.contains("SIDE, BELOW = %s, %s" % [PropShadow.SIDE, PropShadow.BELOW])).is_true()


func test_sprite_gets_shadow_child_under_its_feet() -> void:
	var host: Sprite2D = auto_free(Sprite2D.new())
	host.texture = load("res://assets/props/manchuria/gate_intact.png")
	host.centered = false
	host.offset = Vector2(-host.texture.get_width() * 0.5, -host.texture.get_height())
	PropShadow.fit_sprite(host)
	var sh := host.get_node(^"PropShadow") as Sprite2D
	assert_bool(sh.show_behind_parent).is_true()
	var w := float(host.texture.get_width())
	assert_float(sh.position.x).is_equal_approx(-w * 0.5 - w * PropShadow.SIDE, 0.01)
	assert_float(sh.texture.get_width() * sh.scale.x).is_equal_approx(w * (1.0 + PropShadow.SIDE * 2.0), 0.01)
	host.texture = load("res://assets/props/hansan/rope.png")
	PropShadow.fit_sprite(host)
	assert_bool(sh.visible).is_false()
