extends GdUnitTestSuite
## 기척 고침 (12-25, 30): 지옥의 번쩍임은 진짜 치기 전에 한 번만 · 받아치기 몸빛이 먼저 꺼짐 · 화면 밖 근접은 시작하지 않음 · 그림자 사본의 치켜듦.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")
const SHADOW := preload("res://data/enemies/myeong_shadow.tres")
const CLOSE := 0.001


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	FeedbackAudio.probe = Callable()
	BossSim.reset_globals()


func _enemy(d: EnemyData, mode: int, parent: Node = self) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.difficulty_mode = mode
	parent.add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func _late(mode: int, left: float, holding: bool) -> Enemy:
	var e := _enemy(SOLDIER, mode)
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._windup_total = 1.0
	e.attack.late_hold = 0.25
	e.attack._timer = left
	e.attack._holding = holding
	return e


func test_hell_late_strike_flashes_once_before_the_real_strike() -> void:
	var t := TellShowData.get_default().flash_time
	var on: Array = []
	for c in [[0.2, false], [0.08, false], [0.06, false], [0.0, false], [0.24, true], [0.01, true]]:  # [남은 예고, 숨 고르기 중] — 시간 차례
		on.append(_late(2, c[0], c[1]).attack.is_flashing(t))
	assert_array(on).is_equal([false, false, true, true, true, true])  # 0.32초 전에 한 번 켜지고 안 꺼진다
	assert_float(_late(2, 0.1, false).attack.strike_left()).is_equal_approx(0.35, CLOSE)
	assert_float(_late(2, 0.1, true).attack.strike_left()).is_equal_approx(0.1, CLOSE)


func test_normal_and_hard_flash_as_before() -> void:
	var t := Enemy.ai_data().strike_flash_time
	for mode in 2:
		assert_bool(_late(mode, 0.1, false).attack.is_flashing(t)).is_true()
		assert_bool(_late(mode, 0.24, true).attack.is_flashing(t)).is_false()
		assert_bool(_late(mode, 0.1, true).attack.is_flashing(t)).is_true()


func test_strike_progress_is_unchanged() -> void:
	assert_float(_late(0, 0.5, false).attack.strike_progress()).is_equal_approx(1.0 - 0.75 / 1.25, CLOSE)
	assert_float(_late(0, 0.25, true).attack.strike_progress()).is_equal_approx(1.0 - 0.25 / 1.25, CLOSE)
	var idle := _enemy(SOLDIER, 0)
	assert_float(idle.attack.strike_progress()).is_equal(0.0)
	assert_bool(idle.attack.is_flashing(9.0)).is_false()


func test_hell_counter_glow_ends_before_the_flash() -> void:
	EnemyAttack.clock = func() -> float: return 0.0
	for mode in [0, 2]:
		var e := _late(mode, 0.45, true)
		e.set_meta(BossCounter.UNTIL, 0.5)
		assert_object(BossCounter.glow(e)).is_equal(BossCounter.DATA.body_glow)
		e.attack._timer = 0.38
		assert_bool(BossCounter.glow(e) == Color.WHITE).is_equal(mode == 2)
		assert_bool(e.attack.is_flashing(TellShowData.get_default().flash_time)).is_false()  # 사이에 어두운 틈
		assert_bool(BossCounter.open_now(e)).is_true()  # 받아침 판정은 그대로


## 필살 답·기꺾 창의 몸빛은 그 창이 답이다: 지옥에서도 끝까지 켜지고 치기 직전 번쩍임·떨림이 끼어들지 않는다.
func test_hell_pilsal_window_glow_wins_over_the_flash() -> void:
	EnemyAttack.clock = func() -> float: return 0.0
	var e := _late(2, 0.2, true)
	BossCounter.flash(e, 0.4)
	assert_object(EnemySprite.flash_color(e)).is_equal(Color(e.data.sprite_tint * BossCounter.DATA.body_glow, 1.0))
	assert_float(EnemySprite.windup_shake(e)).is_equal(0.0)


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	p.health.max = 100
	p.health.current = 100
	return p


func _field() -> Array:
	var p := _player()
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		cam = Camera2D.new()
		p.add_child(cam)
	cam.make_current()
	cam.reset_smoothing()
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.target = p
	sp.horde_enabled = false
	add_child(sp)
	sp.set_process(false)
	sp.set_physics_process(false)
	return [p, sp]


## 정예의 이어치기처럼 거리를 안 보는 시작도 화면 밖에서는 열리지 않는다. 화면 안에서는 그대로.
func test_melee_does_not_start_off_the_screen() -> void:
	var f := _field()
	var p: Player = f[0]
	var sp: EnemySpawner = f[1]
	var far := Vector2(sp.view_half().x + 200.0, 0.0)
	assert_bool(far.is_finite()).is_true()
	for mode in 3:  # 보통·어려움·지옥 모두
		var e := _enemy(SOLDIER, mode, sp)
		e.attack._chained = true
		assert_bool(e.attack.begin_windup(p.global_position + far, p)).is_false()
		assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
		assert_bool(e.attack._chained).is_true()  # 바로 화면에 들어오면 이어서 친다
		e.attack._since_strike = 5.0
		assert_bool(e.attack.begin_windup(p.global_position + far, p)).is_false()
		assert_bool(e.attack._chained).is_false()  # 오래 묵으면 버린다
		assert_bool(e.attack.begin_windup(p.global_position + Vector2(100, 0), p)).is_true()
		e.attack.cancel()


## 적장의 돌진·찌르기는 가장자리에 걸친 자리(24px 밖~안쪽 20px)에서도 시작하지 않는다: 몸이 보인 뒤에. 다른 근접·졸병은 전처럼.
func test_commander_rush_waits_until_the_body_shows() -> void:
	var f := _field()
	var p: Player = f[0]
	var sp: EnemySpawner = f[1]
	var edge := CameraView.center(sp.get_viewport().get_camera_2d()) + Vector2(sp.view_half().x, 0.0) if sp.get_viewport().get_camera_2d() else p.global_position + Vector2(sp.view_half().x, 0.0)
	var inset := Enemy.ai_data().rush_screen_inset
	for mode in 3:
		for kind: int in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.SLAM]:
			for who: EnemyData in [load("res://data/enemies/fg_rider.tres"), SOLDIER]:
				var e := _enemy(who, mode, sp)
				var d := e.attack.data.duplicate() as EnemyAttackData
				d.kind = kind
				d.damage = 10
				d.leap = false
				d.marks = null
				e.attack.data = d
				var rush := who != SOLDIER and kind != EnemyAttackData.Kind.SLAM
				var why := "%s %d %d" % [who.id, mode, kind]
				assert_bool(PocketGuard.shot_ok(edge + Vector2(10, 0), e)).override_failure_message(why).is_equal(not rush)
				assert_bool(PocketGuard.shot_ok(edge - Vector2(inset - 5.0, 0), e)).override_failure_message(why).is_equal(not rush)
				assert_bool(PocketGuard.shot_ok(edge - Vector2(inset + 5.0, 0), e)).override_failure_message(why).is_true()


func test_who_may_still_start_off_the_screen() -> void:
	var e := _enemy(SOLDIER, 0)
	assert_bool(PocketGuard.free_offscreen(e)).is_false()
	for k: String in ["leap", "land_behind"]:
		var d := e.attack.data.duplicate() as EnemyAttackData
		d.set(k, true)
		e.attack.data = d
		assert_bool(PocketGuard.free_offscreen(e)).override_failure_message(k).is_true()
	var marks_only := SOLDIER.attack.duplicate() as EnemyAttackData
	marks_only.marks = BossMarkData.new()
	marks_only.radius = 0.0
	e.attack.data = marks_only
	assert_bool(PocketGuard.free_offscreen(e)).is_true()
	var call_only := SOLDIER.attack.duplicate() as EnemyAttackData
	call_only.damage = 0
	e.attack.data = call_only
	assert_bool(PocketGuard.free_offscreen(e)).is_true()


## 가장자리 표시: 화면 밖 근접도 영웅이 맞을 자리에 서 있으면 뜬다.
func test_edge_mark_for_melee_only_when_it_reaches_the_hero() -> void:
	var p: Node2D = auto_free(Node2D.new())
	add_child(p)
	await get_tree().process_frame  # 앞 시험의 카메라가 빠진 뒤
	var world := get_viewport().get_canvas_transform().affine_inverse()  # 화면 자리 → 전장 자리
	p.global_position = world * Vector2(200, 200)
	var cue: OffscreenShotCue = auto_free(OffscreenShotCue.new())
	cue.player = p
	add_child(cue)
	cue.size = Vector2(720, 1280)
	var e := _enemy(SOLDIER, 0)
	e.global_position = world * Vector2(-300, 200)
	e.attack.data = SOLDIER.attack  # 내려찍기 (이 적은 버릇으로 돌진을 든다)
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack.target_point = p.global_position
	assert_int(cue.marks().size()).is_equal(1)
	e.attack.target_point = e.global_position
	assert_int(cue.marks().size()).is_equal(0)


## 그림자 사본: 치기 0.35초 전부터 치켜들고, 예고 소리는 내닫기 하나에 한 번. 피해·시각은 그대로.
func test_shadow_copy_raises_and_sounds_before_it_strikes() -> void:
	var p := _player()
	var e := _enemy(SHADOW, 2)
	e.target = p
	var m := ShadowMirror.attach(e, SHADOW.mirror_copy)
	m.set_physics_process(false)
	m._physics_process(0.01)
	var hp := p.health.current
	m._on_dash_ended()
	var seen: Array = []
	for i in 80:
		m._physics_process(0.01)
		seen.append(m._cue)
	assert_int(m.cues).is_equal(1)
	assert_float(seen[30]).is_equal(0.0)  # 아직 0.39초 남음
	assert_float(seen[40]).is_greater(0.0)
	assert_float(seen[65]).is_greater(seen[40])
	assert_float(seen[79]).is_equal(0.0)  # 친 뒤
	assert_int(hp - p.health.current).is_equal(SHADOW.mirror_copy.damage)


## 잇달아 내달아도 하나하나 제 0.35초 전에 소리가 난다 (독립 검토: 앞 내닫기가 칠 때까지 뒤 것의 소리가 밀리던 것).
func test_shadow_copy_cues_every_dash_in_time() -> void:
	for gap: int in [12, 25]:
		var p := _player()
		var e := _enemy(SHADOW, 2)
		e.target = p
		var m := ShadowMirror.attach(e, SHADOW.mirror_copy)
		m.set_physics_process(false)
		m._physics_process(0.01)
		var at: Array = []
		for i in 100:
			if i == 0 or i == gap:
				m._on_dash_ended()
			var was := m.cues
			m._physics_process(0.01)
			if m.cues > was:
				at.append(i)
		assert_int(at.size()).override_failure_message(str(at)).is_equal(2)  # 둘 다 첫 것이 치기 전이라 소리도 둘
		assert_int(at[0]).is_between(34, 37)
		assert_int(at[1] - at[0]).is_between(gap - 1, gap + 1)


func test_shadow_copy_is_quiet_when_the_hero_is_far_or_just_hit() -> void:
	var p := _player()
	var e := _enemy(SHADOW, 2)
	e.target = p
	var m := ShadowMirror.attach(e, SHADOW.mirror_copy)
	m.set_physics_process(false)
	m._physics_process(0.01)
	m._on_dash_ended()
	p.global_position += Vector2(400, 0)
	for i in 50:
		m._physics_process(0.01)
	assert_int(m.cues).is_equal(0)
	assert_float(m._cue).is_greater(0.0)  # 몸짓은 보인다
	m._cd = 5.0
	m._physics_process(0.01)
	assert_float(m._cue).is_equal(0.0)


func test_shadow_copy_sound_follows_the_difficulty() -> void:
	assert_str(String(ShadowMirror.cue_sfx(0))).is_equal("e_windup")
	assert_str(String(ShadowMirror.cue_sfx(1))).is_equal("e_windup")
	assert_str(String(ShadowMirror.cue_sfx(2))).is_empty()  # 지옥: 예고 소리 없음 (사용자 37), 치켜드는 몸짓만
