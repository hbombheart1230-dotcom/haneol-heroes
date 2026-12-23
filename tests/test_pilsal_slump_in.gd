extends PilsalWindowRig
## 기꺾인 대장이 영웅 쪽으로 무너져 온다 (사용자 12-23): 멀면 몸 끝이 영웅에게서 slump_gap 안으로, 가까우면 제자리, 걸을 수 있는 곳 안, 닿아도 안 다침.

const SODA := preload("res://data/enemies/tsushima_pirate_chief.tres")


func _gap(b: Enemy) -> float:
	return b.global_position.distance_to(player.global_position) - b.body_radius * b.size_mult


func test_spot_is_pure() -> void:
	var none := PackedVector2Array()
	assert_vector(PilsalSlumpIn.spot(Vector2(0, -150), Vector2.ZERO, 60.0, 110.0, none)).is_equal(Vector2(0, -150))  # 이미 안
	assert_vector(PilsalSlumpIn.spot(Vector2(0, -600), Vector2.ZERO, 60.0, 110.0, none)).is_equal_approx(Vector2(0, -170), Vector2.ONE * 0.01)
	assert_vector(PilsalSlumpIn.spot(Vector2(0, -600), Vector2.ZERO, 60.0, 0.0, none)).is_equal(Vector2(0, -600))  # 끔
	var box := PackedVector2Array([Vector2(-100, -100), Vector2(100, -100), Vector2(100, 100), Vector2(-100, 100)])
	var kept := PilsalSlumpIn.spot(Vector2(0, -600), Vector2(0, 80), 60.0, 110.0, box)  # 영웅 앞 170 = y -90 (안)
	assert_bool(WalkArea.contains(box, kept)).is_true()
	var edge := PilsalSlumpIn.spot(Vector2(600, 0), Vector2(90, 0), 60.0, 110.0, box)  # 260은 밖 → 경계 안쪽으로
	assert_bool(WalkArea.contains(box, edge)).is_true()
	assert_float(edge.x).is_less(100.0)


func test_far_boss_falls_toward_the_hero() -> void:
	var b := _open(SODA)
	var d := BossPilsalAnswer.data_of(b)
	player.global_position = Vector2(0, 700)
	assert_float(_gap(b)).is_greater(d.slump_gap + 100.0)
	_solve(b)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_bool(PilsalSlumpIn.sliding(b)).is_true()
	assert_int(ContactRule.damage(b)).is_equal(0)  # 지나가며 치지 않는다
	await get_tree().create_timer(d.slump_time + 0.15).timeout
	assert_float(_gap(b)).is_less_equal(d.slump_gap + 2.0)
	assert_float(b.global_position.y).is_less(player.global_position.y)  # 영웅을 지나치지 않음
	assert_bool(PilsalSlumpIn.sliding(b)).is_false()
	_drop()


func test_near_boss_stays() -> void:
	var b := _open(SODA)
	var was := b.global_position
	_solve(b)
	assert_bool(PilsalSlumpIn.came(b)).is_false()
	assert_vector(b.global_position).is_equal(was)
	_drop()


## 무너져 오는 중에는 답 물체 반대쪽으로 밀어내지 않는다 (소다 payoff_push).
func test_payoff_does_not_push_him_back() -> void:
	var b := _open(SODA)
	var d := BossPilsalAnswer.data_of(b)
	player.global_position = Vector2(0, 700)
	_solve(b)
	PilsalPayoff.note(b, Vector2(0, 760))
	PilsalPayoff.play(b, d)
	await get_tree().create_timer(d.slump_time + 0.15).timeout
	assert_float(_gap(b)).is_less_equal(d.slump_gap + 2.0)
	_drop()


## 화면이 주어지면 몸 전체가 그 안에 (영웅이 화면 안일 때만).
func test_spot_keeps_the_body_on_screen() -> void:
	var view := Rect2(-200, -400, 400, 800)
	var to := PilsalSlumpIn.spot(Vector2(900, 0), Vector2(0, 0), 60.0, 110.0, PackedVector2Array(), view)
	assert_float(to.x).is_less_equal(140.0 + 0.01)  # 오른쪽 끝 200 - 몸 60
	assert_vector(PilsalSlumpIn.spot(Vector2(900, 0), Vector2(0, 900), 60.0, 110.0, PackedVector2Array(), view)).is_not_equal(Vector2(140, 0))  # 영웅이 화면 밖이면 안 봄


## 보상 장면이 있는 답 (소다 불길): 장면이 시작할 때부터 밀려와, 불이 닿아 기꺾일 때는 이미 영웅 앞.
func test_he_comes_with_the_scene() -> void:
	var b := _open(SODA)
	player.global_position = Vector2(0, 700)
	var keg: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	keg.health.current = 0
	keg.health.died.emit(keg)
	_step(b, 2)
	assert_bool(b.has_meta(PilsalFireRun.AT)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()
	assert_bool(PilsalSlumpIn.sliding(b)).is_true()
	assert_vector(PilsalSlumpIn.dest(b)).is_not_equal(b.global_position)
	_drop()


## 길의 졸병은 옆으로 밀려난다 (죽지 않음).
func test_troops_in_the_way_are_shoved_aside() -> void:
	var b := _open(SODA)
	player.global_position = Vector2(0, 700)
	var mob := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(8, 350))
	mob.set_physics_process(false)
	var away := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(600, 350))
	away.set_physics_process(false)
	_solve(b)
	assert_float(mob.knockback.x).is_greater(0.0)
	assert_bool(mob.health.is_dead()).is_false()
	assert_vector(away.knockback).is_equal(Vector2.ZERO)
	_drop()


func test_camera_shift_is_pure() -> void:
	var view := Rect2(0, 0, 400, 800)
	assert_vector(SlumpLook.shift(view, Rect2(100, 100, 100, 200), 130.0)).is_equal(Vector2.ZERO)
	assert_vector(SlumpLook.shift(view, Rect2(350, 100, 100, 200), 130.0)).is_equal(Vector2(50, 0))
	assert_vector(SlumpLook.shift(view, Rect2(-40, -30, 100, 200), 130.0)).is_equal(Vector2(-40, -30))
	assert_float(SlumpLook.shift(view, Rect2(900, 100, 100, 200), 130.0).length()).is_equal_approx(130.0, 0.01)


## 두 걸음: 첫 걸음이 길의 60%를 시간의 45%에, 멈칫, 나머지 — 다 합쳐 주어진 시간.
func test_two_steps_pure() -> void:
	var d := PilsalAnswerData.new()
	var s := PilsalSlumpIn.steps(Vector2.ZERO, Vector2(100, 0), 0.4, d)
	assert_int(s.size()).is_equal(3)
	assert_float(s[0].x).is_equal_approx(60.0, 0.01)
	assert_float(s[0].z).is_equal_approx(0.18, 0.001)
	assert_float(s[1].x).is_equal(s[0].x)  # 멈칫: 자리 그대로
	assert_float(s[2].x).is_equal_approx(100.0, 0.01)
	assert_float(s[0].z + s[1].z + s[2].z).is_equal_approx(0.4, 0.001)


## 비틀거림: 첫 걸음 끝에 한쪽, 둘째 걸음에 반대쪽, 끝에서는 옆 기울임 없이 앞으로 숙임. 걸음마다 한 번 닿음.
func test_stagger_pose_pure() -> void:
	assert_vector(SlumpStagger.pose(0.0, 0.45, 0.15)).is_equal(Vector2.ZERO)
	assert_float(SlumpStagger.pose(0.45, 0.45, 0.15).x).is_equal_approx(1.0, 0.001)
	assert_float(SlumpStagger.pose(0.55, 0.45, 0.15).x).is_equal(1.0)  # 멈칫 동안 그대로
	assert_float(SlumpStagger.pose(0.8, 0.45, 0.15).x).is_equal_approx(-1.0, 0.001)  # 반대쪽
	assert_float(SlumpStagger.pose(0.8, 0.45, 0.15).y).is_equal_approx(0.0, 0.001)
	var end := SlumpStagger.pose(1.0, 0.45, 0.15)
	assert_float(end.x).is_equal_approx(0.0, 0.001)
	assert_float(end.y).is_equal_approx(1.0, 0.001)  # 앞으로 무너짐
	assert_int(SlumpStagger.landed(0.4, 0.5, 0.45)).is_equal(1)
	assert_int(SlumpStagger.landed(0.5, 0.9, 0.45)).is_equal(0)
	assert_int(SlumpStagger.landed(0.9, 1.1, 0.45)).is_equal(1)
