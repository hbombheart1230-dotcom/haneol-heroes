extends GdUnitTestSuite
## 막기 그림 (사용자 12-23 "영웅 발밑에 검정 고리 뭔지"): 고리 대신 체력 띠 옆 붓 방패 수 + 맞은 쪽 붓 획. 규칙은 그대로.


func _player(charges: int) -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate()
	p.hero.guard_charges = charges
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.UP
	PlayerGuard.attach(p)
	return p


func after_test() -> void:
	HitLog.cur = null


func test_badge_counts_left_spent_and_bonus() -> void:
	var b := HeroBadge.new()
	assert_that(b.guard_count()).is_equal(Vector2i.ZERO)
	b.player = _player(3)
	assert_that(b.guard_count()).is_equal(Vector2i(3, 3))
	var g := b.player.get_node("Guard") as PlayerGuard
	assert_bool(g.consume()).is_true()
	assert_that(b.guard_count()).is_equal(Vector2i(2, 3))  # 하나 옅어짐
	PlayerGuard.add_bonus(b.player, 2)
	assert_that(b.guard_count()).is_equal(Vector2i(4, 4))
	g.refill()
	assert_that(b.guard_count()).is_equal(Vector2i(3, 3))  # 숨 고르기: 다시 참


func test_no_guard_no_icons() -> void:
	var b := HeroBadge.new()
	b.player = _player(0)
	assert_that(b.guard_count()).is_equal(Vector2i.ZERO)


## 획은 맞은 쪽: 친 적이 있으면 그쪽, 모르면 보는 쪽.
func test_stroke_side_is_where_the_hit_came_from() -> void:
	var p := _player(1)
	assert_float(PlayerGuard.hit_side(p).y).is_less(-0.99)
	var e: Node2D = auto_free(Node2D.new())
	add_child(e)
	e.global_position = p.global_position + Vector2(200, 0)
	HitLog.cur = e
	assert_float(PlayerGuard.hit_side(p).x).is_greater(0.99)


## 영웅에게 획은 하나만, 맞은 쪽으로 몸에서 떨어져.
func test_one_stroke_at_a_time() -> void:
	var p := _player(2)
	GuardStroke.add(p, Vector2.LEFT)
	var s := GuardStroke.add(p, Vector2.RIGHT)
	assert_object(p.get_node(GuardStroke.NAME)).is_same(s)
	assert_float(s.position.x).is_greater(0.0)


## 발밑 고리는 없다: 막기 마디는 아무것도 그리지 않는다. 패 글에도 고리가 없다.
func test_no_ring_left() -> void:
	assert_bool(FileAccess.get_file_as_string("res://scripts/player/player_guard.gd").contains("InkPaint")).is_false()
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for u in (load("res://data/upgrades/%s.tres" % id) as UpgradePool).upgrades:
			assert_bool(u.description.contains("먹 고리")).override_failure_message(id + " " + u.id).is_false()
	for c in FillerCards.get_default().cards:
		assert_bool(c.description.contains("먹 고리")).is_false()
	assert_object(GuardStrokeData.get_default().icon).is_not_null()


## 옛 기록(앞 틱에 남은 적)은 쓰지 않는다: 보는 쪽으로.
func test_stale_hit_log_falls_back_to_facing() -> void:
	var p := _player(1)
	var e: Node2D = auto_free(Node2D.new())
	add_child(e)
	e.global_position = p.global_position + Vector2(200, 0)
	HitLog.cur = e
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_object(HitLog.fresh()).is_null()
	assert_float(PlayerGuard.hit_side(p).y).is_less(-0.99)


## 폰의 실제 판에서는 획·글이 늘 나온다: scripts/ 어디에도 시뮬 시계(GameTime.clock)를 넣는 코드가 없다.
func test_game_code_never_sets_the_sim_clock() -> void:
	var re := RegEx.create_from_string("GameTime\\.clock\\s*=[^=]")
	var bad: PackedStringArray = []
	var dirs: Array[String] = ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") and re.search(FileAccess.get_file_as_string(d + "/" + f)):
				bad.append(f)
	assert_array(bad).is_empty()


## 실제 길: 게임 시계 그대로면 막는 순간 획이 영웅에게 붙는다.
func test_block_shows_the_stroke_in_a_normal_run() -> void:
	assert_bool(GameTime.clock.is_valid()).is_false()
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	var was := Feedback.instance
	Feedback.instance = fb
	var p := _player(1)
	GuardStroke.block_at(p, Vector2.LEFT)
	Feedback.instance = was
	assert_object(p.get_node_or_null(GuardStroke.NAME)).is_not_null()
	assert_float((p.get_node(GuardStroke.NAME) as Node2D).position.x).is_less(0.0)
