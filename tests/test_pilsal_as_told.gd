extends PilsalWindowRig
## 글과 금빛대로 하면 되는가 (메인 12-24, 오시와케와 같은 종류의 어긋남 셋): 오이당 금빛 = 받는 자리 · 구루시마 사슬 어디를 쳐도 · 시마즈 다 참 = 창.

const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]


func _set_hero(id: String) -> void:
	var hd := load("res://data/heroes/%s.tres" % id) as HeroData
	player.dash_distance = hd.dash_distance
	player.dash_duration = hd.dash_duration
	player.dash = DashCharges.new(hd.max_dash_charges, player.dash_recharge_time)
	player._dash_time_left = 0.0  # 앞 판의 내닫기가 남지 않게
	player.set_move_input(Vector2.ZERO)


## 오이당: 침이 떨어지기 0.3초 전, 자리에서 대장 쪽·옆·뒤로 px 떨어져 서 있다가 오이당 쪽으로 내닫는다.
func test_oidang_gold_means_it_is_caught() -> void:
	for id: String in HEROES:
		for turn: float in [0.0, PI * 0.5, PI]:
			for px: float in [0.0, 70.0, 95.0, 110.0, 125.0]:
				var b := _open(load("res://data/enemies/cc_frog.tres") as EnemyData)
				_set_hero(id)
				var a := PilsalLobAnswer.of(b)
				while a.globs.is_empty():
					_step(b)
				var g: Dictionary = a.globs[0]
				var spot: Vector2 = g["spot"]
				var way := (b.global_position - spot).normalized()
				player.global_position = spot + way.rotated(turn) * px
				while float(g["land"]) - now > 0.3:
					_step(b)
				var gold := float(g["near"]) > 0.0
				way = (b.global_position - spot).normalized()  # 기다리는 동안 오이당이 움직였을 수 있다: 지금 있는 쪽으로
				player.request_dash(way)
				for i in 10:
					player._physics_process(DT)
					_step(b)
					if a.gulp_at < INF:
						break
				assert_bool(gold).override_failure_message("%s %dpx" % [id, px]).is_equal(px < 113.0)
				assert_bool(a.gulp_at < INF).override_failure_message("%s %.0f도 %dpx: 금빛 %s 대장 %s 자리 %s" % [id, rad_to_deg(turn), px, gold, b.global_position, spot]).is_equal(gold)
				_drop()


## 구루시마: 사슬 어느 데 곁에 서든 칠 자리가 와서 닿고, 대장에게 붙어 패는 자리에서는 안 닿는다.
func test_kurushima_chain_can_be_struck_anywhere() -> void:
	var d := load("res://data/combat/pilsal_answer/kurushima_hook.tres") as PilsalAnswerData
	var boss := Vector2(0, -200)
	var aim := Vector2(120, 520)
	var far := boss.distance_to(aim)
	var way := (aim - boss) / far
	for k in 9:
		var at := lerpf(d.chain_slide_px, far, k / 8.0)
		for side: float in [-70.0, 70.0]:
			var hero := boss + way * at + way.orthogonal() * side
			assert_float(PilsalHookAnswer.nearest(boss, aim, d.chain_frac, d.chain_slide_px, hero).distance_to(hero)).override_failure_message("%d %.0f" % [k, side]).is_less(d.near_px)
	for id: String in HEROES:
		var stand := 46.0 * 1.25 + (load("res://data/heroes/%s.tres" % id) as HeroData).attack.melee_range * 0.5
		var hero := boss + way * stand
		assert_float(PilsalHookAnswer.nearest(boss, aim, d.chain_frac, d.chain_slide_px, hero).distance_to(hero)).override_failure_message(id).is_greater(d.near_px)


func test_kurushima_target_follows_the_hero_along_the_chain() -> void:
	var b := _open(load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData)
	var d := BossPilsalAnswer.data_of(b)
	while not PilsalHookAnswer.bitten(b):
		_step(b)
	var from := PilsalHookAnswer.mouth(b)
	var aim: Vector2 = b.get_meta(PilsalHookAnswer.AIM)
	var w: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	var mid := (d.chain_slide_px + from.distance_to(aim) * 0.95) * 0.5
	player.global_position = from + (aim - from).normalized() * mid + (aim - from).normalized().orthogonal() * 60.0
	_step(b, 30)
	assert_float(w.global_position.distance_to(player.global_position)).is_less(d.near_px)
	assert_float(w.global_position.distance_to(from)).is_greater_equal(d.chain_slide_px - 1.0)
	_drop()


## 시마즈: 창이 열리기 0.2초 앞에는 띠가 눈에 띄게 덜 찼고, 열리는 순간 글은 '지금 반격하거나 내달려라'.
func test_shimazu_full_means_now() -> void:
	assert_float(PilsalCounterAnswer.fill_k(1.0, 0.0, 1.2, 1.0)).is_less(0.85)
	assert_float(PilsalCounterAnswer.fill_k(1.2, 0.0, 1.2, 1.0)).is_equal(1.0)
	var b := _open(BossModePick.with_mode(load("res://data/enemies/noryang_shimazu.tres"), load("res://data/enemies/boss_modes/noryang_shimazu_counter.tres")))
	var word := ""
	for i in 60 * 12:
		_step(b)
		if b.has_meta(PilsalCounterAnswer.WIN_FROM):
			word = BigBeatCueView.of(b).stagger_word if BigBeatCueView.of(b) else ""
			break
	assert_float(now - float(b.get_meta(PilsalCounterAnswer.FILL_TO, 0.0))).is_between(-0.02, 0.05)
	assert_str(word).is_equal(BossPilsalAnswer.data_of(b).open_text)
	assert_str(word).is_equal("지금 반격하거나 내달려라")
	_drop()


## 시마즈: 띠 끝이 화면 안에 있어 다 차는 것이 보인다.
func test_shimazu_bar_ends_on_screen() -> void:
	var view := Rect2(-306, -384, 612, 819)
	for deg in range(0, 360, 15):
		var a := Vector2(40, -60)
		var b := a + Vector2.from_angle(deg_to_rad(deg)) * 1200.0
		var q := PilsalCounterFill.in_sight(a, b, view)
		assert_bool(view.has_point(q)).override_failure_message(str(deg)).is_true()
		assert_float(a.distance_to(q)).is_greater(149.0)
	assert_vector(PilsalCounterFill.in_sight(Vector2.ZERO, Vector2(100, 0), view)).is_equal(Vector2(100, 0))


## 시마즈: 차오르는 붓은 몸 그림이 끝나는 곳에서 시작한다 — 위로는 키만큼, 옆·아래로는 반너비.
func test_shimazu_bar_starts_past_the_body() -> void:
	assert_float(PilsalCounterFill.body_edge(50.0, 200.0, Vector2.DOWN)).is_equal(50.0)
	assert_float(PilsalCounterFill.body_edge(50.0, 200.0, Vector2.RIGHT)).is_equal(50.0)
	assert_float(PilsalCounterFill.body_edge(50.0, 200.0, Vector2.UP)).is_equal_approx(200.0, 0.01)
	for deg in range(180, 361, 10):
		var g := PilsalCounterFill.body_edge(50.0, 200.0, Vector2.from_angle(deg_to_rad(deg)))
		assert_float(g).is_between(50.0, 206.2)  # 몸 네모 안에서 가장 먼 모서리까지
