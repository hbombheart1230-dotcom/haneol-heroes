extends GdUnitTestSuite
## 협공의 종류 (사용자 12-25, FoePairMoves): 앞뒤 가위 · 방패와 활 · 번갈아 돌진. 두 적의 종류로 고르고 잇달아 같은 것을 안 한다,
## 예고는 하나씩, 걸어서 나갈 수 있다, 끊는 법 (방패를 돌아가기·밀치기·휘청)이 듣는다. 짝·외침·깨짐의 틀은 test_foe_pairs.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const WALK := 216.0  # 치면서 걷는 빠르기 (느린 쪽)
const REACT := 0.35
enum { PINCER, SHIELD, RUSH, HERD }

var player: Player
var sp: EnemySpawner
var pairs: FoePairs
var both_tell := false


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	pairs = FoePairs.attach(sp)
	pairs.set_physics_process(false)
	both_tell = false


func after_test() -> void:
	FoeHunt.stop()
	BossSim.reset_globals()


func _foe(id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


## secs 동안 (짝 → 걸음 → 공격). stop이 참이면 멈춘다.
func _run(secs: float, stop: Callable = Callable()) -> void:
	var t := 0.0
	while t < secs:
		pairs.tick(DT)
		var tells := 0
		for c in sp.get_children():
			var e := c as Enemy
			if e == null or e.health.is_dead():
				continue
			if e.has_meta(FoePairMoves.GOAL):
				e.global_position += FoePairMoves.walk(e) * DT
			e.attack.tick(DT, e.global_position, player)
			tells += int(e.attack.state == EnemyAttack.State.WINDUP)
		both_tell = both_tell or tells > 1
		t += DT
		if stop.is_valid() and stop.call():
			return


func _until(step: FoePairs.Step, secs: float = 12.0) -> void:
	_run(secs, func() -> bool: return pairs.step == step)
	assert_int(pairs.step).override_failure_message("차례 %s에 못 감 (지금 %s, 미룸 %d)" % [FoePairs.Step.keys()[step], FoePairs.Step.keys()[pairs.step], pairs.delayed]).is_equal(step)


func _kinds(times: int) -> Array:
	var out: Array = []
	for i in times:
		out.append(FoePairMoves.pick(pairs)[2])
		pairs.last = out[-1]
	return out


func test_kind_follows_the_two_foes_and_never_repeats() -> void:
	var sword := _foe("waegun_captain", Vector2(0, -300))
	var gun := _foe("waegun_gunner_captain", Vector2(200, -300))
	pairs.pair(sword, gun)
	assert_array(_kinds(4)).override_failure_message("검객 + 조총: 가위와 몰이를 번갈아").is_equal([PINCER, HERD, PINCER, HERD])
	var guard := _foe("jurchen_elite", Vector2(0, -300))
	pairs.last = -1
	pairs.pair(guard, gun)
	assert_array(_kinds(4)).override_failure_message("막는 적 + 쏘는 적: 셋을 차례로").is_equal([PINCER, SHIELD, HERD, PINCER])
	var r1 := _foe("yodong_rider", Vector2(0, -300))
	var r2 := _foe("fg_rider", Vector2(200, -300))
	pairs.last = -1
	pairs.pair(r1, r2)
	assert_array(_kinds(3)).override_failure_message("기마 둘").is_equal([PINCER, RUSH, HERD])
	pairs.last = -1
	pairs.pair(r1, gun)
	assert_bool(_kinds(6).has(RUSH)).override_failure_message("기마 하나로는 번갈아 돌진이 없다").is_false()


## 쏘는 적이 더 가까워 몰이로 섰어도 앞을 막는 쪽은 칼 든 적.
func test_shooter_never_blocks_the_front() -> void:
	var gun := _foe("waegun_gunner_captain", Vector2(0, -200))
	var gun2 := _foe("yodong_archer", Vector2(0, -300))
	pairs.pair(gun, gun2)
	assert_array(_kinds(3)).is_equal([HERD, HERD, HERD])
	var sword := _foe("waegun_captain", Vector2(0, -400))
	pairs.herder = gun
	pairs.waiter = sword
	pairs.last = -1
	pairs._choose()
	assert_object(pairs.herder).is_same(sword)
	assert_object(pairs.waiter).is_same(gun)


func test_pincer_front_then_back_one_sidestep_clears_both() -> void:
	pairs.only = PINCER
	var a := _foe("waegun_captain", Vector2(0, -300))
	var b := _foe("silla_spear", Vector2(260, -180))
	pairs.pair(a, b)
	_until(FoePairs.Step.CALL)
	_until(FoePairs.Step.HERD)
	var hero := player.global_position
	assert_float(absf((a.global_position - hero).angle_to(b.global_position - hero))).override_failure_message("하나는 앞, 하나는 뒤").is_greater(deg_to_rad(160.0))
	assert_bool(a.attack.contains(hero)).is_true()
	var side := a.attack.aim_dir.orthogonal() * (a.attack.data.width * 0.5 + 24.0)
	assert_bool(a.attack.contains(hero + side)).override_failure_message("옆으로 걸으면 앞의 짧은 침 밖").is_false()
	player.global_position = hero + side  # 옆으로 피했다
	_until(FoePairs.Step.AMBUSH)
	assert_bool(b.attack.contains(hero)).override_failure_message("뒤의 찌르기는 처음 겨눈 자리로").is_true()
	assert_bool(b.attack.contains(player.global_position)).override_failure_message("옆으로 한 번 피하면 뒤의 찌르기도 빗나간다").is_false()
	var back := hero + a.attack.aim_dir * 90.0
	assert_bool(b.attack.contains(back)).override_failure_message("뒤로 물러난 자리는 뒤의 찌르기에 걸린다").is_true()
	_until(FoePairs.Step.REST)
	assert_int(pairs.done).is_equal(1)
	assert_bool(both_tell).override_failure_message("근접 예고는 하나씩").is_false()
	assert_object(b.attack.data).is_not_same(pairs.sized(pairs.data.moves[PINCER].second, b))
	for e: Enemy in [a, b]:
		assert_bool(e.has_meta(FoePairMoves.GOAL) or e.has_meta(BossPilsalAnswer.STAND)).is_false()


## 쏘는 적이 뒤로 돌면 찌르기 대신 제 쏘기 한 발 (이어 쏘기 없음).
func test_pincer_shooter_fires_one_shot_from_behind() -> void:
	pairs.only = PINCER
	var a := _foe("yodong_rider", Vector2(0, -300))
	var b := _foe("yodong_archer", Vector2(260, -200))
	pairs.pair(a, b)
	_until(FoePairs.Step.AMBUSH, 14.0)
	assert_bool(b.attack.is_shoot()).is_true()
	assert_object(b.attack.data.follow_up).is_null()
	_until(FoePairs.Step.REST)
	assert_bool(b.attack.data.has_meta(FoePairs.MINE)).is_false()


func _shield(at: Vector2 = Vector2(0, -380)) -> Array:
	pairs.only = SHIELD
	var bow := _foe("jurchen_bow_captain", at)
	var guard := _foe("jurchen_elite", Vector2(140, -300))
	pairs.pair(guard, bow)
	_until(FoePairs.Step.CALL)
	_until(FoePairs.Step.AMBUSH)
	return [guard, bow]


func test_guard_stands_before_the_long_aim() -> void:
	var g := _shield()
	var guard: Enemy = g[0]
	var bow: Enemy = g[1]
	var to_hero := player.global_position - bow.global_position
	assert_float(absf(to_hero.angle_to(guard.global_position - bow.global_position))).override_failure_message("막는 적은 쏘는 적과 영웅 사이").is_less(deg_to_rad(30.0))
	assert_float(bow.attack.windup_left()).override_failure_message("길게 겨눈다").is_greater(1.5)
	assert_int(guard.attack.state).is_equal(EnemyAttack.State.READY)
	guard.attack._cooldown = 0.0  # 제 공격이 준비돼 있어도
	_until(FoePairs.Step.REST)
	assert_int(pairs.done).override_failure_message("가만있으면 쏜다").is_equal(1)
	assert_bool(both_tell).override_failure_message("막는 동안 막는 적은 치지 않는다").is_false()


## 방패와 활 사이가 한 몸 넘게 떨어지고, 치면서 걷는 영웅은 방패가 따라 돌아 막는다. 뛰면 앞질러 돌아간다.
func test_guard_turns_with_the_hero_but_a_run_gets_around() -> void:
	for speed: float in [240.0, 393.0]:
		var g := _shield(Vector2(0, -300))
		var guard: Enemy = g[0]
		var bow: Enemy = g[1]
		assert_float(guard.global_position.distance_to(bow.global_position)).is_greater(190.0)
		assert_float(absf(bow.global_position.x)).override_failure_message("곧장 위 (체력 막대 밑)로 물러나지 않는다").is_greater(150.0)
		var from := guard.global_position
		_run(3.0, func() -> bool:
			var off := player.global_position - bow.global_position
			player.global_position += off.orthogonal().normalized() * speed * DT
			return pairs.step == FoePairs.Step.REST)
		assert_int(pairs.done).override_failure_message("빠르기 %d" % int(speed)).is_equal(1 if speed < 300.0 else 0)
		assert_int(pairs.broken).is_equal(0 if speed < 300.0 else 1)
		if speed < 300.0:
			assert_float(guard.global_position.distance_to(from)).override_failure_message("방패가 따라 돈다").is_greater(60.0)
		before_test()


## 쏘는 적이 다시 제 공격으로 돌아온 뒤, 첫 발 없이 이어 쏘기만 나오지 않는다.
func test_no_stray_follow_up_after_the_aimed_shot() -> void:
	var g := _shield()
	var bow: Enemy = g[1]
	_until(FoePairs.Step.REST)
	_run(4.0, func() -> bool: return bow.attack.state == EnemyAttack.State.READY)
	assert_bool(bow.attack.is_chaining()).is_false()


func test_shield_is_not_chosen_beside_the_shooter() -> void:
	var bow := _foe("jurchen_bow_captain", Vector2(0, -120))
	var guard := _foe("jurchen_elite", Vector2(0, -300))
	pairs.pair(guard, bow)
	assert_bool(_kinds(6).has(SHIELD)).is_false()


## 치면서 옆으로 걷는 영웅 (260px/초)의 앞뒤에 선다. 곧장 내달려 벗어나면 (393) 짧게 쫓다 조용히 그만둔다.
func test_pincer_forms_on_a_running_hero() -> void:
	pairs.only = PINCER
	pairs.pair(_foe("waegun_captain", Vector2(0, -300)), _foe("silla_spear", Vector2(260, -180)))
	_until(FoePairs.Step.CALL)
	player.velocity = Vector2(260.0, 0)
	_run(3.0, func() -> bool:
		player.global_position += Vector2(260.0 * DT, 0)
		return pairs.step == FoePairs.Step.HERD or pairs.delayed > 0)
	assert_int(pairs.step).is_equal(FoePairs.Step.HERD)


## 외친 그 틱에 준비돼 있던 제 공격이 먼저 나가지 않는다.
func test_own_attacks_wait_from_the_shout_itself() -> void:
	for k in [PINCER, HERD]:
		pairs.only = k
		var a := _foe("waegun_captain", Vector2(0, -110))
		var b := _foe("waegun_captain", Vector2(120, 0))
		pairs.pair(a, b)
		_run(pairs.data.first_wait - 0.1)
		for e: Enemy in [a, b]:
			e.attack.cancel()
			e.attack.hold_left = 0.2
			e.attack._cooldown = 0.0
		_until(FoePairs.Step.CALL)
		for e: Enemy in [a, b]:
			assert_float(e.attack.hold_left).is_greater(0.0)
		_run(0.3)
		assert_int(a.attack.state).is_equal(EnemyAttack.State.READY)
		assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)
		a.free()
		b.free()
		pairs.herder = null
		pairs.waiter = null


## 외치는 몸짓 칸이 없는 적에게 없는 동작을 시키지 않는다 (걸음마다 오류가 났다).
func test_shout_pose_only_when_the_sheet_has_it() -> void:
	for id in ["waegun_captain", "jurchen_elite", "fg_rider", "silla_spear"]:
		var a := _foe(id, Vector2(0, -110))
		var b := _foe("waegun_captain", Vector2(120, 0))
		pairs.pair(a, b)
		FoePairLook.called(pairs, player)
		assert_bool(a.has_meta(&"pose")).is_equal(a.data.sprite_sheet.has_anim("shout"))
		a.free()
		b.free()
		pairs.herder = null
		pairs.waiter = null


## 외치기 전에 시작한 다른 적장의 예고가 끝나야 시작한다.
func test_waits_for_a_telegraph_already_up() -> void:
	pairs.only = RUSH
	var other := _foe("waegun_captain", Vector2(-300, 200))
	pairs.pair(_foe("fg_rider", Vector2(0, -300)), _foe("gu_yan_rider", Vector2(260, -100)))
	_until(FoePairs.Step.CALL)
	other.attack.state = EnemyAttack.State.WINDUP
	other.attack._timer = 1.5
	_run(1.0)
	assert_int(pairs.step).is_equal(FoePairs.Step.PLACE)
	_until(FoePairs.Step.HERD, 2.0)


func test_going_around_the_guard_cuts_the_aim() -> void:
	var g := _shield()
	var bow: Enemy = g[1]
	player.global_position = bow.global_position + bow.global_position.direction_to(g[0].global_position).orthogonal() * 260.0  # 방패 옆으로
	_run(0.05)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(pairs.done).is_equal(0)
	assert_int(pairs.broken).is_equal(1)
	assert_int(bow.attack.state).override_failure_message("겨눔이 끊긴다").is_equal(EnemyAttack.State.READY)
	assert_float(bow.attack.hold_left).override_failure_message("쏘던 적이 머뭇거린다").is_greater(pairs.data.hesitate - 0.3)


func test_pushing_or_stunning_the_guard_cuts_the_aim() -> void:
	var g := _shield()
	var guard: Enemy = g[0]
	guard.global_position += Vector2(pairs.data.moves[SHIELD].push_px + 5.0, 0)
	_run(0.05)
	assert_int(pairs.step).override_failure_message("밀치면 끊긴다").is_equal(FoePairs.Step.REST)
	_until(FoePairs.Step.CALL, 14.0)
	_until(FoePairs.Step.AMBUSH)
	assert_bool(FoePairs.steady(guard)).override_failure_message("막는 적은 협공 중에도 묶인다").is_false()
	guard._stun_left = 0.5
	_run(0.05)
	assert_int(pairs.step).override_failure_message("휘청이게 하면 끊긴다").is_equal(FoePairs.Step.REST)
	assert_int(pairs.done).is_equal(0)


func test_riders_charge_one_after_another_from_different_sides() -> void:
	pairs.only = RUSH
	var m := pairs.data.moves[RUSH]
	var a := _foe("fg_rider", Vector2(0, -300))
	var b := _foe("gu_yan_rider", Vector2(60, -330))
	pairs.pair(a, b)
	_until(FoePairs.Step.HERD)
	var dir := pairs.herder.attack.aim_dir
	var second := pairs.waiter
	assert_int(pairs.herder.attack.data.kind).is_equal(EnemyAttackData.Kind.CHARGE)
	_until(FoePairs.Step.GAP)
	var t := [0.0]
	_run(4.0, func() -> bool:
		t[0] += DT
		return pairs.step == FoePairs.Step.AMBUSH)
	assert_float(t[0]).override_failure_message("두 돌진 사이 0.8초").is_greater_equal(m.gap - 0.05)
	assert_float(absf(dir.angle_to(second.attack.aim_dir))).override_failure_message("서로 다른 각도").is_greater(deg_to_rad(m.angle_min - 5.0))
	assert_bool(both_tell).override_failure_message("돌진은 한 번에 하나").is_false()
	_until(FoePairs.Step.REST)
	assert_int(pairs.done).is_equal(1)


## 모든 예고: 한가운데 서 있어도 0.35초 뒤 걸어서 (216px/초) 나간다. 쏘기는 줄이 굳은 뒤로 셈한다.
func test_every_tell_can_be_walked_out_of() -> void:
	var ts := TellShowData.get_default()
	for m in pairs.data.moves:
		for d: EnemyAttackData in [m.first, m.second]:
			if d == null:
				continue
			var need := (d.width * 0.5 + player.body_radius) / WALK + REACT
			for level in 3:
				assert_float(ts.windup_for(d, level)).override_failure_message("%s 너비 %d: %.2f초 필요" % [m.call_text, int(d.width), need]).is_greater(need)
	for id in ["jurchen_bow_captain", "yodong_archer", "waegun_gunner_captain", "silla_archer", "noryang_ninja"]:
		var e := _foe(id, Vector2(0, -300))
		var r := FoePairs.shot_of(e).projectile_radius
		var need2 := (r + player.body_radius) / WALK + REACT
		assert_float(pairs.data.moves[SHIELD].track.lock).override_failure_message(id).is_greater(need2)
		assert_float(pairs.data.moves[PINCER].aim_time).is_greater(need2)


func test_a_foe_off_screen_starts_nothing() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.global_position = player.global_position
	var a := _foe("waegun_captain", Vector2(0, -200))
	var b := _foe("waegun_captain", Vector2(3000, 0))
	pairs.pair(a, b)
	_run(8.0)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(pairs.done).is_equal(0)


func test_no_new_pair_attack_in_the_first_stage_on_normal() -> void:
	assert_bool(pairs.data.calm(&"four_garrisons_1443", 0)).is_true()
	assert_bool(pairs.data.with_boss).is_false()


func test_path_goes_around_the_hero() -> void:
	var at := Vector2(0, 230)
	var me := Vector2(20, -230)
	var near := INF
	for i in 400:
		me += FoePairMoves.path(me, at, 120.0) * 440.0 * DT
		near = minf(near, me.length())
	assert_float(near).override_failure_message("영웅을 뚫고 가지 않는다").is_greater(110.0)
	assert_float(me.distance_to(at)).is_less(12.0)


func test_chase_keeps_up_but_never_over_the_top_speed() -> void:
	for v: Vector2 in [Vector2.ZERO, Vector2(393, 0), Vector2(1200, 0)]:
		for i in 12:
			var way := Vector2.from_angle(TAU * i / 12.0)
			var out := FoePairMoves.chase(way, v, 440.0)
			assert_float(out.length()).is_equal_approx(440.0, 0.5)
			assert_float((out - v.limit_length(418.0)).dot(way)).is_greater(0.0)


func test_shooter_never_backs_up_under_the_hud() -> void:
	for i in 24:
		var d := FoePairMoves.retreat_dir(Vector2.from_angle(TAU * i / 24.0) * 300.0)
		assert_float(d.length()).is_equal_approx(1.0, 0.001)
		assert_float(d.y).is_greater(-0.72)
		assert_float(absf(d.x)).is_less(0.72)


func test_passed_the_shield() -> void:
	var bow := Vector2(0, -300)
	var guard := Vector2(0, -205)
	assert_bool(FoePairMoves.passed(Vector2.ZERO, guard, bow, 48.0)).is_false()
	assert_bool(FoePairMoves.passed(Vector2(200, -290), guard, bow, 48.0)).is_true()
	assert_bool(FoePairMoves.passed(Vector2(0, -230), guard, bow, 48.0)).override_failure_message("방패로 곧장 걸어든 것은 돌아간 것이 아니다").is_false()
	assert_bool(FoePairMoves.passed(Vector2(0, -260), guard, bow, 48.0)).is_true()
