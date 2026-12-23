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
	assert_bool(b.has_meta(PilsalSlumpIn.MOVED)).is_false()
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
