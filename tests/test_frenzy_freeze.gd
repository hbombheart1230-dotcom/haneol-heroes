extends GdUnitTestSuite
## 광폭 멈춤 연출 (FrenzyFreeze, 사용자 시험판 12 "광폭에서는 다 멈춰야겠어 플레이 멈추고 보스에 줌"):
## 판 전체 멈춤 → 카메라 우두머리로 확대 → 풀리며 원래 시야, 풀린 직후 resume_guard초 새 공격 금지. 네 우두머리 공통 데이터.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSSES := ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres",
	"res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]

var sp: EnemySpawner
var player: Player
var cam: Camera2D
var _window: Vector2i


func before_test() -> void:
	_window = get_tree().root.size
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	cam = auto_free(Camera2D.new())
	add_child(cam)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	get_tree().root.size = _window
	if is_instance_valid(FrenzyFreeze.current):
		FrenzyFreeze.current.finish()
	get_tree().paused = false
	BossSim.reset_globals()


func _boss() -> Enemy:
	sp.boss_data = load(BOSSES[0])
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.global_position = Vector2(0, -300)
	player.global_position = Vector2(0, 300)
	return e


func _short() -> BossFrenzyData:
	var d := (load(BOSSES[0]) as EnemyData).boss_feel.frenzy.duplicate() as BossFrenzyData
	d.freeze_time = 0.4
	d.freeze_zoom_in = 0.05
	d.freeze_zoom_out = 0.05
	return d


func test_four_bosses_share_a_freeze_within_range() -> void:
	for path: String in BOSSES:
		var d := (load(path) as EnemyData).boss_feel.frenzy
		assert_object(d).is_not_null()
		assert_float(d.freeze_time).is_between(1.2, 1.8)
		assert_float(d.resume_guard).is_greater_equal(0.3)
		assert_float(d.freeze_zoom).is_greater(1.0)


func test_freeze_pauses_zooms_then_resumes_with_guard() -> void:
	var e := _boss()
	var d := _short()
	cam.zoom = Vector2.ONE
	for i in 3:
		await get_tree().process_frame  # 무거운 첫 프레임(우두머리 읽기)의 긴 시간을 멈춤이 먹지 않게
	e._flash = 0.2  # 문턱을 넘긴 한 대의 번쩍임
	var f := FrenzyFreeze.begin(e, d, self, cam)
	assert_object(f).is_not_null()
	assert_bool(get_tree().paused).is_true()
	assert_float(e.sprite.modulate.a).is_less(EnemySprite.FLASH_BASE - 0.5)  # 멈춘 내내 번쩍인 채 남지 않는다
	assert_int(e.sprite.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)  # 우두머리 그림만 돈다
	assert_object(FrenzyFreeze.begin(e, d, self, cam)).is_null()  # 겹쳐 걸지 않는다
	f.set_process(false)  # 멈춤 시계는 손으로 (헤드리스 프레임 시간이 고르지 않다), 카메라 트윈은 그대로 돈다
	await get_tree().create_timer(0.1, true, false, true).timeout
	assert_float(cam.zoom.x).is_greater(1.0)  # 멈춘 동안 확대
	f._process(d.freeze_time * 0.5)
	assert_bool(get_tree().paused).is_true()
	e.attack.hold_left = 0.0
	var tc: TouchController = auto_free(TouchController.new())
	tc.player = player
	add_child(tc)
	tc.set_physics_process(false)
	player.set_move_input(Vector2.RIGHT)  # 멈추기 전부터 밀던 엄지 (멈춘 동안 뗀 것은 안 들어온다)
	f._process(d.freeze_time * 0.6)
	assert_vector(player.move_input).is_equal(Vector2.ZERO)  # 풀리며 손 입력을 비운다
	assert_bool(get_tree().paused).is_false()
	assert_float(cam.zoom.x).is_equal_approx(1.0, 0.001)  # 원래 시야
	assert_vector(cam.offset).is_equal(Vector2.ZERO)
	assert_int(e.sprite.process_mode).is_equal(Node.PROCESS_MODE_INHERIT)
	assert_float(e.attack.hold_left).is_greater_equal(d.resume_guard - 0.02)  # 풀린 직후 새 공격 금지


func test_waits_while_a_pause_screen_is_open() -> void:
	var e := _boss()
	var screen: Control = auto_free(Control.new())
	screen.add_to_group(FrenzyFreeze.SCREENS)
	add_child(screen)
	screen.hide()
	var f := FrenzyFreeze.begin(e, _short(), self, cam)
	assert_object(f).is_not_null()
	f.set_process(false)
	screen.show()  # 멈춘 동안 설정 화면을 열었다
	f._process(1.0)
	assert_bool(get_tree().paused).is_true()  # 화면이 열려 있는 동안 풀지 않는다
	screen.hide()
	get_tree().paused = true  # 화면이 닫으며 '멈춤'으로 되돌려 놓은 것처럼
	f._process(0.016)
	assert_bool(get_tree().paused).is_false()


func test_no_freeze_when_already_paused_or_in_sim() -> void:
	var e := _boss()
	get_tree().paused = true
	assert_object(FrenzyFreeze.begin(e, _short(), self, cam)).is_null()
	get_tree().paused = false
	assert_bool(FrenzyFreeze.sim_clock()).is_false()
	EnemyAttack.clock = func() -> float: return 0.0
	assert_bool(FrenzyFreeze.sim_clock()).is_true()  # 시뮬 시계: start가 걸지 않는다
	EnemyAttack.clock = Callable()
	GameTime.clock = func() -> int: return 0
	assert_bool(FrenzyFreeze.sim_clock()).is_true()
	GameTime.clock = Callable()
	assert_bool(get_tree().paused).is_false()


## 멈춘 동안 들불은 다시 그려지지 않는다: 멈추기 직전에 대장 쪽 화면까지 그려 두고, 풀리면 제 화면만 그린다 (39, 옛 화면 끝에서 불자리가 곧게 잘려 보였다).
func test_fire_is_drawn_ahead_to_where_the_camera_goes() -> void:
	var e := _boss()
	cam.global_position = Vector2.ZERO
	cam.make_current()
	cam.reset_smoothing()
	await get_tree().process_frame
	var hz: StageHazards = auto_free(StageHazards.new())
	add_child(hz)
	var d := (load("res://data/stages/hazards/manchuria_fire.tres") as FireData).duplicate() as FireData
	var side := hz.view_rect().end.x + 160.0  # 불자리 가운데가 지금 화면 오른쪽 끝에서 두 칸 밖
	d.patches = PackedVector3Array([Vector3(side, 0.0, 200.0)])
	var list: Array[StageHazardData] = [d]
	hz.setup(list)
	var fire := hz.get_child(0) as GrassFire
	fire.grid.ignite(Vector2(side, 0.0), 300.0)
	fire.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_unlit(fire)).is_greater(0)  # 지금 화면에서는 먼 쪽 칸이 안 그려져 있다
	e.global_position = Vector2(side, 0.0)
	var whole := hz.view_rect()
	cam.set_meta(&"base_zoom", cam.zoom)
	cam.zoom *= 1.3  # 정예 마무리로 당겨진 화면에서 걸려도
	var f := FrenzyFreeze.begin(e, _short(), self, cam)
	assert_object(f).is_not_null()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(get_tree().paused).is_true()
	assert_int(_unlit(fire)).is_equal(0)
	assert_bool(fire._seen().encloses(whole)).is_true()  # 돌아올 원래 화면까지
	f.finish()
	assert_bool(fire._seen().has_point(Vector2(side + 200.0, 0.0))).is_true()
	for i in 3:
		await get_tree().physics_frame
	assert_bool(fire._seen().has_point(Vector2(side + 200.0, 0.0))).is_false()  # 풀리면 제 화면만


## 풀린 뒤에는 카메라가 그 자리·배율 그대로다: 당기거나 돌아오던 트윈이 남아 다음 틀에 다시 밀지 않는다 (39). 새로 걸린 다른 확대는 끄지 않는다.
func test_the_camera_stays_put_after_the_freeze() -> void:
	var e := _boss()
	cam.global_position = Vector2.ZERO
	cam.make_current()
	cam.reset_smoothing()
	await get_tree().process_frame
	e.global_position = Vector2(500, 900)
	var d := _short()
	d.freeze_time = 5.0  # 틀이 아무리 길어도 풀 때 트윈이 아직 돌고 있다
	d.freeze_zoom_in = 2.0
	d.freeze_zoom_out = 2.0
	var f := FrenzyFreeze.begin(e, d, self, cam)
	f.set_process(false)
	(cam.get_meta(&"zoom_tween") as Tween).custom_step(0.5)
	assert_float(cam.offset.length()).is_greater(10.0)
	f.finish()
	for i in 3:
		await get_tree().process_frame
		assert_vector(cam.offset).is_equal(Vector2.ZERO)
		assert_vector(cam.zoom).is_equal(Vector2.ONE)
	f = FrenzyFreeze.begin(e, d, self, cam)
	f.set_process(false)
	(cam.get_meta(&"zoom_tween") as Tween).kill()
	var other := cam.create_tween()
	other.tween_interval(5.0)
	cam.set_meta(&"zoom_tween", other)
	f.finish()
	assert_bool(other.is_valid()).is_true()


## 눈보라·연기도 멈춘 동안 화면을 따라가지 못한다: 대장이 어느 쪽에 있어도 카메라가 가는 데까지 네모가 덮는다 (39, 끝이 곧은 줄로 보였다).
## 화면 크기마다: 시험 창 그대로, 접은 Fold, 편 Fold, S20, 창 기본.
func test_the_veil_covers_where_the_camera_goes() -> void:
	var e := _boss()
	cam.global_position = Vector2.ZERO
	cam.make_current()
	var root := get_tree().root
	for size: Vector2i in [_window, Vector2i(1080, 2520), Vector2i(1968, 2184), Vector2i(1080, 2400), Vector2i(405, 720)]:
		root.size = size
		cam.reset_smoothing()
		await get_tree().process_frame
		await get_tree().process_frame
		await _veils_cover(e, "%s (보이는 %s)" % [size, get_viewport().get_visible_rect().size])


func _veils_cover(e: Enemy, what: String) -> void:
	print("[veil-size] ", what)
	for veil: Whiteout in [Whiteout.new(), PowderSmoke.new()]:
		add_child(auto_free(veil))
		veil.set_physics_process(false)
		veil.material = ShaderMaterial.new()
		for at: Vector2 in [Vector2(500, 900), Vector2(-500, -900)]:
			veil._ahead = Vector2.ZERO
			veil.global_position = CameraView.center(cam)
			e.global_position = at
			var home := CameraView.rect(get_viewport())
			var d := _short()
			var f := FrenzyFreeze.begin(e, d, self, cam)
			assert_object(f).is_not_null()
			var s: Vector2 = (veil as PowderSmoke)._size if veil is PowderSmoke else veil._quad_half()
			var quad := Rect2(veil.global_position - s, s * 2.0)
			assert_bool(quad.encloses(home)).override_failure_message("%s: 지금 화면 %s ⊄ %s" % [what, home, quad]).is_true()
			var near := home.size / d.freeze_zoom
			var there := Rect2(home.get_center() + at * d.freeze_pan - near * 0.5, near)
			assert_bool(quad.encloses(there)).override_failure_message("%s: 갈 화면 %s ⊄ %s" % [what, there, quad]).is_true()
			f.finish()
			await get_tree().process_frame


## 영웅과 대장이 전장 끝에 있어도 당긴 화면은 카메라 한계 안에 머문다 (39, 지도 밖 바탕색 띠가 보였다). 가운데에서는 대장이 화면 한가운데.
func test_the_zoomed_view_stays_inside_the_limits() -> void:
	var e := _boss()
	var v := get_viewport().get_visible_rect().size
	cam.limit_left = roundi(-v.x)
	cam.limit_right = roundi(v.x)
	cam.limit_top = roundi(-v.y)
	cam.limit_bottom = roundi(v.y)
	cam.make_current()
	var room := Rect2(-v, v * 2.0).grow(1.5)
	for way: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1), Vector2(-1, -1)]:
		cam.global_position = way * v * 0.8
		cam.reset_smoothing()
		await get_tree().process_frame
		await get_tree().process_frame
		e.global_position = way * v * 0.95 + Vector2(20, 10)
		var d := _short()
		d.freeze_time = 5.0
		var f := FrenzyFreeze.begin(e, d, self, cam)
		f.set_process(false)
		for step: float in [0.02, 0.02, 0.02]:
			(cam.get_meta(&"zoom_tween") as Tween).custom_step(step)
			await get_tree().process_frame
			var half := v / cam.zoom * 0.5
			assert_bool(room.encloses(Rect2(cam.get_screen_center_position() - half, half * 2.0))).override_failure_message("%s %s" % [way, cam.get_screen_center_position()]).is_true()
		assert_float(cam.zoom.x).is_equal_approx(d.freeze_zoom, 0.01)
		if way == Vector2.ZERO:
			assert_vector(cam.get_screen_center_position()).is_equal_approx(e.global_position, Vector2.ONE)
		f.finish()


## 타는데 불길이 안 선 칸 수.
func _unlit(fire: GrassFire) -> int:
	var n := 0
	for i in fire.grid.size():
		if fire.grid.state[i] == FireGrid.State.BURNING and fire.view.heat[i * FireView.TUFTS] < 0.0:
			n += 1
	return n
