extends GdUnitTestSuite
## 적을 찍어 겨눔 고르기 (TapTarget, 사용자 12-24): 진짜 InputEvent를 창 좌표로 밀어 넣는다 (화면 늘림·카메라 확대·흔들림까지 게임 그대로).

const SIZES := {"보통 폰": Vector2i(1080, 2400), "폴드 바깥": Vector2i(1080, 2520), "폴드 안쪽": Vector2i(1968, 2184)}

var main: Node
var p: Player
var tc: TouchController
var aa: AutoAttack
var _size: Vector2i


func before_test() -> void:
	_size = get_tree().root.size


func after_test() -> void:
	get_tree().paused = false
	get_tree().root.size = _size
	EnemyAttack.active_windups = 0


func _open(hero := &"sejong") -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.hero_picked = true
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.stage_picked = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_id = &"gyeongbokgung_1433"
	GameSettings.hero_id = hero
	GameSettings.save_settings()  # main이 다시 읽는다: 앞 시험의 영웅이 남지 않게
	main = auto_free(load("res://scenes/main.tscn").instantiate())
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	p = main.get_node("Player") as Player
	assert_str(String(p.hero.id)).is_equal(String(hero))
	p.grant_invulnerability(99999.0)
	p.set_physics_process(false)
	tc = main.get_node("TouchController") as TouchController
	tc.set_physics_process(false)
	aa = p.get_node("AutoAttack") as AutoAttack
	aa.set_physics_process(false)


func _foe(off: Vector2, boss := false) -> Enemy:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var d := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
	d.is_boss = boss
	var e := sp.spawn_at(d, p.global_position + off)
	e.set_physics_process(false)
	e.health.max = 9999999
	e.health.current = 9999999
	return e


## 게임 자리 → 창 px (지금 보이는 그대로: 흔들림 포함).
func _win(w: Vector2) -> Vector2:
	var r := get_tree().root
	return r.get_final_transform() * (r.get_canvas_transform() * w)


func _touch(at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = at
	ev.pressed = down
	get_tree().root.push_input(ev)


func _tap(at: Vector2) -> void:
	_touch(at, true)
	_touch(at, false)


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true)
	for i in 6:
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = from.lerp(to, (i + 1) / 6.0)
		get_tree().root.push_input(ev)
	_touch(to, false)


func _aim() -> Node2D:
	return RangedAim.target(aa, aa.enemies(), 1100.0)


## 손가락 px(720 폭 기준 화면) → 창 px.
func _px(v: Vector2) -> Vector2:
	return get_tree().root.get_final_transform().basis_xform(v * tc.touch_unit)


func test_moving_the_finger_onto_an_enemy_picks_it_on_every_screen() -> void:
	await _open()
	var near := _foe(Vector2(0, -110))
	var far := _foe(Vector2(120, -260))
	for name: String in SIZES:
		get_tree().root.size = SIZES[name]
		for i in 3:
			await get_tree().process_frame
		for shake: Vector2 in [Vector2.ZERO, Vector2(14, -10)]:
			aa.keep.drop()
			aa.keep.last = null
			tc.tap_target = TapTarget.new()
			get_tree().root.get_camera_2d().offset = shake
			get_tree().root.get_camera_2d().force_update_scroll()
			assert_object(_aim()).override_failure_message(name).is_same(near)
			_tap(_win(p.global_position + Vector2(-60, 330)))  # 빈 땅
			assert_object(_aim()).override_failure_message(name + " 빈 땅").is_same(near)
			_tap(_win(far.global_position + Vector2(0, -30)))
			assert_object(aa.keep.picked).override_failure_message("%s 흔들림 %s" % [name, shake]).is_same(far)
			assert_object(_aim()).override_failure_message(name).is_same(far)
			_tap(_win(p.global_position + Vector2(-60, 330)))  # 다시 빈 땅을 두드려도 고른 적 그대로
			assert_object(_aim()).override_failure_message(name).is_same(far)
	get_tree().root.get_camera_2d().offset = Vector2.ZERO


## 한 자리 연타 200번 밑으로 적이 계속 지나간다: 한 번도 안 바뀐다. 엄지는 조금씩 떨리고 밀린다.
func test_mashing_in_place_never_picks_a_passing_enemy() -> void:
	await _open()
	_foe(Vector2(0, -110))
	var walkers := [_foe(Vector2(300, 250)), _foe(Vector2(-300, 250)), _foe(Vector2(0, 250), true)]
	var spot := _win(p.global_position + Vector2(20, 250))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var under := 0
	for i in 200:
		for k in walkers.size():
			walkers[k].global_position = p.global_position + Vector2(sin(i * 0.11 + k * 2.0) * 180.0, 250.0 + 25.0 * k)
		var at := spot + _px(Vector2(rng.randf_range(-22, 22) + sin(i * 0.05) * 25.0, rng.randf_range(-22, 22)))
		under += 1 if TapTarget.at(p, get_tree().root.get_final_transform().affine_inverse() * at, AimKeepData.get_default().tap_pad_px * tc.touch_unit) else 0
		_tap(at)
		assert_object(aa.keep.picked).override_failure_message("탭 %d" % i).is_null()
		assert_object(aa.keep.target).override_failure_message("탭 %d" % i).is_null()
	assert_int(under).is_greater(60)  # 정말로 손가락 밑에 적이 있었다


## 두 엄지로 번갈아 두드리기도 고르기가 아니다.
func test_two_thumbs_alternating_do_not_pick() -> void:
	await _open()
	_foe(Vector2(0, -110))
	var under := _foe(Vector2(130, 260))
	var l := _win(p.global_position + Vector2(-130, 260))
	var r := _win(p.global_position + Vector2(130, 330))
	under.global_position = p.global_position + Vector2(0, -400)
	_tap(l)
	_tap(r)
	under.global_position = p.global_position + Vector2(130, 330)
	for i in 40:
		_tap(l if i % 2 == 0 else r)
		assert_object(aa.keep.picked).override_failure_message("탭 %d" % i).is_null()


## 끌기는 고르기가 아니고, 끌다 뗀 자리에서 다시 두드리는 것도 아니다.
func test_drags_and_the_tap_where_the_drag_ended_do_not_pick() -> void:
	await _open()
	_foe(Vector2(0, -110))
	var e := _foe(Vector2(150, 200))
	_tap(_win(p.global_position + Vector2(-150, 330)))
	_drag(_win(p.global_position + Vector2(-150, 330)), _win(e.global_position))
	assert_object(aa.keep.picked).is_null()
	_tap(_win(e.global_position))
	assert_object(aa.keep.picked).is_null()


func test_picked_trash_until_it_dies_and_boss_is_kept() -> void:
	await _open()
	var near := _foe(Vector2(0, -110))
	var e := _foe(Vector2(120, -260))
	var boss := _foe(Vector2(-150, -300), true)
	aa.keep.drop()
	_tap(_win(p.global_position + Vector2(0, 330)))
	_tap(_win(e.global_position))
	assert_object(_aim()).is_same(e)
	near.global_position = p.global_position + Vector2(0, -50)
	aa.keep.commit(p, aa.stats(), e)
	aa.keep.tick(aa, 1.0 / 60.0, aa.enemies())
	assert_object(_aim()).is_same(e)
	e.health.current = 0
	aa.keep.tick(aa, 1.0 / 60.0, aa.enemies())
	assert_object(_aim()).is_not_same(e)
	_tap(_win(p.global_position + Vector2(0, 330)))
	_tap(_win(boss.global_position))
	assert_object(aa.keep.target).is_same(boss)
	assert_object(_aim()).is_same(boss)
	assert_object(AimKeep.skill_target(p, INF)).is_same(boss)  # 넷째 기술도


func test_only_the_throwing_heroes() -> void:
	await _open(&"yi_sun_sin")
	var near := _foe(Vector2(0, -60))
	var e := _foe(Vector2(110, -60))
	_tap(_win(p.global_position + Vector2(-100, 330)))
	_tap(_win(e.global_position))
	assert_object(aa.keep.picked).is_null()
	assert_object(_aim()).is_same(near)


## 손가락 기록에 고른 순간이 한 줄 (tools/perf/tap_pick_count.py가 우연을 센다), 튕김 의심 찾기는 그 줄에 흔들리지 않는다.
func test_picks_are_written_to_the_touch_log() -> void:
	await _open()
	_foe(Vector2(0, -110))
	var e := _foe(Vector2(120, -260))
	var l: TouchLog = auto_free(TouchLog.new())
	tc.touch_log = l
	_tap(_win(p.global_position + Vector2(-60, 330)))
	_tap(_win(e.global_position))
	tc.touch_log = null
	var picks := l.rows.filter(func(r: Array) -> bool: return r[2] == "p")
	assert_int(picks.size()).is_equal(1)
	assert_str(picks[0][6]).is_equal("새적")
	assert_str(picks[0][7]).is_equal(String(e.data.id))
	assert_float(picks[0][8]).is_greater(AimKeepData.get_default().tap_move_px)
	assert_array(picks[0]).has_size(13)
	assert_array(l.rows[0]).has_size(18)  # 진짜 입력 길로 온 누름 줄: 다섯 칸이 더 붙는다 (TouchLog.PRESS_FORMAT)
	assert_array(TouchLogScan.find(l.rows)).is_equal(TouchLogScan.find(l.rows.filter(func(r: Array) -> bool: return r[2] != "p")))
