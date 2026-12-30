extends GdUnitTestSuite
## 영웅이 직접 치는 모습 (사용자 2026-12-08, BodyMotion): 순신 1번 4타 = 내딛어 베기(부채 파도, test_tap_shapes), 반격 = 순간이동 세 벰,
## 광개토 4타 = 뛰어올라 내리찍기. 몸 돌려 베기(SPIN)는 틀만 남아 있어 가짜 데이터로 본다.
## 그림만 바뀐다 — 플레이어 자리·피해는 그대로이고 몸 그림(PlayerView)만 돌거나 옮겨 갔다가 제자리로 온다.
## 반격 터짐 그림은 몸 밖에서 시작한다 ('튀는 효과를 몸에서 떼고'). 숫자는 데이터에서 읽는다.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")

var player: Player
var view: PlayerView
var enemies: Array = []


func before_test() -> void:
	GameTime.reset()
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2(400, 300)
	player.facing = Vector2.RIGHT
	view = PlayerView.new()
	view.name = "PlayerView"
	view.player = player
	player.add_child(view)
	view.set_physics_process(false)


func after_test() -> void:
	GameTime.reset()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ctx() -> SkillContext:
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies
	return ctx


func test_yi_data_uses_the_chosen_motions() -> void:
	var tap: BodyMotionData = YI.kit.tap.body_motion
	var counter: BodyMotionData = YI.kit.counter.body_motion
	assert_int(tap.kind).is_equal(BodyMotionData.Kind.LUNGE)
	assert_int(counter.kind).is_equal(BodyMotionData.Kind.BLINK)
	for m: BodyMotionData in [tap, counter]:
		for a in m.anims:
			assert_bool(YI.sprite_sheet.has_anim(String(a))).override_failure_message(String(a)).is_true()
	assert_int(counter.anims.size()).is_equal((YI.kit.counter as CounterSlashSkill).cuts)  # 벰마다 다른 동작 (1·2·3타)


## 반격 터짐 그림: 뒤 끝이 몸 밖, 앞 끝은 칼끝(반경)까지 그대로 닿는다.
func test_counter_burst_starts_outside_the_body() -> void:
	var s := YI.kit.counter as CounterSlashSkill
	assert_float((s.impact_ahead - s.impact_fit) * s.radius).is_greater(player.body_radius * 2.0)
	assert_float(s.impact_ahead + s.impact_fit).is_greater_equal(1.0)


func test_spin_turns_the_body_once_without_moving() -> void:
	var tap := YI.kit.tap.duplicate() as SkillDef
	tap.body_motion = BodyMotionData.new()  # SPIN 기본값 (몸 돌려 베기 견본 12-07)
	BodyMotion.on_cast(view, tap)
	assert_str(view._oneshot).is_equal(String(tap.body_motion.anims[0]))
	assert_bool(view._over_fx).is_true()  # 4타 동안 물결 위에 그린다 (hero_over_fx 그대로)
	var seen := {}
	var frames := ceili(tap.body_motion.spin_sec * Engine.physics_ticks_per_second) + 2
	for i in frames:
		seen[snappedf(view.body_look.angle(), 0.01)] = true
		assert_float(player.look_hold).is_equal(0.0)  # 적이 읽는 보는 쪽(look_dir)은 그대로 (ReadMoves 뒤 찌르기)
		await get_tree().physics_frame
	assert_int(seen.size()).is_greater_equal(tap.body_motion.spin_steps - 1)  # 거의 모든 방향을 지난다
	assert_vector(player.global_position).is_equal(Vector2(400, 300))
	assert_vector(view.position).is_equal(Vector2.ZERO)


## 순간이동: 몸 그림만 벰 쪽 blink_px 앞으로, 끝나면 제자리. 플레이어(맞는 자리)는 그대로.
func test_blink_moves_only_the_view_and_returns() -> void:
	var s := YI.kit.counter as CounterSlashSkill
	var m := s.body_motion
	var dirs := s.body_dirs(Vector2.RIGHT, s.cuts)
	BodyMotion.blink(player, s, dirs, false)  # 멈칫(blink_hold)은 실제 시간 멈춤이라 프레임 셈 시험에선 끔 (시뮬과 같게)
	assert_vector(view.position).is_equal_approx(dirs[0] * m.blink_px, Vector2(0.01, 0.01))
	assert_str(view._oneshot).is_equal(String(m.anims[0]))
	await _frames(ceili(m.blink_step * Engine.physics_ticks_per_second) + 1)
	assert_vector(view.position).is_equal_approx(dirs[1] * m.blink_px, Vector2(0.01, 0.01))
	assert_vector(player.global_position).is_equal(Vector2(400, 300))
	await _frames(ceili((m.blink_step * 2.0 + m.blink_return) * Engine.physics_ticks_per_second) + 2)
	assert_vector(view.position).is_equal_approx(Vector2.ZERO, Vector2(0.01, 0.01))
	assert_vector(BodyMotion.offset(view)).is_equal(Vector2.ZERO)


## 반격 시전이 몸을 옮기고, 피해는 그대로 (첫 벰 60/3, 합 60).
func test_counter_cast_blinks_and_keeps_damage() -> void:
	var s := YI.kit.counter as CounterSlashSkill
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = player.global_position + Vector2(200, 0)
	enemies.append(e)
	s.cast(_ctx(), 0.0)
	var want := s.body_dirs(Vector2.RIGHT, s.cuts)[0] * s.body_px()
	assert_vector(view.position).is_equal_approx(want, Vector2(0.01, 0.01))
	assert_int(e.health.max - e.health.current).is_equal(s.damage / s.cuts)
	await _frames(40)
	assert_int(e.health.max - e.health.current).is_equal(s.damage)
	assert_vector(view.position).is_equal_approx(Vector2.ZERO, Vector2(0.01, 0.01))


## 비교 스위치 끔 (body_motion 비움) = 예전 그대로: 몸이 안 옮겨 가고 안 돈다.
func test_switch_off_leaves_the_old_motion() -> void:
	var s := (YI.kit.counter as CounterSlashSkill).duplicate() as CounterSlashSkill
	s.body_motion = null
	BodyMotion.blink(player, s, s.body_dirs(Vector2.RIGHT, 3))
	assert_vector(view.position).is_equal(Vector2.ZERO)
	var t := YI.kit.tap.duplicate() as SkillDef
	t.body_motion = null
	view.play_oneshot("idle", 0.1)
	BodyMotion.on_cast(view, t)
	assert_str(view._oneshot).is_equal("idle")


## 구역 넘기처럼 그림 자리를 남이 쓰는 동안(플레이어 물리 멈춤)은 손대지 않고 우리 몫을 잊는다.
func test_move_steps_aside_while_someone_else_owns_the_view() -> void:
	BodyMotion.move(view, Vector2(50, 30))
	assert_vector(view.position).is_equal(Vector2(50, 30))
	player.set_physics_process(false)
	view.position.y = -200.0  # 구역 넘기가 높이(y)만 직접 씀
	BodyMotion.move(view, Vector2.ZERO)
	assert_vector(view.position).is_equal(Vector2(0, -200))  # 우리 x 몫은 빠지고 남이 쓴 y는 그대로
	assert_vector(BodyMotion.offset(view)).is_equal(Vector2.ZERO)


## 반격 순간이동 '나' (사용자 12-07): 벰마다 0.05초 멈칫 + 떠난 자리 먹빛 잔상 0.4초 (물빛 바닥에서 읽히게 짙은 색).
func test_counter_blink_hold_and_ink_ghost() -> void:
	var m := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.counter.body_motion
	assert_float(m.blink_hold).is_equal_approx(0.05, 0.001)
	assert_bool(m.blink_ghost).is_true()
	assert_float(m.blink_ghost_color.v).is_less(0.3)  # 먹빛
	assert_float(m.blink_ghost_life).is_greater(0.2)


## 시전이 끝난 뒤의 기술 그림 (그림자 베기의 획, 38): 그 초 동안만 몸이 그림 위로 올라오고 제자리로 돌아온다. 큰 적에 가려져 있으면 올라오지 않는다.
func test_the_body_rises_over_late_art_for_its_time() -> void:
	var feel := Feedback.feel_data()
	view._oneshot_left = 0.0
	view._over_fx = false
	for covered: bool in [true, false]:
		HeroOcclusion.hero_covered = covered
		player.art_over_left = 0.1
		PlayerSpriteLook.apply(view, 0.05, feel)
		assert_int(view.z_index).is_equal(0 if covered else feel.cast_over_fx_z)
	HeroOcclusion.hero_covered = false
	PlayerSpriteLook.apply(view, 0.06, feel)
	PlayerSpriteLook.apply(view, 0.05, feel)
	assert_int(view.z_index).is_equal(0)
