extends GdUnitTestSuite
## 등 뒤 예고 알림 (BehindTell, 12-07 '금빛 붓 쉼표'): 보이는 쪽 기준 뒤 반원에서 예고를 시작한 적만, 예고마다 한 번,
## 한꺼번에 최대 2개, 기본 켬·끄면 없음. 새 예고는 EnemyAttack.windup_serial로 가린다.

var main: Node


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = true
	GameSettings.save_settings()


func after_test() -> void:
	if is_instance_valid(main):
		main.queue_free()
	await get_tree().process_frame
	get_tree().paused = false
	GameTime.reset()


func _open() -> BehindTell:
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	if main.waiting_pick:
		main.begin_run()
	for i in 5:
		await get_tree().physics_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		(n as Node).free()
	return main.hud.get_parent().get_node_or_null("BehindTell") as BehindTell


func _enemy(at: Vector2) -> Enemy:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var e: Enemy = sp.spawn_at(load("res://data/enemies/waegun_gunner.tres"), at)
	e.process_mode = Node.PROCESS_MODE_DISABLED  # 상태는 시험이 정한다
	e.attack.data = e.data.attack
	return e


## begin_windup과 같은 표시: 예고 상태 + 번호 하나 올림.
func _windup(e: Enemy) -> void:
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.windup_serial += 1
	EnemyAttack.windups_started += 1
	e.attack._timer = 0.5


## 그려진 몸이 보는 쪽 (PlayerView가 돌리는 값).
func _look(p: Player, d: Vector2) -> void:
	(p.get_node("PlayerView") as PlayerView)._shown_facing = d


func test_only_behind_once_and_at_most_two() -> void:
	var c: BehindTell = await _open()
	assert_object(c).is_not_null()
	if c == null:
		return
	assert_bool(c.data.on).is_true()  # 기본 켬 (사용자 12-07: 정한 것은 스위치 없이)
	assert_bool(c.get_parent() == main.hud.get_parent() and c.get_index() < main.hud.get_index()).is_true()  # HUD 단추·배지 아래 (Codex 18.4)
	var p: Player = main.player
	_look(p, Vector2.DOWN)  # 아래를 본다 → 위쪽이 등 뒤
	var front := _enemy(p.global_position + Vector2(0, 150))
	var back1 := _enemy(p.global_position + Vector2(-60, -150))
	c.scan()  # 처음 본 적 (예고 전)은 알리지 않는다
	_windup(front)
	c.scan()
	assert_int(c.shown.size()).is_equal(0)  # 앞에서 친 적은 알리지 않는다
	_windup(back1)
	c.scan()
	assert_int(c.shown.size()).is_equal(1)
	assert_float((c.shown[0]["dir"] as Vector2).y).is_less(0.0)  # 그쪽 (위)
	c.scan()
	assert_int(c.shown.size()).is_equal(1)  # 같은 예고는 한 번만
	for x in [80.0, 160.0]:
		_windup(_enemy(p.global_position + Vector2(x, -150)))
	c.scan()
	assert_int(c.shown.size()).is_equal(2)  # 한꺼번에 최대 2
	c.shown.clear()
	_windup(back1)  # 느린 프레임 하나에 예고를 끝내고 다시 시작 (상태는 계속 WINDUP) — 번호로 새 예고를 안다
	c.scan()
	assert_int(c.shown.size()).is_equal(1)
	var want := (back1.global_position - p.global_position).normalized()
	assert_float((c.shown[0]["dir"] as Vector2).dot(want)).is_greater(0.99)
	c._process(c.data.life + 0.05)  # 시간이 지나면 사라지고, 같은 예고는 다시 알리지 않는다
	assert_int(c.shown.size()).is_equal(0)


## 그려진 몸이 아래를 보면 (걷던 방향 facing이 위여도) 위가 등 뒤. 그려진 몸 방향이 아직 없으면 FaceTarget 기준.
func test_back_follows_shown_direction() -> void:
	var c: BehindTell = await _open()
	if c == null:
		return
	var p: Player = main.player
	p.facing = Vector2.UP  # 위로 걷다가
	_look(p, Vector2.DOWN)  # 그려진 몸은 아래를 본다 (치는 중·기술 몸짓)
	assert_float(BehindTell._shown_look(p).y).is_greater(0.5)
	_look(p, Vector2.ZERO)
	p.look_dir = Vector2.DOWN
	p.look_hold = 1.0
	assert_float(BehindTell._shown_look(p).y).is_greater(0.5)  # 없으면 FaceTarget.shown_dir
	_look(p, Vector2.DOWN)
	var up := _enemy(p.global_position + Vector2(0, -150))
	c.scan()
	_windup(up)
	c.scan()
	assert_int(c.shown.size()).is_equal(1)  # 보이는 쪽 기준으로 위가 등 뒤


func test_off_draws_nothing_and_begin_windup_counts() -> void:
	var c: BehindTell = await _open()
	if c == null:
		return
	c.data = c.data.duplicate() as BehindTellData
	c.data.on = false
	var p: Player = main.player
	_look(p, Vector2.DOWN)
	var e := _enemy(p.global_position + Vector2(0, -150))
	_windup(e)
	c._process(0.016)
	assert_int(c.shown.size()).is_equal(0)
	c.data.on = true  # 다시 켜는 순간 이미 예고 중인 것은 새 것으로 세지 않는다
	c._process(0.016)
	assert_int(c.shown.size()).is_equal(0)
	_windup(e)  # 그 뒤 새 예고는 알린다
	c._process(0.016)
	assert_int(c.shown.size()).is_equal(1)
	TellUnderUi.clear_banner_for_test()  # 첫 물결 띠 동안은 예고 시작이 막힌다
	var a := EnemyAttack.new(e.data.attack)  # 실제 예고 시작이 번호를 올린다
	var n := a.windup_serial
	assert_bool(a.begin_windup(p.global_position + Vector2(0, -150), p)).is_true()
	assert_int(a.windup_serial).is_equal(n + 1)


func test_colors_are_not_tell_red() -> void:
	var d := load(BehindTell.PATH) as BehindTellData
	for col: Color in [d.gold, d.shadow]:
		var red := col.r > 0.5 and col.g < 0.35 and col.b < 0.35
		assert_bool(red).is_false()


## 우두머리 쫓아 내닫기 예고도 등 뒤면 알린다 (메인 12-07). 앞이면 알리지 않는다.
func test_boss_chase_dash_windup_behind() -> void:
	var c: BehindTell = await _open()
	if c == null:
		return
	var p: Player = main.player
	_look(p, Vector2.DOWN)
	var back := _enemy(p.global_position + Vector2(0, -200))
	var front := _enemy(p.global_position + Vector2(0, 200))
	var cds: Array[BossChaseDash] = []
	for e in [back, front]:
		cds.append(BossChaseDash.attach(e, main.get_node("EnemySpawner") as EnemySpawner, ChaseDashData.new()))
	c.scan()
	for cd in cds:  # tick의 예고 시작과 같은 표시
		cd.state = BossChaseDash.State.WINDUP
		cd.windup_serial += 1
		EnemyAttack.windups_started += 1
	c.scan()
	assert_int(c.shown.size()).is_equal(1)
	assert_float((c.shown[0]["dir"] as Vector2).y).is_less(0.0)
	c.scan()
	assert_int(c.shown.size()).is_equal(1)  # 같은 예고는 한 번만
