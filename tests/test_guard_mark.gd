extends GdUnitTestSuite
## 막기 그림 (사용자 12-23 "영웅 발밑에 검정 고리 뭔지"): 고리 대신 체력 띠 옆 붓 방패 수 + 맞은 쪽 붓 방패 (12-30). 규칙은 그대로.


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


## 0.5초 안에, 다음 막기(막은 뒤 무적)보다 먼저 끝난다. 방패는 얼굴(머리)을 덮지 않는다: 아래에서 맞으면 낮게, 위면 머리 옆.
func test_shield_is_short_and_keeps_the_face_clear() -> void:
	var d := GuardStrokeData.get_default()
	assert_float(d.life + d.stop).is_less_equal(0.5)
	assert_float(d.life + d.stop).is_less(Feedback.feel_data().guard_invuln_time)
	assert_float(GuardStroke.seat(Vector2.DOWN, d).y - d.height * 0.5).is_greater(-76.0)
	var half := d.height * GuardStroke.ART.size.x * 0.5
	for a in range(-180, 0, 10):  # 위 반원
		var at := GuardStroke.seat(Vector2.from_angle(deg_to_rad(a)), d)
		if at.y - d.height * 0.5 < -76.0 and at.y + d.height * 0.5 > -100.0:
			assert_float(absf(at.x)).override_failure_message(str(a)).is_greater(half + 12.0)


## 조각을 모으면 방패 그림 전체 (빈 곳·겹친 곳 없음).
func test_pieces_cover_the_whole_shield() -> void:
	var area := 0.0
	for tris in GuardStroke.pieces():
		assert_int(tris.size()).is_greater(5)
		for i in range(0, tris.size(), 3):
			area += absf((tris[i + 1] - tris[i]).cross(tris[i + 2] - tris[i])) * 0.5
	assert_float(area).is_equal_approx(1.0, 0.001)


## 막은 때에는 맞음 신호(붉은 번쩍·몸짓이 듣는 것)와 맞은 소리가 없고 막은 소리만 난다.
func test_block_sends_no_hurt() -> void:
	var p := _player(1)
	var hurts := [0]
	p.hurt.connect(func(_n: int) -> void: hurts[0] += 1)
	var heard: Array[StringName] = []
	FeedbackAudio.probe = func(kind: StringName, _g: float, _p: float, _d: float, _k: bool) -> void: heard.append(kind)
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb)
	var was := Feedback.instance
	Feedback.instance = fb
	assert_bool(p.apply_hit(10)).is_false()
	Feedback.instance = was
	FeedbackAudio.probe = Callable()
	assert_int(hurts[0]).is_equal(0)
	assert_int(p.health.current).is_equal(p.health.max)
	assert_bool(heard.has(&"guard_block")).is_true()
	assert_bool(heard.has(&"hurt")).is_false()
	GameTime.reset()


## 초상 옆: 하나 쓰면 그 방패가 톡 커졌다 옅어지고, 채우거나 처음 볼 때는 아니다.
func test_badge_pops_the_spent_shield() -> void:
	var b := HeroBadge.new()
	b.player = _player(2)
	b.tick(0.01)
	assert_float(b.guard_t).is_equal(0.0)
	var g := b.player.get_node("Guard") as PlayerGuard
	g.consume()
	b.tick(0.01)
	assert_float(b.guard_t).is_greater(0.3)
	b.tick(1.0)
	PlayerGuard.add_bonus(b.player, 2)
	b.tick(0.01)
	g.refill()  # 덧막기가 사라져 수가 줄어도 막은 것이 아니다
	b.tick(0.01)
	assert_float(b.guard_t).is_equal(0.0)


## 글 자리에 든 적 이름표만 쉰다.
func test_names_rest_under_the_word() -> void:
	var p := _player(1)
	assert_bool(GuardStroke.word_box().has_area()).is_false()
	GuardStroke.add(p, Vector2.LEFT)
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/myeongnyang_kurushima.tres")
	add_child(e)
	e.set_physics_process(false)
	var word := e.get_viewport().get_canvas_transform().affine_inverse() * GuardStroke.word_box().get_center()
	e.global_position += word - EnemyNameTag.rect(e).get_center()
	assert_bool(EnemyBars.name_rests(e)).is_true()
	e.global_position.y += 400.0
	assert_bool(EnemyBars.name_rests(e)).is_false()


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


## 막으면 0.05초쯤 멈춘다. 필살을 막을 때(small 꺼짐)는 앞 방패까지 치우고, 시뮬 시계에서는 아무것도 안 그리고 안 멈춘다.
func test_stop_and_the_times_it_stays_out() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	var was := Feedback.instance
	Feedback.instance = fb
	var p := _player(1)
	GameTime.reset_all()
	GuardStroke.block_at(p, Vector2.LEFT)
	assert_bool(GameTime.is_stopped()).is_true()
	assert_object(p.get_node_or_null(GuardStroke.NAME)).is_not_null()
	GameTime.reset_all()
	GuardStroke.small = false
	GuardStroke.block_at(p, Vector2.LEFT)
	GuardStroke.small = true
	assert_object(p.get_node_or_null(GuardStroke.NAME)).is_null()
	assert_bool(GameTime.is_stopped()).is_false()
	GameTime.clock = func() -> int: return 1000
	GuardStroke.block_at(p, Vector2.LEFT)
	var stopped := GameTime.is_stopped()
	GameTime.clock = Callable()
	GameTime.reset_all()
	Feedback.instance = was
	assert_bool(stopped).is_false()
	assert_object(p.get_node_or_null(GuardStroke.NAME)).is_null()
