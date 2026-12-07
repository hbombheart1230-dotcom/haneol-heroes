extends GdUnitTestSuite
## 등 뒤 예고 알림 (BehindTell, 12-07 시험): 뒤 반원에서 예고를 시작한 적만, 예고마다 한 번, 한꺼번에 최대 2개, 끄면 없음.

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
	return main.hud.get_node_or_null("BehindTell") as BehindTell


func _enemy(at: Vector2) -> Enemy:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var e: Enemy = sp.spawn_at(load("res://data/enemies/waegun_gunner.tres"), at)
	e.process_mode = Node.PROCESS_MODE_DISABLED  # 상태는 시험이 정한다
	e.attack.data = e.data.attack
	return e


func _windup(e: Enemy) -> void:
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._timer = 0.5


func test_only_behind_once_and_at_most_two() -> void:
	var c: BehindTell = await _open()
	assert_object(c).is_not_null()
	if c == null:
		return
	c.data = BehindTellData.new()
	c.data.style = 1
	var p: Player = main.player
	p.facing = Vector2.DOWN  # 아래를 본다 → 위쪽이 등 뒤
	var front := _enemy(p.global_position + Vector2(0, 150))
	var back1 := _enemy(p.global_position + Vector2(-60, -150))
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
	back1.attack.state = EnemyAttack.State.READY  # 예고가 끝나면 다음 예고는 다시 알린다
	c.scan()
	c.shown.clear()
	_windup(back1)
	c.scan()
	assert_int(c.shown.size()).is_equal(1)
	var want := (back1.global_position - p.global_position).normalized()
	assert_float((c.shown[0]["dir"] as Vector2).dot(want)).is_greater(0.99)
	c._process(c.data.life + 0.05)  # 시간이 지나면 사라지고, 아직 예고 중인 적은 다시 알리지 않는다
	assert_int(c.shown.size()).is_equal(0)


## 치는 동안 그림이 친 적 쪽을 보면 그 반대쪽이 등 뒤 (걷던 방향 facing이 아니라 보이는 쪽).
func test_back_follows_shown_direction() -> void:
	var c: BehindTell = await _open()
	if c == null:
		return
	c.data = BehindTellData.new()
	c.data.style = 2
	var p: Player = main.player
	p.facing = Vector2.UP  # 위로 걷다가
	p.look_dir = Vector2.DOWN  # 아래 적을 치며 아래를 보는 중
	p.look_hold = 1.0
	var up := _enemy(p.global_position + Vector2(0, -150))
	_windup(up)
	c.scan()
	assert_int(c.shown.size()).is_equal(1)  # 보이는 쪽 기준으로 위가 등 뒤


func test_off_by_default_draws_nothing() -> void:
	var c: BehindTell = await _open()
	assert_object(c).is_not_null()
	if c == null:
		return
	assert_int(c.data.style).is_equal(0)  # 기본 꺼짐 (사용자가 고른 뒤 켠다)
	var p: Player = main.player
	p.facing = Vector2.DOWN
	_windup(_enemy(p.global_position + Vector2(0, -150)))
	c._process(0.016)
	assert_int(c.shown.size()).is_equal(0)


func test_colors_are_not_tell_red() -> void:
	var d := load(BehindTell.PATH) as BehindTellData
	for col: Color in [d.ink, d.gold]:
		var red := col.r > 0.5 and col.g < 0.35 and col.b < 0.35
		assert_bool(red).is_false()
