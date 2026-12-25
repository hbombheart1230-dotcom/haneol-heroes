extends GdUnitTestSuite
## 협공 사다리의 나머지 세 종류 (메인 12-25, FoePairLadder): 방패와 활 · 번갈아 돌진 · 몰고 기다렸다 치기.
## 어려움 = 둘째가 영웅이 간 쪽을 봄 · 지옥의 셋째는 저마다 다른 답 (때려서 끊기 · 옆으로 돌기 · 파고들기).
## 어느 것이든 예고는 하나씩, 반응 0.35초 뒤 걷기와 내닫기 두 번 안에 끝까지 안 맞는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const WALK := 216.0
const REACT := 0.35
const DASH_PX := 200.0
const DUOS := {
	1: [["jurchen_elite", "jurchen_bow_captain"]],
	2: [["fg_rider", "gu_yan_rider"], ["yodong_rider", "fg_rider"]],
	3: [["waegun_captain", "silla_spear"], ["fg_forest_brave", "fg_rider"], ["waegun_captain", "waegun_gunner_captain"]],
}
enum { PINCER, SHIELD, RUSH, HERD }

var player: Player
var sp: EnemySpawner
var pairs: FoePairs


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 9999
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


func after_test() -> void:
	FoeHunt.stop()
	BossSim.reset_globals()


func _foe(id: String, at: Vector2, mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func _set_up(kind: int, duo: Array, mode: int) -> Array:
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	pairs.herder = null
	pairs.waiter = null
	pairs.done = 0
	pairs.broken = 0
	pairs.delayed = 0
	pairs.dazed = []
	pairs._text_wave = -99  # 깨짐은 한 물결에 한 번만 알린다
	pairs.only = kind
	player.global_position = Vector2.ZERO
	var a := _foe(duo[0], Vector2(140, -300), mode)
	var b := _foe(duo[1], Vector2(-40, -380), mode)
	pairs.pair(a, b)
	return [a, b]


func _step() -> void:
	pairs.tick(DT)
	for c in sp.get_children():
		var e := c as Enemy
		if e == null:
			continue
		if e.has_meta(FoePairMoves.GOAL):
			e.global_position += FoePairMoves.walk(e) * DT
		e.attack.tick(DT, e.global_position, player)


func _until(step: FoePairs.Step) -> void:
	for i in 60 * 16:
		if pairs.step == step:
			return
		_step()
	assert_int(pairs.step).override_failure_message("차례 %s에 못 감 (지금 %s, 미룸 %d)" % [FoePairs.Step.keys()[step], FoePairs.Step.keys()[pairs.step], pairs.delayed]).is_equal(step)


## 그 자리에 있으면 맞나 (몸까지). 쏘기는 줄에서 잰다.
func _danger(a: EnemyAttack, at: Vector2) -> bool:
	if a.is_shoot():
		var off := at - a.aim_origin
		return off.dot(a.aim_dir) > 0.0 and absf(off.cross(a.aim_dir)) < a.data.projectile_radius + player.body_radius
	for i in 8:
		if a.contains(at + Vector2.from_angle(TAU * i / 8.0) * 12.0):
			return true
	return a.contains(at)


## 가장 가까운 밖 [쪽, 거리].
func _way_out(a: EnemyAttack) -> Array:
	var best := [Vector2.ZERO, INF]
	for i in 16:
		var dir := a.aim_dir.rotated(TAU * i / 16.0)
		var px := 0.0
		while px < 500.0 and _danger(a, player.global_position + dir * px):
			px += 6.0
		if px < best[1]:
			best = [dir, px]
	return best


## 협공 하나를 끝까지 피한다: 예고 (따라 겨누면 굳은 것)를 보고 0.35초 뒤 가까운 밖으로 걷고, 걸어서 늦으면 내닫는다.
## [예고 수, 맞은 수, 내닫은 수, 겹친 예고가 있었나, 다시 겨눈 것·셋째의 바닥 예고가 숨었나]
func _play(kind: int, duo: Array, mode: int) -> Array:
	_set_up(kind, duo, mode)
	var tells := 0
	var hits := 0
	var dashes := 0
	var both := false
	var hidden := false
	var serial := {}
	var strikes := {}
	var since := 0.0
	var dash_left := 0.0
	var way := Vector2.ZERO
	for i in 60 * 20:
		if pairs.step == FoePairs.Step.REST:  # 외치기 전 제 공격은 여기서 안 본다
			for e: Enemy in [pairs.herder, pairs.waiter]:
				e.attack.hold(0.1)
		_step()
		var up: Array[EnemyAttack] = []
		for e: Enemy in [pairs.herder, pairs.waiter]:
			var at := e.attack
			var mine: bool = at.data.has_meta(FoePairs.MINE) or at.is_shoot()
			if at.state == EnemyAttack.State.WINDUP and mine:
				up.append(at)
			if at.strikes != int(strikes.get(e, 0)):
				strikes[e] = at.strikes
				hits += int(mine and _danger(at, player.global_position))
		both = both or up.size() > 1
		if not up.is_empty():
			var a := up[0]
			if serial.get(a, -1) != a.windup_serial:
				serial[a] = a.windup_serial
				tells += 1
				since = 0.0
				way = Vector2.ZERO
			if a.data.track == null or a.has_meta(AttackTrack.LOCKED):
				since += DT
			if tells > 1 and mode > 0 and kind != RUSH or tells > 2:
				hidden = hidden or not TellShowData.get_default().floor_visible(a, mode)
			if since >= REACT and dash_left <= 0.0 and _danger(a, player.global_position):
				var out := _way_out(a)
				way = out[0]
				if float(out[1]) > a.strike_left() * WALK - 6.0:
					dashes += 1
					dash_left = DASH_PX
		if dash_left > 0.0:
			player.global_position += way * minf(dash_left, DASH_PX / 0.14 * DT)
			dash_left -= DASH_PX / 0.14 * DT
		elif way != Vector2.ZERO and not up.is_empty() and _danger(up[0], player.global_position):
			player.global_position += way * WALK * DT
		if pairs.done + pairs.delayed + pairs.broken > 0:
			break
	assert_int(pairs.done).override_failure_message("%d %s 난이도 %d: 협공이 끝난다 (미룸 %d, 깨짐 %d, %s)" % [kind, str(duo), mode, pairs.delayed, pairs.broken, FoePairs.Step.keys()[pairs.step]]).is_equal(1)
	return [tells, hits, dashes, both, hidden]


func test_beats_grow_and_two_dashes_are_enough() -> void:
	var beats := {SHIELD: [1, 2, 3], RUSH: [2, 2, 3], HERD: [2, 2, 3]}
	for kind: int in DUOS:
		for duo: Array in DUOS[kind]:
			for mode in 3:
				var r := _play(kind, duo, mode)
				var who := "종류 %d %s 난이도 %d %s" % [kind, str(duo), mode, str(r)]
				assert_int(r[0]).override_failure_message("박자 수 " + who).is_equal(beats[kind][mode])
				assert_int(r[1]).override_failure_message("피하는데 맞음 " + who).is_equal(0)
				assert_int(r[2]).override_failure_message("내닫기 두 번 안 " + who).is_less_equal(2)
				assert_bool(r[3]).override_failure_message("예고는 하나씩 " + who).is_false()
				assert_bool(r[4]).override_failure_message("다시 겨눈 것·셋째는 바닥 예고가 처음부터 " + who).is_false()
				if mode == 2:
					for e: Enemy in [pairs.herder, pairs.waiter]:
						assert_float(e.attack.hold_left).override_failure_message("세 박자 뒤는 때릴 틈 " + who).is_greater(1.3)


## 셋째에서 물러서기만 하면: 앞뒤 가위는 피하고, 옆으로 도는 것·파고드는 것은 맞는다.
func test_each_third_asks_a_different_answer() -> void:
	var duo := {PINCER: ["waegun_captain", "silla_spear"], RUSH: ["fg_rider", "gu_yan_rider"], HERD: ["waegun_captain", "silla_spear"]}
	for kind: int in duo:
		_set_up(kind, duo[kind], 2)
		_until(FoePairs.Step.THIRD)
		var a := pairs.herder.attack
		var off := player.global_position - pairs.herder.global_position
		assert_bool(a.contains(player.global_position)).override_failure_message("종류 %d: 서 있으면 맞는다" % kind).is_true()
		var back := player.global_position + off.normalized() * WALK * (a.data.windup - REACT)
		assert_bool(a.contains(back)).override_failure_message("종류 %d: 물러서기" % kind).is_equal(kind != PINCER)
		var walk := WALK * (a.data.windup - REACT)
		if kind == RUSH:
			assert_bool(a.contains(player.global_position + off.orthogonal().normalized() * walk)).override_failure_message("옆으로 돌면 빗나감").is_false()
		if kind == HERD:
			assert_bool(a.contains(player.global_position - off.normalized() * minf(walk, off.length() - 60.0))).override_failure_message("파고들면 빗나감").is_false()
		_until(FoePairs.Step.REST)


## 방패의 셋째는 third_cut번 때리면 끊기고, 둘 다 길게 휘청인다. 그동안 몸 둘레가 깜빡인다.
func test_hitting_the_shove_cuts_it() -> void:
	_set_up(SHIELD, DUOS[SHIELD][0], 2)
	_until(FoePairs.Step.THIRD)
	var guard := pairs.herder
	_step()
	assert_bool(guard.has_meta(EnemySprite.TOLD) and guard.attack.data.has_meta(EnemySprite.CUT_ME)).is_true()
	for i in pairs.move.third_cut - 1:
		guard.health.current -= 1
		_step()
	assert_int(pairs.step).override_failure_message("하나 모자라면 안 끊김").is_equal(FoePairs.Step.THIRD)
	guard.health.current -= 1
	_step()
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(pairs.broken).is_equal(1)
	assert_int(guard.attack.state).is_equal(EnemyAttack.State.READY)
	assert_bool(guard.has_meta(EnemySprite.TOLD)).override_failure_message("끊기면 몸 둘레 빛도 꺼진다").is_false()
	assert_int(guard.z_index).is_equal(0)
	assert_bool(guard.attack.data.has_meta(FoePairs.MINE)).is_false()
	for e: Enemy in [pairs.herder, pairs.waiter]:
		assert_float(e.attack.hold_left).is_greater(pairs.data.daze_long - 0.2)
	pairs.waiter.health.current = 0
	_step()
	assert_float(pairs.daze_left).override_failure_message("휘청이는 중에 짝이 쓰러져도 짧아지지 않는다").is_greater(pairs.data.daze_long - 0.3)


## 어려움·지옥의 다시 겨눔 앞뒤에서도 방패를 휘청이게 하거나 밀치면 끊긴다 (맞는 답이 손해가 되지 않게).
func test_stun_or_push_breaks_the_second_aim_too() -> void:
	for how in 3:
		_set_up(SHIELD, DUOS[SHIELD][0], 2)
		_until(FoePairs.Step.AMBUSH)
		_until(FoePairs.Step.TURN)
		if how > 0:
			_until(FoePairs.Step.AMBUSH)
			_step()
		if how < 2:
			pairs.herder._stun_left = 0.5
		else:
			pairs.herder.apply_knockback(Vector2(600.0, 0) / maxf(pairs.herder.data.knockback_scale, 0.01))
			for i in 12:
				if pairs.step != FoePairs.Step.REST:
					_step()
		_step()
		assert_int(pairs.step).override_failure_message("경우 %d" % how).is_equal(FoePairs.Step.REST)
		assert_int(pairs.broken).override_failure_message("경우 %d: 미룬 것이 아니라 깨진 것" % how).is_equal(1)


## 방패를 돌아가면: 보통은 끊긴다. 어려움부터는 겨눔이 끊긴 뒤 간 쪽으로 한 번 더 — 밀치면 어느 난이도든 끊긴다.
func test_going_around_on_hard_draws_a_second_aim() -> void:
	for mode in 3:
		_set_up(SHIELD, DUOS[SHIELD][0], mode)
		_until(FoePairs.Step.AMBUSH)
		var bow := pairs.waiter
		player.global_position = bow.global_position + bow.global_position.direction_to(pairs.herder.global_position).orthogonal() * 260.0
		_step()
		assert_int(pairs.step).override_failure_message("난이도 %d" % mode).is_equal(FoePairs.Step.REST if mode == 0 else FoePairs.Step.TURN)
		if mode > 0:
			assert_int(pairs.broken).is_equal(0)
			_until(FoePairs.Step.AMBUSH)
			assert_float(absf(bow.attack.aim_dir.angle_to(bow.global_position.direction_to(player.global_position)))).is_less(0.1)
			assert_float(bow.attack.data.track.lock).is_equal(pairs.data.moves[SHIELD].track.lock)
			_until(FoePairs.Step.REST if mode == 1 else FoePairs.Step.THIRD)
			assert_int(pairs.broken).override_failure_message("돌아간 것만으로는 둘째가 안 끊긴다").is_equal(0)
			assert_int(pairs.delayed).is_equal(0)
		_set_up(SHIELD, DUOS[SHIELD][0], mode)
		_until(FoePairs.Step.AMBUSH)
		pairs.herder.global_position += Vector2(pairs.data.moves[SHIELD].push_px + 5.0, 0)
		_step()
		assert_int(pairs.step).override_failure_message("밀치면 끊긴다 %d" % mode).is_equal(FoePairs.Step.REST)
		assert_int(pairs.broken).is_equal(1)


## 방패와 활 사이에 서 있어도 (방패가 영웅을 비켜 도느라 제자리에 늦어도) 밀치지 않으면 둘째 겨눔이 저절로 깨지지 않는다 (독립 검토 12-26).
func test_standing_between_them_does_not_break_the_second_aim() -> void:
	for px: float in [25.0, 40.0, 60.0]:
		_set_up(SHIELD, DUOS[SHIELD][0], 1)
		_until(FoePairs.Step.AMBUSH)
		_until(FoePairs.Step.TURN)
		_until(FoePairs.Step.AMBUSH)
		var guard := pairs.herder
		var bow := pairs.waiter
		guard.global_position = bow.global_position + bow.global_position.direction_to(guard.global_position) * 310.0
		pairs.spot = guard.global_position
		pairs.axis = pairs.spot - bow.global_position
		player.global_position = guard.global_position.move_toward(bow.global_position, px)
		var far := 0.0
		for i in 60 * 3:
			if pairs.step != FoePairs.Step.AMBUSH:
				break
			_step()
			far = maxf(far, guard.global_position.distance_to(pairs.spot))
		assert_int(pairs.broken).override_failure_message("%d px (방패가 자리에서 %.0f px 늦음)" % [px, far]).is_equal(0)
		assert_int(pairs.done).is_equal(1)


## 때려서 끊는 셋째의 몸: 둘레 빛이 깜빡이고, 맞은 번쩍과 치기 직전 번쩍은 그대로 보인다.
func test_the_cut_signal_blinks_and_lets_hits_show() -> void:
	var old := EnemyAttack.clock
	var t := [0.0]
	EnemyAttack.clock = func() -> float: return t[0]
	_set_up(SHIELD, DUOS[SHIELD][0], 2)
	_until(FoePairs.Step.THIRD)
	var guard := pairs.herder
	var seen := {"둘레 빛": 0, "꺼진 틈": 0, "치기 직전 번쩍": 0}
	while pairs.step == FoePairs.Step.THIRD and guard.attack.state == EnemyAttack.State.WINDUP:
		var a := EnemySprite.flash_color(guard).a
		seen["꺼진 틈" if a <= 1.0 else "둘레 빛" if is_equal_approx(a, EnemySprite.STRIKE_BASE) else "치기 직전 번쩍"] += 1
		t[0] += DT
		_step()
	EnemyAttack.clock = old
	for key: String in seen:
		assert_int(seen[key]).override_failure_message(key).is_greater(0)


## 번갈아 돌진: 어려움부터 둘째가 영웅이 비킨 쪽에서 온다 (어느 쪽으로 비키든).
func test_the_second_rider_comes_from_the_dodged_side() -> void:
	for way: float in [1.0, -1.0]:
		_set_up(RUSH, DUOS[RUSH][0], 1)
		_until(FoePairs.Step.HERD)
		player.global_position += pairs.axis.orthogonal() * way * 110.0
		var side := FoePairLadder.dodged_side(pairs, player)
		assert_float(side).is_not_equal(0.0)
		_until(FoePairs.Step.AMBUSH)
		assert_float(signf(pairs.axis.cross(pairs.waiter.global_position - player.global_position))).override_failure_message("비킨 쪽 %s" % way).is_equal(side)
		_until(FoePairs.Step.REST)


## 외칠 채비 동안 활이 물러나 있어 방패를 세울 자리가 남는다 (가까이 왔던 활도).
func test_the_archer_keeps_room_for_the_shield() -> void:
	_set_up(SHIELD, DUOS[SHIELD][0], 2)
	var bow := pairs.waiter
	bow.global_position = Vector2(-60, -120)
	pairs.left = pairs.data.ready_time
	_until(FoePairs.Step.CALL)
	assert_float(bow.global_position.length()).is_greater(pairs.data.moves[SHIELD].room_px)
	assert_int(int(pairs.move.kind)).is_equal(FoePairMoveData.Kind.SHIELD)


## 몸 둘레 빛은 예고 도중에 미뤄지거나 깨지거나 쓰러져도 꺼진다.
func test_the_body_light_never_stays_on() -> void:
	for how in 3:
		_set_up(PINCER, ["waegun_captain", "silla_spear"], 2)
		_until(FoePairs.Step.HERD)
		_step()
		var e := pairs.herder
		assert_bool(e.has_meta(EnemySprite.TOLD)).is_true()
		match how:
			0: pairs.delay()
			1: pairs.break_by_hero()
			2:
				pairs.waiter.health.current = 0
				_step()
		assert_bool(e.has_meta(EnemySprite.TOLD)).override_failure_message("경우 %d" % how).is_false()
		assert_int(e.z_index).is_equal(0)


func test_normal_herd_is_the_old_one() -> void:
	_set_up(HERD, DUOS[HERD][0], 0)
	_until(FoePairs.Step.CALL)
	assert_object(pairs.move).is_null()
	_set_up(HERD, DUOS[HERD][0], 1)
	_until(FoePairs.Step.CALL)
	assert_object(pairs.move).is_same(pairs.data.herd_more)
	assert_str(pairs.call_text()).is_equal(pairs.data.call_text)


## 굳은 뒤 치기까지는 보통의 예고 전체보다 짧지 않다 (반응할 틈을 깎지 않는다).
func test_reaimed_tells_never_leave_less_time() -> void:
	var m := pairs.data.herd_more
	assert_float(m.second.track.lock).is_greater_equal(pairs.data.ambush.windup)
	assert_float(m.track.lock).is_greater_equal(0.65)


## 지옥의 첫 찌르기 (바닥 예고 없음): 창을 뒤로 뺀 채 0.35초 넘게 버티고, 그동안 몸 둘레 빛이 켜지고 졸병 위로 올라온다. 끝나면 제자리.
func test_the_first_thrust_in_hell_reads_from_the_body() -> void:
	for mode in 3:
		for duo: Array in [["waegun_captain", "silla_spear"], ["yodong_rider", "fg_rider"], ["fg_forest_brave", "fg_rider"]]:
			_set_up(PINCER, duo, mode)
			_until(FoePairs.Step.HERD)
			var e := pairs.herder
			var z := e.z_index if mode < 2 else 0
			var held := 0.0
			_step()
			assert_bool(e.has_meta(EnemySprite.TOLD)).override_failure_message("난이도 %d %s" % [mode, str(duo)]).is_equal(mode == 2)
			while pairs.step == FoePairs.Step.HERD:
				held += DT if BossMotion.weight(e) > 0.0 and e.attack.windup_ratio() >= BossMotionData.get_default().apex and e.attack.state == EnemyAttack.State.WINDUP else 0.0
				_step()
			assert_float(held).override_failure_message("뒤로 뺀 몸짓 %s" % str(duo)).is_greater(0.35)
			_until(FoePairs.Step.REST)
			assert_bool(e.has_meta(EnemySprite.TOLD)).is_false()
			assert_int(e.z_index).is_equal(z)
