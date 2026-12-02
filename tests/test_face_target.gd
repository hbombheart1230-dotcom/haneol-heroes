extends GdUnitTestSuite
## 칠 때 몸을 적 쪽으로 (FaceTarget, 2026-12-02 사용자 "다른 영웅도 세종처럼 때릴 때 몹을 보게"): 근접 한 타·기술 뒤 붙잡기,
## 그림 돌리는 빠르기, 내닫기 중엔 내닫는 쪽. 값은 BasicAttackData (영웅마다 끄고 켬).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)


func test_all_four_heroes_turn_to_hit() -> void:
	for id in HEROES:
		var a := (load("res://data/heroes/%s.tres" % id) as HeroData).attack
		if a.use_ranged:
			assert_float(a.throw_face_time).override_failure_message(id).is_greater(0.0)  # 세종: 던질 때 (원래 있던 것)
		else:
			assert_float(a.strike_face_time).override_failure_message(id).is_greater(0.0)
		assert_float(a.skill_face_time).override_failure_message(id).is_greater(0.0)
		assert_float(a.face_turn_speed).override_failure_message(id).is_greater(0.0)


## 그림만 돌린다: facing(판정·겨눔)은 걷는 쪽 그대로, 그림이 볼 쪽만 친 쪽.
func test_strike_turns_only_the_picture() -> void:
	var d := BasicAttackData.new()
	d.strike_face_time = 0.3
	player.set_move_input(Vector2.LEFT)  # 왼쪽으로 걷는 중
	FaceTarget.on_strike(player, Vector2.RIGHT, d)  # 오른쪽 적을 친다
	assert_that(player.facing).is_equal(Vector2.LEFT)  # 싸움 쪽은 그대로
	assert_that(FaceTarget.shown_dir(player)).is_equal(Vector2.RIGHT)
	player.look_hold = 0.0
	assert_that(FaceTarget.shown_dir(player)).is_equal(Vector2.LEFT)


func test_off_by_data_keeps_the_old_way() -> void:
	var d := BasicAttackData.new()  # 기본값 0 = 끔
	player.set_move_input(Vector2.LEFT)
	FaceTarget.on_strike(player, Vector2.RIGHT, d)
	FaceTarget.on_skill(player, Vector2.RIGHT, [], d)
	assert_that(FaceTarget.shown_dir(player)).is_equal(Vector2.LEFT)


func test_skill_faces_aim_or_nearest_enemy() -> void:
	var d := BasicAttackData.new()
	d.skill_face_time = 0.3
	FaceTarget.on_skill(player, Vector2.UP, [], d)  # 모으기: 겨눈 쪽
	assert_that(FaceTarget.shown_dir(player)).is_equal(Vector2.UP)
	player.look_hold = 0.0
	var en := Node2D.new()
	add_child(auto_free(en))
	en.global_position = player.global_position + Vector2(-200, 0)
	FaceTarget.on_skill(player, Vector2.ZERO, [en], d)
	assert_that(FaceTarget.shown_dir(player)).is_equal(Vector2.LEFT)
	player.look_hold = 0.0
	en.global_position = player.global_position + Vector2(-2000, 0)  # 너무 멀면 그대로
	player.facing = Vector2.DOWN
	FaceTarget.on_skill(player, Vector2.ZERO, [en], d)
	assert_that(FaceTarget.shown_dir(player)).is_equal(Vector2.DOWN)


func test_turn_speed_and_dash_snap() -> void:
	var v := FaceTarget.turn(Vector2.RIGHT, Vector2.LEFT, 900.0, 0.1, false)
	assert_float(rad_to_deg(absf(Vector2.RIGHT.angle_to(v)))).is_equal_approx(90.0, 0.5)  # 0.1초에 90도
	assert_that(FaceTarget.turn(Vector2.RIGHT, Vector2.LEFT, 900.0, 0.1, true)).is_equal(Vector2.LEFT)  # 내닫기: 바로
	assert_that(FaceTarget.turn(Vector2.RIGHT, Vector2.LEFT, 0.0, 0.1, false)).is_equal(Vector2.LEFT)  # 0 = 바로
	var w := Vector2.RIGHT
	for i in 30:
		w = FaceTarget.turn(w, Vector2.UP, 900.0, 1.0 / 60.0, false)
	assert_that(w).is_equal(Vector2.UP)


func test_no_turn_while_dashing() -> void:
	var d := BasicAttackData.new()
	d.strike_face_time = 0.3
	player.request_dash(Vector2.DOWN)
	player._physics_process(1.0 / 60.0)
	if player.is_dashing():
		var f := player.facing
		FaceTarget.on_strike(player, Vector2.UP, d)
		assert_that(FaceTarget.shown_dir(player)).is_equal(f)


func test_wired_into_strike_and_skill() -> void:
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/auto_attack.gd").contains("FaceTarget.on_strike(player, _swing_dir, d)")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/skills/skill_flow.gd").contains("FaceTarget.on_skill(")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/player/player_view.gd").contains("FaceTarget.turn(")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/player/player_view_3d.gd").contains("rig.set_facing(_shown_facing")).is_true()  # 3D 영웅도 (검토 084dec3d)
