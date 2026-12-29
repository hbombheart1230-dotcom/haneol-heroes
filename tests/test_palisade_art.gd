extends GdUnitTestSuite
## 경복궁 목책 그림 (PalisadeArt, 사용자 2026-12-04 "여진 대장 막는 기구물이 아예 안 보임"): 붓 말뚝이 솟아 서고
## 수명 끝에 가라앉으며 옅어진다. 그림만 (몸 크기·충돌 그대로). 빨강 없음.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 600)
	sp = auto_free(EnemySpawner.new())
	sp.target = player
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func _wall(life: float) -> Array:
	var w := sp.spawn_at(load("res://data/enemies/gyeongbok_palisade.tres"), Vector2.ZERO)
	w.set_physics_process(false)
	var l := Lifetime.attach(sp, w, life)
	l.set_physics_process(false)
	return [w, l]


func test_rises_stands_then_falls_without_touching_the_body() -> void:
	var got := _wall(3.0)
	var w: Enemy = got[0]
	var l: Lifetime = got[1]
	var a := PalisadeArt.ensure(w)
	assert_object(PalisadeArt.ensure(w)).is_same(a)  # 하나만
	assert_object(a.life).is_same(l)
	a.set_process(false)
	assert_float(a.scale.y).is_less(0.5)  # 땅에서 시작
	a._process(PalisadeArt.RISE_TIME * 0.3)
	assert_object(a._tex).is_same(PalisadeArt.RISE)  # 솟는 그림
	a._process(PalisadeArt.RISE_TIME)
	assert_float(a.scale.y).is_equal_approx(1.0, 0.001)  # 섰다
	assert_object(a._tex).is_same(PalisadeArt.STAND)
	assert_vector(w.scale).is_equal(Vector2.ONE)  # 몸(충돌)은 그대로
	l.left = PalisadeArt.SINK_TIME * 0.5
	a._process(0.016)
	assert_object(a._tex).is_same(PalisadeArt.FALL)  # 무너지는 그림
	assert_float(a.scale.y).is_less(0.8)
	assert_float(a.modulate.a).is_less(0.6)


func test_draws_the_codex_pictures_big_enough() -> void:
	for tex: Texture2D in [PalisadeArt.RISE, PalisadeArt.STAND, PalisadeArt.FALL]:
		assert_int(tex.get_height()).is_greater(100)
	assert_float(30.0 * PalisadeArt.HEIGHT).is_greater(90.0)  # 폰에서 말뚝이 또렷하게 (예전 약 55px)
	var w: Enemy = _wall(3.0)[0]
	var a := PalisadeArt.ensure(w)
	a.queue_redraw()
	await get_tree().process_frame  # 그리다 오류 없이
	w.queue_free()
	assert_object(PalisadeArt.ensure(w)).is_null()  # 지워지는 몸엔 안 붙인다


## 세 장은 같은 칸·같은 바닥 줄·같은 가운데 (12-29): 솟음 → 서 있음 → 무너짐으로 바뀔 때 크기와 자리가 튀지 않는다.
func test_three_pictures_share_canvas_floor_and_centre() -> void:
	var floors: Array[int] = []
	for tex: Texture2D in [PalisadeArt.RISE, PalisadeArt.STAND, PalisadeArt.FALL]:
		assert_vector(tex.get_size()).is_equal(PalisadeArt.STAND.get_size())
		var im := tex.get_image()
		var box := Rect2i()
		for y in im.get_height():
			for x in im.get_width():
				if im.get_pixel(x, y).a > 0.92:  # 그림자가 아닌 몸
					box = Rect2i(x, y, 1, 1) if box.size == Vector2i.ZERO else box.merge(Rect2i(x, y, 1, 1))
		floors.append(box.end.y)
		assert_float(float(box.get_center().x)).is_equal_approx(im.get_width() * 0.5, 8.0)
	assert_int(floors.max() - floors.min()).is_less_equal(6)
	# 몸 키는 예전과 같은 약 105px, 밑동은 발 아래 15px쯤
	var px := 30.0 * PalisadeArt.HEIGHT / PalisadeArt.STAND.get_height()
	assert_float(30.0 * PalisadeArt.FOOT - (PalisadeArt.STAND.get_height() - 272) * px).is_equal_approx(15.2, 0.5)


## 솟는 그림에서 서 있는 그림으로 바뀌는 때 보이는 키가 이어진다.
func test_height_carries_over_when_the_picture_swaps() -> void:
	var a := PalisadeArt.ensure(_wall(3.0)[0])
	a.set_process(false)
	a._process(PalisadeArt.RISE_TIME * (PalisadeArt.RISE_SWAP - 0.001))
	var before := a.scale.y * PalisadeArt.RISE_BODY
	assert_object(a._tex).is_same(PalisadeArt.RISE)
	a._process(PalisadeArt.RISE_TIME * 0.002)
	assert_object(a._tex).is_same(PalisadeArt.STAND)
	assert_float(a.scale.y).is_equal_approx(before, 0.02)


## 공용 발밑 그림자는 목책만 뺀다: 다른 물건·졸병·대장은 그대로. 목책의 막는 몸과 체력도 그대로다.
func test_only_the_palisade_drops_the_shared_foot_shadow() -> void:
	var wall: Enemy = _wall(3.0)[0]
	assert_bool(EnemyArt.casts_foot_shadow(wall)).is_false()
	for id: String in ["waegun_soldier", "jurchen_soldier", "jurchen_chieftain", "silla_boss_shield", "noryang_burning_plank", "hansan_bamboo_shield", "pilsal_powder_keg"]:
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id), Vector2(900, 0))
		assert_bool(EnemyArt.casts_foot_shadow(e)).override_failure_message(id).is_true()
	assert_float(wall.body_radius).is_equal(30.0)
	assert_int(wall.data.max_hp).is_equal(90)
	assert_float(wall.data.lifetime).is_equal(6.0)
	assert_bool(wall.data.blocks_hero).is_true()
