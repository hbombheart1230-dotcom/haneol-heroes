extends GdUnitTestSuite
## 싸움 시계 (EnemyAttack.now_sec, 18.4 Codex high): 멈춤(패 고르기·배움 묻기·설정·광폭 멈춤 = 트리 paused)과
## 백그라운드 동안은 흐르지 않는다. 예전엔 실제 시각이라 5초 멈춘 뒤 풀자마자 적·우두머리 대기·예고 시각이 한꺼번에 지나 있었다.

var _old := []


func before_test() -> void:
	_old = [EnemyAttack.clock, GameSettings.settings_path, GameSettings.title_seen, GameSettings.opening_seen,
		GameSettings.hero_picked, GameSettings.want_stage_list, GameSettings.tutorial_enabled, GameSettings.coach_seen, GameSettings.hero_id]
	EnemyAttack.clock = Callable()


func after_test() -> void:
	GameSettings.remove_save_files()
	get_tree().paused = false
	EnemyAttack.clock = _old[0]
	GameSettings.settings_path = _old[1]
	GameSettings.title_seen = _old[2]
	GameSettings.opening_seen = _old[3]
	GameSettings.hero_picked = _old[4]
	GameSettings.want_stage_list = _old[5]
	GameSettings.tutorial_enabled = _old[6]
	GameSettings.coach_seen = _old[7]
	GameSettings.hero_id = _old[8]


func _main(hero := &"yi_sun_sin") -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false  # 바로 판
	GameSettings.tutorial_enabled = false
	GameSettings.coach_seen = true
	GameSettings.hero_id = hero
	GameSettings.save_settings()  # 판을 열 때 파일을 다시 읽는다: 안 적으면 앞 스위트가 적어 둔 값(안내 화면 안 봄)으로 열려 멈췄다
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


## 패 고르기처럼 판 중 5초 멈춤 → 풀자마자: 싸움 시계는 멈춘 동안 거의 안 흘렀고, 멈추기 전에 건 우두머리 밀고 당기기 시각
## (BossFrenzyShove: now − 건 시각 ≥ shove_every)이나 막 시작한 예고는 멈춘 5초를 건너뛰지 않는다.
func test_five_second_pause_does_not_count_as_fight_time() -> void:
	var main := _main()
	for i in 3:
		await get_tree().process_frame
	var before := EnemyAttack.now_sec()
	get_tree().paused = true  # SealChoice·LessonAsk·SettingsScreen·FrenzyFreeze가 하는 것
	await get_tree().create_timer(5.0, true).timeout
	get_tree().paused = false
	await get_tree().process_frame
	var passed := EnemyAttack.now_sec() - before
	assert_float(passed).override_failure_message("멈춘 5초가 싸움 시간으로 셈: %.2f초" % passed).is_less(0.5)
	main.free()


## 판(main)이 싸움 시계를 붙인다.
func test_main_drives_the_clock() -> void:
	var main := _main()
	await get_tree().process_frame
	assert_bool(FightClock.driving()).is_true()
	assert_object(main.get_node_or_null("FightClock")).is_not_null()
	main.free()
	assert_bool(FightClock.driving()).is_false()


## 흐름: 프레임 delta만큼 (기술 멈춤 time_scale이 걸린 delta 그대로), 백그라운드에서 돌아온 긴 프레임은 MAX_STEP까지만, 음수 없음.
func test_step_counts_frames_and_caps_long_ones() -> void:
	assert_float(FightClock.step(0.016)).is_equal_approx(0.016, 0.0001)
	assert_float(FightClock.step(30.0)).is_equal(FightClock.MAX_STEP)
	assert_float(FightClock.step(-1.0)).is_equal(0.0)


## 늘 늘어나기만: 판이 붙을 때·떨어질 때 시각이 뒤로 가지 않는다 (판 사이·시험 사이에 남은 시각 비교가 깨지지 않게).
func test_never_goes_back_across_drivers() -> void:
	var a := EnemyAttack.now_sec()
	var c: FightClock = FightClock.new()
	add_child(c)
	var b := EnemyAttack.now_sec()
	c._process(0.1)
	var d := EnemyAttack.now_sec()
	c.free()
	var e := EnemyAttack.now_sec()
	assert_float(b).is_greater_equal(a)
	assert_float(d).is_greater_equal(b + 0.09)
	assert_float(e).is_greater_equal(d)


## 시뮬·시험의 결정적 시계가 있으면 그것이 먼저 (test_no_wall_clock_in_fight 규칙 그대로).
func test_sim_clock_wins() -> void:
	var c: FightClock = auto_free(FightClock.new())
	add_child(c)
	EnemyAttack.clock = func() -> float: return 42.0
	assert_float(EnemyAttack.now_sec()).is_equal(42.0)


# --- 멈춘 동안 놓인 장판·탄 (34): Main은 ALWAYS라 나중에 그 아래 놓인 것은 패를 고르는 동안에도 돌고 쳤다 ---

const FOE := preload("res://data/enemies/waegun_commander.tres")
const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
## 싸움에 닿는 것이 사는 곳. 나머지(scripts/fx의 먹 튐 등)는 그림뿐이라 멈춘 동안 마저 흩어져도 된다.
const FIGHT := ["res://scripts/heroes/", "res://scripts/skills/", "res://scripts/combat/", "res://scripts/run/", "res://scripts/game/tick_delay.gd"]


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## 멈춘 지금 main 바로 아래에서 도는 것·멈춘 것의 이름. before = 기술을 쓰기 전부터 있던 것.
func _split(main: Node, before: Array) -> Array:
	var runs := {}
	var held := {}
	for n in main.get_children():
		var sc: Script = n.get_script()
		if n in before or sc == null or n is CanvasLayer:
			continue
		var fight := FIGHT.any(func(d: String) -> bool: return sc.resource_path.begins_with(d))
		if not n.can_process():
			held[sc.get_global_name()] = true
		elif fight:
			runs[sc.get_global_name()] = true
	return [runs.keys(), held.keys()]


## 네 영웅의 네 기술(0장 · 쓸어버리기 · 몰아치기)과 평타: 멈추면 놓인 것이 모두 함께 멈추고 그동안 아무도 맞지 않는다.
## must = 꼭 한 번은 놓여야 하는 것 (기술이 안 나가 헛되이 통과하지 않게).
func _hero_holds(hero: StringName, must: Array) -> void:
	var seen := {}
	for side: StringName in [&"", FormSides.SWEEP, FormSides.FOCUS]:
		var main := _main(hero)
		await _wait(3)
		main.player.grant_invulnerability(600.0)
		if side != &"":
			for slot: StringName in SLOTS:
				for u in FormSides.cards(main.build.hero, slot):
					if u.side == side:
						main.build.pending_forms.append(slot)
						main.build.apply(u)
		var hits := [0]
		for i in 6:
			var e: Enemy = main.spawner.spawn_at(FOE, main.player.global_position + Vector2.from_angle(TAU * i / 6.0) * (70.0 + 25.0 * i))
			e.health.max = 100000000
			e.health.current = 100000000
			e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: hits[0] += 1)
		await _wait(2)
		var before := main.get_children()
		var sc := main.player.get_node("SkillCaster") as SkillCaster
		for slot: StringName in SLOTS:
			assert_object(sc.cast(SLOTS[slot], 1.0)).override_failure_message("%s %s %s: 기술이 안 나감" % [hero, side, slot]).is_not_null()
			for gap in [4, 14, 24]:
				await _wait(gap)
				get_tree().paused = true
				var was: int = hits[0]
				var s := _split(main, before)
				for k in s[1]:
					seen[k] = true
				assert_array(s[0]).override_failure_message("%s %s %s: 멈춰도 도는 것 %s" % [hero, side, slot, s[0]]).is_empty()
				await _wait(12)
				assert_int(hits[0] - was).override_failure_message("%s %s %s: 멈춘 동안 %d번 맞음" % [hero, side, slot, hits[0] - was]).is_equal(0)
				get_tree().paused = false
		main.free()
	var names := seen.keys()
	names.sort()
	print("[far] 멈춤 %s: %s" % [hero, " ".join(names)])
	assert_array(names).contains(must)


func test_yi_things_hold_while_paused() -> void:
	await _hero_holds(&"yi_sun_sin", [&"Projectile", &"WaveRake"])


func test_gwanggaeto_things_hold_while_paused() -> void:
	await _hero_holds(&"gwanggaeto", [&"ShockTrailZone", &"BoltWebZone", &"FinalBoltZone"])


func test_sejong_things_hold_while_paused() -> void:
	await _hero_holds(&"sejong", [&"OrbitGlyphs"])


func test_saimdang_things_hold_while_paused() -> void:
	await _hero_holds(&"shin_saimdang", [&"DamageZone", &"SummonCritter"])


## 풀리면 이어진다: 장판의 나이·늦은 타의 남은 시간이 멈춘 만큼 줄지 않는다. 스스로 늘 돌기로 한 연출은 멈춤에도 돈다.
func test_zone_and_delay_go_on_after_the_pause() -> void:
	var main := _main()
	await _wait(3)
	var ctx: SkillContext = (main.player.get_node("SkillCaster") as SkillCaster).context()
	var z := DamageZone.new()
	z.ctx = ctx
	z.duration = 1.0
	z.interval = 0.1
	ctx.add_to_world(z, main.player.global_position)
	var show := Node2D.new()
	show.process_mode = Node.PROCESS_MODE_ALWAYS
	ctx.add_to_world(show, Vector2.ZERO)
	var done := [false]
	TickDelay.after(main, 0.5, func() -> void: done[0] = true)
	await _wait(6)
	get_tree().paused = true
	var age := z._age
	var ticks := z.ticks
	await _wait(60)
	assert_float(z._age).is_equal(age)
	assert_int(z.ticks).is_equal(ticks)
	assert_bool(done[0]).is_false()
	assert_bool(show.can_process()).is_true()
	get_tree().paused = false
	await _wait(12)
	assert_float(z._age).is_greater(age)
	assert_int(z.ticks).is_greater(ticks)
	await _wait(40)
	assert_bool(done[0]).is_true()
	main.free()


## 함께 싸우는 동료도 멈춘다: 남은 시간이 줄지 않고 그 자리에 서 있다가, 풀리면 다시 싸운다.
func test_ally_holds_while_paused() -> void:
	var main := _main(&"sejong")
	await _wait(3)
	var heroes: Array = ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"].map(func(x: String) -> HeroData: return load("res://data/heroes/%s.tres" % x))
	var rules := HomeSummonRules.new()
	assert_bool(rules.begin(heroes, heroes[2], &"chochungdo")).is_true()
	var ally := AllyHero.spawn(main, rules)
	await _wait(10)
	get_tree().paused = true
	var left := ally._left
	var at := ally.body.global_position
	assert_bool(ally.can_process() or ally.body.can_process() or ally.attack.can_process() or ally.caster.can_process()).is_false()
	await _wait(30)
	assert_float(ally._left).is_equal(left)
	assert_vector(ally.body.global_position).is_equal(at)
	get_tree().paused = false
	await _wait(10)
	assert_float(ally._left).is_less(left)
	assert_bool(ally.attack.can_process()).is_true()
	main.free()


## 결과 화면: 놓인 기술 그림과 효과 층은 멈춘 채 옅어져 사라지고, 그동안 치지 않는다. 영웅 몸은 그대로 보인다.
func test_result_screen_fades_what_was_left() -> void:
	var main := _main(&"sejong")
	await _wait(3)
	var hero := main.get_node("Player") as Player
	var z := DamageZone.new()
	(hero.get_node("SkillCaster") as SkillCaster).context().add_to_world(z, hero.global_position)
	main._freeze_result()
	assert_bool(get_tree().paused).is_true()
	assert_bool(z.can_process()).is_false()
	var until := Time.get_ticks_msec() + 5000  # 틀마다 본다: 첫 틀이 길면 0.5초 시계는 트윈이 한 걸음도 가기 전에 끝난다
	while z.modulate.a > 0.0 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	assert_float(z.modulate.a).is_equal_approx(0.0, 0.01)
	assert_float((main.get_node("FxLayer") as CanvasItem).modulate.a).is_equal_approx(0.0, 0.01)
	assert_float(hero.modulate.a).is_equal(1.0)
	get_tree().paused = false
	main.free()
