extends GdUnitTestSuite
## 폴드를 도중에 접고 펴도 제자리 (12-29): 멈춘 동안의 카메라, 열려 있던 패의 높이.

const COVER := Vector2i(1080, 2520)
const INNER := Vector2i(1968, 2184)

var _size: Vector2i


func before_test() -> void:
	_size = get_tree().root.size


func after_test() -> void:
	get_tree().paused = false
	get_tree().root.size = _size


func test_camera_stays_on_the_hero_when_folded_while_paused() -> void:
	var root := get_tree().root
	root.size = COVER
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var cam := Camera2D.new()
	cam.position = Vector2(300, -200)
	world.add_child(cam)
	cam.make_current()
	FoldCamera.attach(world)
	await get_tree().process_frame
	get_tree().paused = true
	for s: Vector2i in [INNER, COVER, INNER]:
		root.size = s
		var on_screen := root.get_canvas_transform() * cam.global_position
		assert_vector(on_screen).override_failure_message(str(s)).is_equal_approx(root.get_visible_rect().size * 0.5, Vector2.ONE * 1.5)
	assert_that(root.get_visible_rect().size.x).is_greater(1000.0)


## 패가 좁아지거나 넓어지면 높이를 다시 잰다 (글이 패 밖으로 넘치지 않게).
func test_open_cards_measure_again_after_a_fold() -> void:
	var c: UpgradeCards = auto_free(UpgradeCards.new())
	add_child(c)
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.size = Vector2(1152, 1280)
	var hand: Array[UpgradeDef] = []
	for u in (load("res://data/heroes/yi_sun_sin.tres") as HeroData).upgrade_pool.upgrades:
		if hand.size() < 4:
			hand.append(u)
	c.open(hand, false, {})
	var wide := c.card_rect(0).size
	c.size = Vector2(720, 1680)
	var narrow := c.card_rect(0).size
	assert_float(narrow.x).is_less(wide.x)
	var need := 0.0
	for u in hand:
		need = maxf(need, ceilf(UpgradeCardLayout.needed_height(c, u, narrow.x)))
	assert_float(narrow.y).is_equal(minf(need, 1680.0 * c.max_height_ratio))
	c.size = Vector2(1152, 1280)
	assert_vector(c.card_rect(0).size).is_equal(wide)


## 영웅 대사 그림: 세로로 긴 화면에서는 전과 같고, 안쪽 화면에서는 9:16 폰보다 커지지 않는다.
func test_the_hero_line_picture_does_not_grow_over_the_bars() -> void:
	var look := HeroLineLook.default()
	for id: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var tex := (load("res://data/heroes/%s.tres" % id) as HeroData).line_art.get_size()
		var phone := HeroLineCutin.art_size(Vector2(720, 1280), tex, look.cutin_art_w)
		assert_float(phone.x).is_equal_approx(720.0 * look.cutin_art_w, 0.01)
		assert_float(HeroLineCutin.art_size(Vector2(720, 1680), tex, look.cutin_art_w).x).is_equal_approx(phone.x, 0.01)
		var inner := HeroLineCutin.art_size(Vector2(1152, 1280), tex, look.cutin_art_w)
		assert_float(inner.y).is_equal_approx(phone.y, 0.01)
