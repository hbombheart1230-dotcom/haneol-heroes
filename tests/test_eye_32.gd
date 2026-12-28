extends GdUnitTestSuite
## 출시판 32 눈 확인에서 나온 흠 (12-28): 가장자리 어둠의 곧은 줄, 변형 패 밑의 옛 짝 표시.


## 어둠은 한 칸에 확 끊기지 않고, 모서리도 변보다 짙어지지 않는다.
func test_edge_dark_fades_and_corners_do_not_pile_up() -> void:
	assert_float(InkVeil.frame_alpha(Vector2(0.5, 0.5))).is_equal(0.0)
	assert_float(InkVeil.frame_alpha(Vector2.ZERO)).is_equal(1.0)
	assert_float(InkVeil.frame_alpha(Vector2(0.0, 0.5))).is_equal(1.0)
	var worst := 0.0
	for y in InkVeil.N + 1:
		for x in InkVeil.N:
			var a := InkVeil.frame_alpha(Vector2(x, y) / InkVeil.N)
			assert_float(a).is_between(0.0, 1.0)
			worst = maxf(worst, absf(a - InkVeil.frame_alpha(Vector2(x + 1, y) / InkVeil.N)))
			worst = maxf(worst, absf(InkVeil.frame_alpha(Vector2(y, x) / InkVeil.N) - InkVeil.frame_alpha(Vector2(y, x + 1) / InkVeil.N)))
	assert_float(worst).is_less(0.25)  # 옆으로도 아래로도 한 칸에 끊기지 않는다
	assert_float(InkVeil.frame_alpha(InkVeil.EDGE * 0.5)).is_less(0.8)  # 안쪽 모서리: 반씩 두 변이 1로 쌓이지 않는다
	assert_float(InkVeil.band_alpha(Vector2(0.5, 0.2))).is_between(0.2, 0.8)
	assert_float(InkVeil.band_alpha(Vector2(0.5, 0.0))).is_equal(0.0)
	assert_float(InkVeil.band_alpha(Vector2(0.5, 0.5))).is_equal(1.0)


## 미는 물살은 제 효과를 짝 자료로 켠다: 그 자료는 그대로 맞고 (고르면 켜짐), 패 밑의 옛 짝 표시만 없다.
func test_form_cards_never_draw_the_old_pair_mark() -> void:
	var tide := 0
	for hero in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var c: UpgradeCards = auto_free(UpgradeCards.new())
		c.build = RunBuild.new()
		c.build.hero = load("res://data/heroes/%s.tres" % hero) as HeroData
		for u in c.build.hero.major_pool.upgrades:
			if not FormPairArt.is_form(u):
				continue
			assert_object(c.pair_of(u)).override_failure_message("%s %s" % [hero, u.id]).is_null()
			if c.build.hero.upgrade_pool.completes(u, {}) != null:
				tide += 1
				assert_str(String(u.id)).is_equal("major_tide")
	assert_int(tide).is_equal(1)


## 판 끝에 멈추기 전에 떠 있던 필살 답 안내 글을 걷는다 (12-28: 멈춘 채 결과 판 위에 남았다).
func test_result_clears_the_answer_text() -> void:
	var b: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	b.data = load("res://data/enemies/waegun_captain.tres")
	add_child(b)
	b.set_physics_process(false)
	BigBeatCueView.stagger(b, "떨어지는 자리에서", 5.0, 60)
	var v := BigBeatCueView.of(b)
	assert_object(v).is_not_null()
	BigBeatCueView.clear_all(get_tree())
	assert_object(BigBeatCueView.of(b)).is_null()
	assert_bool(v.get_parent().is_queued_for_deletion()).is_true()
