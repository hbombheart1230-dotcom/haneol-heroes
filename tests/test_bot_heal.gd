extends GdUnitTestSuite
## 봇 13 (12-24): 회복 챙기기 (BotHeal)의 순수 판단과, 진짜 항아리 판에서 한 바퀴 — 보고, 가고, 깨고, 마신다.
## 앞 봇 (11·12)은 이 칸이 없어 예전 그대로인 것도 지킨다.


func test_start_sits_between_red_edge_and_no_waste() -> void:
	assert_float(BotHeal.start_at(0.0, 0.25, 0.25)).is_equal_approx(0.25, 0.0001)
	assert_float(BotHeal.start_at(1.0, 0.25, 0.25)).is_equal_approx(0.75, 0.0001)
	assert_float(BotHeal.common_heal(BreakableData.new())).is_equal_approx(0.25, 0.0001)


func test_takes_potion_without_waste_or_when_low() -> void:
	assert_bool(BotHeal.takes(30, 25, 0.7, 0.4)).is_true()
	assert_bool(BotHeal.takes(10, 25, 0.9, 0.4)).is_false()
	assert_bool(BotHeal.takes(65, 90, 0.35, 0.4)).is_true()
	assert_bool(BotHeal.takes(0, 10, 1.0, 1.0)).is_false()


func test_only_bot13_has_the_cells() -> void:
	for h: String in ["human", "newcomer", "good", "persona0", "persona21"]:
		assert_bool(BotProfile.of(h).has("heal_at")).is_false()
	assert_float(BotPersona.axis_of(-1, "heal_at", BotHeal.AXES["heal_at"])).is_equal_approx(0.5, 0.0001)
	assert_float(BotPersona.axis_of(20, "heal_eye", BotHeal.AXES["heal_eye"])).is_greater(BotPersona.axis_of(21, "heal_eye", BotHeal.AXES["heal_eye"]))


func test_measuring_needs_a_known_hand() -> void:
	var ap := "res://tools/sim/ap/stages_run.gd"
	for raw: String in ["", "humann", "v13", "persona29"]:
		assert_bool(BotHands.refuses(raw, ap)).is_true()
	for raw: String in ["plain", "human", "persona0", "persona24", "v25persona28", "v13persona23", "v13human"]:
		assert_bool(BotHands.refuses(raw, ap)).is_false()
	assert_bool(BotHands.refuses("", "res://tools/shots/boss_fight_movie.gd")).is_false()


func test_hop_keeps_straight_until_stuck_and_finds_a_way_round() -> void:
	BotHop.reset()
	for i in 120:  # 가까워지는 동안은 받은 방향 그대로
		assert_vector(BotHop.steer(Vector2.UP, 900.0 - i * 3.0, 480.0, 1.0 / 60.0)).is_equal(Vector2.UP)
	BotHop.reset()
	# ㄷ자 땅: 곧장 위는 막혔고 옆으로 돌아야 난간 쪽에 닿는다
	var poly := PackedVector2Array([Vector2(0, 0), Vector2(1000, 0), Vector2(1000, 800), Vector2(600, 800), Vector2(600, 300), Vector2(400, 300), Vector2(400, 800), Vector2(0, 800)])
	var g := BotHop.grid_of(poly, func(_q: Vector2) -> bool: return false)
	var at := Vector2(200, 700)
	for i in 400:
		var to := BotHop.next_spot(g, at, Vector2(800, 700))
		if to == Vector2.INF:
			break
		at += (to - at).limit_length(7.0)
		if not WalkArea.contains(poly, at):
			fail("땅 밖 %s" % at)
			break
	assert_float(at.distance_to(Vector2(800, 700))).is_less(120.0)


## 대마도 포구 (씨앗 4028): 배와 통 사이 구석에서 첫 두 칸을 번갈아 골라 제자리걸음을 했다. 600초가 아니라 몇 초 안에 구석을 나온다.
func test_hop_does_not_swing_between_two_cells() -> void:
	var poly := PackedVector2Array([Vector2(700, -430), Vector2(612, -77), Vector2(590, 253), Vector2(612, 584), Vector2(634, 804), Vector2(458, 959), Vector2(237, 1091), Vector2(-160, 1179), Vector2(-468, 1113), Vector2(-579, 915), Vector2(-557, 694), Vector2(-513, 430), Vector2(-468, 143), Vector2(-557, -122), Vector2(-689, -298)])
	var stones: Array[Vector3] = [Vector3(-387, 106, 55), Vector3(-320, 290, 90), Vector3(-190, 290, 80)]
	var g := BotHop.grid_of(poly, func(q: Vector2) -> bool: return stones.any(func(c: Vector3) -> bool: return q.distance_to(Vector2(c.x, c.y)) < c.z + 26.0))
	var at := Vector2(-417, 200)
	var goal := Vector2(200, -300)
	for i in 900:  # 15초
		var to := BotHop.next_spot(g, at, goal)
		if to == Vector2.INF or at.distance_to(goal) < 60.0:
			break
		at += (to - at).limit_length(6.3)
	assert_float(at.distance_to(goal)).is_less(60.0)


## 길이 없으면 걷는 중이 아니다 → 다시 내닫는다 (통합 검토 12-25: 못 찾아도 참이라 60초까지 벽만 밀 수 있었다).
func test_no_way_is_not_walking() -> void:
	BotHop.reset()
	var island := func(q: Vector2) -> bool: return q.x > 300.0 and q.x < 500.0  # 가운데가 막혀 두 땅으로 갈림
	var g := BotHop.grid_of(PackedVector2Array([Vector2(0, 0), Vector2(800, 0), Vector2(800, 400), Vector2(0, 400)]), island)
	BotHop._grid = g
	assert_bool(BotHop.walking()).is_false()  # 아직 찾은 길 없음
	var at := Vector2(100, 200)
	assert_vector(BotHop._take(BotHop.next_spot(g, at, Vector2(200, 300)), at, Vector2.UP)).is_not_equal(Vector2.UP)
	assert_bool(BotHop.walking()).is_true()
	assert_vector(BotHop._take(BotHop.next_spot(g, at, Vector2(700, 200)), at, Vector2.UP)).is_equal(Vector2.UP)
	assert_bool(BotHop.walking()).is_false()
	assert_int(BotHop.lost).is_equal(1)
	BotHop.reset()


func test_list_gives_each_person_four_seeds() -> void:
	assert_str(BotHands.hand_of("persona0.v13persona1", 11)).is_equal("persona0")
	assert_str(BotHands.hand_of("persona0.v13persona1", 32)).is_equal("persona0")
	assert_str(BotHands.hand_of("persona0.v13persona1", 39)).is_equal("v13persona1")
	assert_str(BotHands.hand_of("persona0.v13persona1", 67)).is_equal("")
	assert_str(BotHands.hand_of("persona0.v13persona1", 25, 2)).is_equal("v13persona1")


## 봇 14: 안내가 보이면 읽고 알고, 없으면 기억·그림, 셋 다 아니면 헤맨다. 화살촉이 먼저 뜨면 그때.
func test_hints_judge_and_policy_table() -> void:
	assert_array(BotHints.judge(true, 0.7, 0.0, 0.0, [0.5, 0.5, 0.5], 0.3, 2.0, INF)).is_equal(["word", 0.3])
	assert_array(BotHints.judge(false, 0.7, 0.0, 0.0, [0.5, 0.5, 0.5], 0.3, 2.0, INF)).is_equal(["lost", 2.0])
	assert_array(BotHints.judge(false, 0.7, 0.0, 0.0, [0.5, 0.5, 0.5], 0.3, 2.0, 1.1)).is_equal(["arrow", 1.1])
	assert_array(BotHints.judge(false, 0.7, 0.8, 0.0, [0.5, 0.5, 0.5], 0.3, 2.0, 1.1)).is_equal(["mem", 0.0])
	assert_float(BotHints.memory(0.5, 0)).is_equal(0.0)
	assert_float(BotHints.memory(0.5, 2)).is_equal_approx(0.75, 0.0001)
	assert_bool(BotHints.table_ask(0, "a/TETHER", 5, 0.0)["word"]).is_true()
	assert_bool(BotHints.table_ask(1, "a/TETHER", 1, 0.0)["word"]).is_false()
	assert_float(BotHints.table_ask(1, "a/TETHER", 1, 0.41, 0.75)["arrow"]).is_equal(1.0)
	assert_bool(BotHints.table_ask(1, "a/PILSAL_FAR", 1, 0.0)["word"]).is_true()
	assert_bool(BotHints.table_ask(2, "a/PILSAL_FAR", 1, 0.0)["word"]).is_false()
	assert_float(BotHints.table_ask(2, "a/TETHER", 1, 9.0)["arrow"]).is_equal(0.0)
	assert_str(BotHands.base_of("v14persona3")).is_equal("persona3")
	assert_float(BotHints.table_ask(1, "a/TETHER", 1, 0.25, 0.75)["arrow"]).is_equal(0.0)
	assert_float(BotHints.table_ask(1, "a/TETHER", 0, 0.0)["arrow"]).is_equal(1.0)
	if ResourceLoader.exists(BotHints.POLICY):  # 게임의 정책과 옮긴 표가 같은가
		for level in 3:
			for id: String in ["a/TETHER", "a/PILSAL_FAR"]:
				for met in 2:
					for held: float in [0.0, 0.2, 0.45, 1.2]:
						assert_dict(BotHints.ask(level, id, met, held, 0.75)).is_equal(BotHints.table_ask(level, id, met, held, 0.75))


func test_floor_way_out_is_the_nearest_dry_walkable_spot() -> void:
	var pool := func(q: Vector2) -> bool: return q.length() <= 100.0
	var any := func(_q: Vector2) -> bool: return true
	assert_float(BotFloorOut.way_out(Vector2(70, 0), pool, any).distance_to(Vector2(70, 0))).is_less_equal(60.0)
	assert_vector(BotFloorOut.way_out(Vector2.ZERO, func(_q: Vector2) -> bool: return true, any)).is_equal(Vector2.INF)
	var left := func(q: Vector2) -> bool: return q.x < 0.0
	assert_float(BotFloorOut.way_out(Vector2(70, 0), pool, left).x).is_less(0.0)


## 봇 15: 보통은 어림이 없고 (봇 14와 같음), 어려움·지옥은 남기는 규칙이 아닌 것만 어림. 볼수록 익는다.
func test_pose_only_where_the_floor_is_hidden() -> void:
	var m := TellShowData.Mode
	assert_bool(BotPose.hidden_of(m.NOW, false)).is_false()
	assert_bool(BotPose.hidden_of(m.LATE, false)).is_true()
	assert_bool(BotPose.hidden_of(m.NONE, false)).is_true()
	assert_bool(BotPose.hidden_of(m.NONE, true)).is_false()
	assert_float(BotPose.known(0.2, 0)).is_equal(0.0)
	assert_float(BotPose.known(0.2, 8)).is_greater(BotPose.known(0.2, 2))
	assert_str(BotHands.base_of("v15persona7")).is_equal("persona7")
	assert_str(BotHands.base_of("v16persona7")).is_equal("persona7")
	assert_float(BotPersona.axis_of(20, "pose_react", BotPose.AXES["pose_react"])).is_less(BotPersona.axis_of(21, "pose_react", BotPose.AXES["pose_react"]))


func test_why_order() -> void:
	assert_str(BotHealLog.why(true, "dash", true, true, true, true, true)).is_equal("go")
	assert_str(BotHealLog.why(false, "dash", true, false, false, false, false)).is_equal("dodge")
	assert_str(BotHealLog.why(false, "hold", false, false, false, true, false)).is_equal("hold")
	assert_str(BotHealLog.why(false, "", false, false, false, false, false)).is_equal("idle")


## 진짜 항아리 판: 체력 40%인 영웅이 화면 안 항아리로 가서 깨고 나온 탕약을 마신다. 가득이면 안 간다.
func test_goes_breaks_and_drinks() -> void:
	var keep := BotHands.P
	BotHands.P = BotProfile.of("human")
	BotHands.P["heal_at"] = 1.0
	BotHands.P["heal_eye"] = 1.0
	BotHeal.reset()
	BotFloorSee.keep_out = false
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var f: BreakableField = auto_free(BreakableField.new())
	f.player = p
	add_child(f)
	f.set_physics_process(false)
	f.data = BreakableData.new()
	f.data.drop_chance = 1.0
	f.jars = PackedVector2Array([Vector2(300, 0)])
	var bot := StageSim.new(self)
	bot.jars = f
	assert_bool(BotHeal.tick(bot, p, [], null, "", 1.0)).is_false()  # 체력이 가득
	p.health.current = roundi(p.health.max * 0.4)
	var before := p.health.current
	var now := 1.0
	for i in 600:
		now += BotDecision.DT
		if not BotHeal.tick(bot, p, [], null, "", now):
			p.set_move_input(Vector2.ZERO)
		p.global_position += p.compute_velocity(BotDecision.DT) * BotDecision.DT
		f.tick(BotDecision.DT)
		if p.health.current > before:
			break
	assert_int(p.health.current).is_greater(before)
	assert_bool(BotHeal.tick(bot, p, [], null, "walk", now)).is_false()  # 피하는 틱에는 맡지 않는다
	BotHands.P = keep
	BotHeal.reset()


## 봇 15의 귀와 번쩍 (BotCue).
func test_who_hears_which_tell() -> void:
	var r := TellSound.Rank
	assert_bool(BotCue.hears(true, false, r.BOSS, false, 5)).is_true()  # 대장 소리는 떼 위로
	assert_bool(BotCue.hears(true, false, r.TROOP, true, 1)).is_true()
	assert_bool(BotCue.hears(true, false, r.TROOP, true, 2)).is_false()  # 여럿이면 누구 것인지 모름
	assert_bool(BotCue.hears(true, false, r.TROOP, false, 1)).is_false()  # 종류 없는 소리
	assert_bool(BotCue.hears(false, false, r.BOSS, true, 1)).is_false()  # 귀 없는 사람
	assert_bool(BotCue.hears(true, true, r.BOSS, true, 1)).is_false()  # 소리가 없는 공격


func test_two_of_the_eight_play_without_sound_and_their_skill_cancels() -> void:
	var deaf := [0, 1, 2, 3, 20, 21, 22, 23].filter(func(i: int) -> bool: return not BotCue.ears(i))
	assert_array(deaf).is_equal([1, 2])
	assert_int(range(24).filter(func(i: int) -> bool: return not BotCue.ears(i)).size()).is_equal(6)


func test_the_earliest_cue_wins_and_flash_fixes_the_timing() -> void:
	assert_array(BotCue.first(1.2, 1.5)).is_equal(["sound", 1.2])
	assert_array(BotCue.first(INF, 1.5)).is_equal(["flash", 1.5])
	var inf := {"pose": {"late": 0.2}, "flash_at": 2.0}
	assert_float(BotPose.left_of(inf, 0.3, 1.9)).is_equal_approx(0.5, 0.001)
	assert_float(BotPose.left_of(inf, 0.3, 2.0)).is_equal_approx(0.3, 0.001)
	assert_float(BotPose.left_of({"pose": {"late": 0.2}}, 0.3, 9.0)).is_equal_approx(0.5, 0.001)


## 진짜 적·지옥: 소리도 놓친 예고를 치기 0.32초 전 번쩍으로 뒤늦게 안다. 보통이면 아무 일도 없다 (소리·번쩍 표가 없음).
func test_missed_tell_is_mended_by_the_flash_only() -> void:
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/jurchen_soldier.tres")
	add_child(e)
	e.set_physics_process(false)
	e.difficulty_mode = 2
	e.attack.state = EnemyAttack.State.WINDUP
	BotCue.reset()
	var inf := {"missed": true, "notice": 5.0, "sound_at": INF, "flash_react": 0.1}
	e.attack._timer = 0.5
	BotCue.tick(e, e.attack, inf, 1.0)
	assert_bool(inf.has("flash_at")).is_false()
	e.attack._timer = 0.3
	BotCue.tick(e, e.attack, inf, 1.2)
	assert_bool(inf["missed"]).is_true()
	BotCue.tick(e, e.attack, inf, 1.31)
	assert_bool(inf["missed"]).is_false()
	assert_str(inf["cue"]).is_equal("flash")
	var plain := {"missed": true, "notice": 5.0}
	BotCue.tick(e, e.attack, plain, 9.0)
	assert_bool(plain["missed"]).is_true()


func test_bot16_dashes_in_only_from_beyond_its_stand() -> void:
	var base := Vector2(130, 320)
	assert_vector(BotHands.dash_window(false, base, 280.0)).is_equal(base)  # 봇 15까지: 세종도 130px부터
	assert_vector(BotHands.dash_window(true, base, 280.0)).is_equal(Vector2(280, 470))
	for want: float in [90.0, 110.0]:  # 순신·광개토: 봇 15와 같다
		assert_vector(BotHands.dash_window(true, base, want)).is_equal(base)


func test_panel_is_the_balanced_eight() -> void:
	assert_str(BotHands.hand_of("v16panel", 11, 3)).is_equal("v16persona0")
	assert_str(BotHands.hand_of("v16panel", 11 + 7 * 3 * 7, 3)).is_equal("v16persona23")
	assert_str(BotHands.hand_of("v16panel", 11 + 7 * 3 * 8, 3)).is_equal("")
	var atk := {"spam": 0, "full": 0, "off": 0}
	var g := 0.0
	var deaf := 0
	for i in BotPersona.PANEL:
		atk[BotPersona.sample(i)["dash_atk"]] += 1
		g += BotPersona.factors(i).x / BotPersona.PANEL.size()
		deaf += 0 if BotCue.ears(i) else 1
	assert_int(BotPersona.PANEL.size()).is_equal(8)
	assert_dict(atk).is_equal({"spam": 3, "full": 3, "off": 2})  # 한 버릇으로 몰리지 않게
	assert_float(absf(g)).is_less(0.3)
	assert_int(deaf).is_equal(2)


## 지옥에서 없앤 예고 소리는 봇도 못 듣는다 (37): 게임이 실제로 내는 것(EnemyActions.windup_sound)만 단서. 총 장전처럼 따로 정한 소리는 듣고, 보통·어려움은 그대로.
func test_the_ear_hears_only_what_the_game_plays() -> void:
	var keep := BotHands.P
	BotHands.P = BotProfile.of("human").duplicate()
	BotHands.P.merge({"pose_react": 0.3})
	BotHands.P["ear"] = 1.0
	for id in ["waegun_captain", "boss_general"]:  # 정예, 대장 (졸병은 종류 없는 소리라 원래 못 듣는다)
		for level in 3:
			for own in [&"", &"e_gun_windup"]:
				var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
				e.data = load("res://data/enemies/%s.tres" % id)
				add_child(e)
				e.set_physics_process(false)
				e.attack.tell_level = level
				e.attack.data = e.attack.data.duplicate()
				e.attack.data.windup_sfx = own
				var info := {"serial": [1, 2, 3]}
				BotCue.plan(e, e.attack, info, 0.0, 1.0, 5)
				assert_bool(is_finite(float(info["sound_at"]))).override_failure_message("%s %d %s" % [id, level, own]).is_equal(level < 2 or own != &"")
	BotHands.P = keep
