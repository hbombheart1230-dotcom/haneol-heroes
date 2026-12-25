extends GdUnitTestSuite
## 협공의 난이도 사다리 (사용자 12-25 "협공도 보통 어려움 지옥에 따라 다르고 어렵게", FoePairLadder): 앞뒤 가위.
## 보통 두 박자 · 어려움 = 뒤가 내린 자리로 · 지옥 = 세 번째가 다른 꼴로 + 졸병 줄이 한쪽만. 어느 난이도든 걸어서 끝까지 피할 길이 있다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const WALK := 216.0  # 치면서 걷는 느린 빠르기
const REACT := 0.35
const DUOS := [["waegun_captain", "silla_spear"], ["fg_forest_brave", "fg_rider"], ["cc_mantis_captain", "silla_spear"], ["my_raid_warrior", "ny_ironclad_elite"]]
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
	pairs.only = PINCER


func after_test() -> void:
	FoeHunt.stop()
	BossSim.reset_globals()


func _foe(id: String, at: Vector2, mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


## 협공 하나를 끝까지. moves번째 예고까지만 피한다 (예고를 보고 0.35초 뒤 가장 가까운 밖으로 걷는다, 졸병 줄은 못 지나감).
## [예고 수, 맞은 수, 예고 종류들, 겹친 예고가 있었나, 줄이 섰을 때 빈 쪽에 졸병이 없었나, 숨은 예고가 있었나]
func _play(duo: Array, mode: int, dodges: int, grunts: int = 0) -> Array:
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	pairs.herder = null
	pairs.waiter = null
	pairs.done = 0
	pairs.delayed = 0
	pairs.dazed = []
	player.global_position = Vector2.ZERO
	var a := _foe(duo[0], Vector2(0, -300), mode)
	var b := _foe(duo[1], Vector2(260, -180), mode)
	for i in grunts:
		_foe("waegun_soldier", Vector2.from_angle(TAU * i / grunts) * 240.0, mode)
	pairs.pair(a, b)
	var kinds: Array = []
	var hits := 0
	var both := false
	var clear := true
	var lined := false
	var hidden := false
	var serial := {}
	var strikes := {}
	var way := Vector2.ZERO
	var since := 0.0
	for i in 60 * 16:
		pairs.tick(DT)
		var tells := 0
		since += DT
		for c in sp.get_children():
			var e := c as Enemy
			if e == null:
				continue
			if e.has_meta(FoePairMoves.GOAL):
				e.global_position += FoePairMoves.walk(e) * DT
			if e != a and e != b:
				continue
			e.attack.tick(DT, e.global_position, player)
			var mine: bool = e.attack.data.has_meta(FoePairs.MINE)
			if e.attack.state == EnemyAttack.State.WINDUP and mine:
				tells += 1
				if serial.get(e, -1) != e.attack.windup_serial:
					serial[e] = e.attack.windup_serial
					kinds.append(int(e.attack.data.kind))
					since = 0.0
					way = Vector2.ZERO
				if kinds.size() > 1 and mode > 0 and not TellShowData.get_default().floor_visible(e.attack, mode):
					hidden = true
				if since >= REACT and kinds.size() <= dodges and e.attack.contains(player.global_position) and way == Vector2.ZERO:
					way = _way_out(e.attack)
				if since >= REACT and way != Vector2.ZERO and _near(e.attack, player.global_position):
					player.global_position += way * WALK * DT
			if e.attack.strikes != strikes.get(e, 0):
				strikes[e] = e.attack.strikes
				hits += int(mine and e.attack.contains(player.global_position))  # 무적·체력과 상관없이 친 순간 그 안에 있었나
		both = both or tells > 1
		if pairs.step == FoePairs.Step.AMBUSH and pairs.open_side != Vector2.ZERO:
			lined = true
			for c in sp.get_children():
				var o := c as Enemy
				if o and o != a and o != b:
					var off := o.global_position - pairs.spot
					clear = clear and not (off.dot(pairs.open_side) > 40.0 and off.length() < 240.0)
		if pairs.done > 0 or pairs.delayed > 0:
			break
	assert_int(pairs.done).override_failure_message("%s 난이도 %d: 협공이 끝난다 (미룸 %d, 차례 %s)" % [str(duo), mode, pairs.delayed, FoePairs.Step.keys()[pairs.step]]).is_equal(1)
	return [kinds.size(), hits, kinds, both, clear, hidden, lined]


## 예고 가장자리에서 한 걸음 더 (몸 반지름만큼) 나갈 때까지 걷는다.
func _near(a: EnemyAttack, at: Vector2) -> bool:
	for i in 8:
		if a.contains(at + Vector2.from_angle(TAU * i / 8.0) * 12.0):
			return true
	return false


func _way_out(a: EnemyAttack) -> Vector2:
	var best := INF
	var out := Vector2.ZERO
	for i in 16:
		var dir := a.aim_dir.rotated(TAU * i / 16.0)
		if pairs.open_side != Vector2.ZERO and dir.dot(pairs.open_side) < -0.4:
			continue  # 줄이 막은 쪽
		if a.data.kind == EnemyAttackData.Kind.THRUST and absf(dir.dot(a.aim_dir)) > 0.1:
			continue  # 줄은 옆으로 (뒤로 물러나면 뒤의 찌르기에 걸린다)
		var px := 0.0
		while px < 400.0 and a.contains(player.global_position + dir * px):
			px += 6.0
		if px < best:
			best = px
			out = dir
	return out


func test_more_beats_not_shorter_tells() -> void:
	for duo: Array in DUOS:
		assert_int(_play(duo, 0, 9)[0]).override_failure_message("보통 두 박자 %s" % str(duo)).is_equal(2)
		assert_int(_play(duo, 1, 9)[0]).override_failure_message("어려움 두 박자 %s" % str(duo)).is_equal(2)
		var hell := _play(duo, 2, 9)
		assert_array(hell[2]).override_failure_message("지옥 세 박자, 셋째는 다른 꼴 %s %s" % [str(duo), str(hell)]).is_equal([EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.CONE])
		for e: Enemy in [pairs.herder, pairs.waiter]:
			assert_float(e.attack.hold_left).override_failure_message("세 박자 뒤는 때릴 틈").is_greater(pairs.data.moves[PINCER].third_open - 0.1)


## 걷기만으로도 (내닫기 두 번보다 좁은 조건) 끝까지 안 맞는다: 네 짝 × 세 난이도, 지옥은 졸병 줄이 있어도.
func test_there_is_always_a_way_out_on_foot() -> void:
	for duo: Array in DUOS:
		for mode in 3:
			var r := _play(duo, mode, 9, 8 if mode == 2 else 0)
			assert_int(r[1]).override_failure_message("%s 난이도 %d: 걸어서 피하는데 맞음 %s" % [str(duo), mode, str(r)]).is_equal(0)
			assert_bool(r[3]).override_failure_message("예고는 하나씩").is_false()
			assert_bool(r[5]).override_failure_message("다시 겨눈 것·셋째는 바닥 예고가 처음부터").is_false()


## 난이도마다 한 번씩 더 움직여야 한다: 덜 움직이면 그 다음 것에 맞는다.
func test_each_step_asks_one_more_move() -> void:
	for duo: Array in DUOS:
		assert_int(_play(duo, 0, 1)[1]).override_failure_message("보통: 한 번 비키면 둘 다 빗나감 %s" % str(duo)).is_equal(0)
		assert_int(_play(duo, 1, 1)[1]).override_failure_message("어려움: 한 번만 비키면 둘째에 맞음 %s" % str(duo)).is_equal(1)
		assert_int(_play(duo, 2, 2)[1]).override_failure_message("지옥: 두 번만 비키면 셋째에 맞음 %s" % str(duo)).is_equal(1)


func test_the_grunt_lane_shuts_one_side_and_leaves_the_other_open() -> void:
	_play(DUOS[0], 1, 9, 8)
	assert_vector(pairs.open_side).is_equal(Vector2.ZERO)
	var r := _play(DUOS[0], 2, 9, 8)
	assert_bool(r[6]).override_failure_message("협공 중에 줄이 섰다").is_true()
	assert_bool(r[4]).override_failure_message("비운 쪽에 졸병이 없다").is_true()
	var n := 0
	for c in sp.get_children():
		if c is Enemy and c != pairs.herder and c != pairs.waiter:
			n += 1
			assert_bool(c.has_meta(FoePairMoves.GOAL) or c.has_meta(FoePairLadder.LANE)).override_failure_message("끝나면 줄을 푼다").is_false()
	assert_int(n).override_failure_message("졸병 수 그대로").is_equal(8)
	pairs.move = pairs.data.moves[PINCER]
	pairs.axis = Vector2.UP
	FoePairLadder.line_up(pairs, player)
	assert_vector(pairs.open_side).is_not_equal(Vector2.ZERO)
	sp.arena_rect = Rect2(player.global_position - Vector2(100, 400), Vector2(200, 800))
	FoePairLadder.line_up(pairs, player)
	assert_vector(pairs.open_side).override_failure_message("양옆이 다 좁으면 줄을 안 세운다").is_equal(Vector2.ZERO)


## 뒤로 돈 쪽이 쏘는 적이면: 어려움부터 내린 자리로 겨눈다. 내닫는 중에는 겨누지 않는다.
func test_a_shooter_aims_at_where_the_hero_landed() -> void:
	_shooter(1)


func test_a_shooter_keeps_the_first_line_on_normal() -> void:
	_shooter(0)


func _shooter(mode: int) -> void:
	var a := _foe("yodong_rider", Vector2(0, -300), mode)
	var b := _foe("yodong_archer", Vector2(260, -200), mode)
	pairs.pair(a, b)
	_until(FoePairs.Step.HERD, a, b)
	player.global_position += Vector2(110, 0)
	if mode == 1:
		_until(FoePairs.Step.TURN, a, b)
		player._dash_time_left = 0.1
		for i in 20:
			_step(a, b)
		assert_int(pairs.step).override_failure_message("내닫는 동안은 기다린다").is_equal(FoePairs.Step.TURN)
		player._dash_time_left = 0.0
	_until(FoePairs.Step.AMBUSH, a, b)
	var want := player.global_position if mode == 1 else pairs.spot
	assert_float(absf(b.attack.aim_dir.angle_to(b.global_position.direction_to(want)))).override_failure_message("난이도 %d" % mode).is_less(0.06)
	_until(FoePairs.Step.REST, a, b)  # 겨누는 도중에 끝내면 예고 그림 노드가 남는다


func _step(a: Enemy, b: Enemy) -> void:
	pairs.tick(DT)
	for e: Enemy in [a, b]:
		if e.has_meta(FoePairMoves.GOAL):
			e.global_position += FoePairMoves.walk(e) * DT
		e.attack.tick(DT, e.global_position, player)


func _until(step: FoePairs.Step, a: Enemy, b: Enemy) -> void:
	for i in 60 * 12:
		if pairs.step == step:
			return
		_step(a, b)
	assert_int(pairs.step).is_equal(step)


## 깨는 보람: 지옥에서는 남은 적장 모두 더 오래 휘청인다.
func test_breaking_pays_more_in_hell() -> void:
	pairs.only = SHIELD
	for mode: int in [0, 2]:
		for c in sp.get_children():
			if c is Enemy:
				c.free()
		pairs.herder = null
		pairs.waiter = null
		var guard := _foe("jurchen_elite", Vector2(0, -200), mode)
		var bow := _foe("jurchen_bow_captain", Vector2(0, -380), mode)
		pairs.pair(guard, bow)
		pairs.step = FoePairs.Step.AMBUSH
		pairs.break_by_hero()
		assert_float(guard.attack.hold_left + bow.attack.hold_left).override_failure_message("난이도 %d" % mode) \
			.is_equal_approx(pairs.data.hesitate if mode == 0 else pairs.data.daze_long * 2.0, 0.25)
		assert_bool(guard.has_meta(BossPilsalAnswer.STAND)).is_equal(mode == 2)
		for i in 120:
			pairs.tick(DT)
		assert_bool(guard.has_meta(BossPilsalAnswer.STAND) or bow.has_meta(BossPilsalAnswer.STAND)).is_false()


## 협공 중이 아닐 때 하나를 쓰러뜨린 것은 지옥에서도 예전만큼만 머뭇거린다.
func test_a_kill_between_combos_is_not_a_break() -> void:
	var a := _foe("waegun_captain", Vector2(0, -200), 2)
	var b := _foe("silla_spear", Vector2(200, -200), 2)
	pairs.pair(a, b)
	a.health.current = 0
	pairs.tick(DT)
	assert_float(b.attack.hold_left).is_between(pairs.data.hesitate - 0.1, pairs.data.hesitate + 0.1)


## 셋째가 끊겨도 (받아치기 등) 때릴 틈은 그대로이고 협공은 끝난 것으로 센다.
func test_cutting_the_third_still_opens_them() -> void:
	var a := _foe("waegun_captain", Vector2(0, -300), 2)
	var b := _foe("silla_spear", Vector2(260, -180), 2)
	pairs.pair(a, b)
	_until(FoePairs.Step.THIRD, a, b)
	pairs.herder.attack.cancel()
	pairs.tick(DT)
	assert_int(pairs.done).is_equal(1)
	assert_float(pairs.herder.attack.hold_left).is_greater(pairs.data.moves[PINCER].third_open - 0.1)
	assert_bool(pairs.herder.attack.data.has_meta(FoePairs.MINE)).is_false()


## 첫 전장의 보통: 한 판에 한 번, 가장 쉬운 앞뒤 가위로.
func test_the_first_stage_on_normal_sees_the_easy_one_once() -> void:
	pairs.only = -1
	pairs.calm = true
	assert_bool(pairs.open()).is_true()
	pairs.pair(_foe("fg_rider", Vector2(0, -300), 0), _foe("yodong_rider", Vector2(260, -100), 0))
	for i in 4:
		pairs.last = i
		assert_int(FoePairMoves.pick(pairs)[2]).is_equal(PINCER)
	pairs.done = 1
	assert_bool(pairs.open()).is_false()
	FoeHunt._active = true
	assert_bool(FoePairLadder.spent(pairs)).override_failure_message("적장 사냥은 전장만 빌린다").is_false()
	FoeHunt._active = false
	pairs.done = 0
	pairs.broken = 1
	assert_bool(pairs.open()).override_failure_message("예고도 못 보고 깨진 것은 보인 것이 아니다").is_true()
	var a := pairs.herder
	var b := pairs.waiter
	for i in 60 * 40:  # 같은 짝이 살아 있어도 한 번뿐
		_step(a, b)
	assert_int(pairs.done).is_equal(1)
	pairs.calm = false
	assert_bool(pairs.open()).is_true()


## 영웅이 옆으로 비켜 화면이 따라가도 뒤에 치는 쪽이 화면 안으로 따라와 둘째가 나온다.
func test_the_second_follows_into_view() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	var a := _foe("waegun_captain", Vector2(0, -300), 1)
	var b := _foe("silla_spear", Vector2(260, -180), 1)
	pairs.pair(a, b)
	_until(FoePairs.Step.HERD, a, b)
	var half := sp.view_half()
	b.global_position = Vector2(-half.x + 10.0, 200)
	while pairs.step == FoePairs.Step.HERD:
		player.global_position.x += 200.0 * DT
		cam.global_position = player.global_position
		cam.force_update_scroll()
		_step(a, b)
	_until(FoePairs.Step.AMBUSH, a, b)
	assert_int(FightSense.on_screen(sp, b.global_position)).is_not_equal(0)
	assert_int(pairs.delayed).is_equal(0)


## 외칠 채비: 쉼이 끝나기 직전 1초는 준비된 제 공격을 시작하지 않고, 멍하니 서지 않고 서로 벌어지며 걷는다. 외침은 제때 (첫 4초 그대로).
func test_both_get_ready_while_moving_apart() -> void:
	pairs.only = -1
	var a := _foe("waegun_captain", Vector2(0, -110), 2)
	var b := _foe("waegun_captain", Vector2(90, -90), 2)
	pairs.pair(a, b)
	var t := 0.0
	while pairs.left > pairs.data.ready_time + 0.05:
		for e: Enemy in [a, b]:
			e.attack.hold(0.1)
		_step(a, b)
		t += DT
		assert_bool(a.has_meta(FoePairMoves.GOAL)).is_false()
	for e: Enemy in [a, b]:
		e.attack._cooldown = 0.0
	var was := absf(a.global_position.angle_to(b.global_position))
	var from := [a.global_position, b.global_position]
	var walked := [0.0, 0.0]
	while pairs.step == FoePairs.Step.REST and t < 6.0:
		_step(a, b)
		t += DT
		for i in 2:
			walked[i] += ([a, b][i] as Enemy).global_position.distance_to(from[i])
			from[i] = ([a, b][i] as Enemy).global_position
		assert_int(a.attack.state).is_equal(EnemyAttack.State.READY)
		assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)
	assert_float(t).override_failure_message("외침은 제때").is_equal_approx(pairs.data.first_wait, 0.1)
	assert_float(absf(a.global_position.angle_to(b.global_position))).override_failure_message("서로 벌어진다").is_greater(was + 0.5)
	for i in 2:
		assert_float(walked[i]).override_failure_message("서 있지 않는다").is_greater(60.0)


## 채비는 오래 붙잡지 않는다: 못 외치면 풀리고, 영웅이 멀면 시작도 안 한다.
func test_getting_ready_lets_go() -> void:
	var a := _foe("waegun_captain", Vector2(0, -200), 2)
	var b := _foe("waegun_captain", Vector2(90, -200), 2)
	pairs.pair(a, b)
	pairs.left = 0.5
	FoePairHerd.get_ready(pairs, player)
	assert_bool(a.has_meta(FoePairMoves.GOAL)).is_true()
	pairs.left = -pairs.data.ready_max - 0.1
	FoePairHerd.get_ready(pairs, player)
	assert_bool(a.has_meta(FoePairMoves.GOAL) or b.has_meta(FoePairMoves.GOAL)).is_false()
	pairs.left = 0.5
	player.global_position = Vector2(0, 900)
	FoePairHerd.get_ready(pairs, player)
	assert_bool(a.has_meta(FoePairMoves.GOAL)).is_false()
