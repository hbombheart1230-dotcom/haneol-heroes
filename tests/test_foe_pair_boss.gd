extends GdUnitTestSuite
## 본편 대장전의 협공 (사용자 12-29, FoePairBoss): 어려움부터, 옆 적장이 먼저 치고 떨어진 뒤에야 대장의 찌르기 예고가 뜬다.
## 대장이 쉬는 때에만 시작하고 필살·무력화가 끼어들면 거둔다. 대장의 무력화는 막지 않는다.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]
const DT := 1.0 / 60.0
const S := EnemyAttack.State

var sp: EnemySpawner
var player: Player
var pairs: FoePairs
var boss: Enemy
var mate: Enemy
var now := 100.0


func before_test() -> void:
	FoeHunt.stop()
	BossSim.reset_globals()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 200)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	pairs = FoePairs.attach(sp)
	pairs.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


func _fight(id: String, mode: int, with_mate: bool = true) -> void:
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	sp.elite_data = st.elite
	sp.difficulty_mode = mode
	boss = sp.spawn_at(BossModePick.apply(st.boss), Vector2.ZERO)
	mate = sp.spawn_at(load("res://data/enemies/%s.tres" % BossEscort.data_of(boss).id), Vector2(150, 60)) if with_mate else null
	for x: Enemy in [boss, mate]:
		if x == null:
			continue
		x.set_physics_process(false)
		x.difficulty_mode = mode
		x.target = player
		x.attack.cancel()
		x.attack.hold_left = 0.0


func _run(secs: float, stop: Callable = Callable()) -> float:
	var t := 0.0
	while t < secs:
		pairs.tick(DT)
		for e: Variant in [boss, mate]:
			if is_instance_valid(e) and not (e as Enemy).health.is_dead() and pairs.live():
				e.attack.tick(DT, e.global_position, player)
		t += DT
		now += DT
		if stop.is_valid() and stop.call():
			break
	return t


## 협공이 끝난 뒤 secs초: 새 예고 없이 회복만 흐른다.
func _after(secs: float) -> void:
	for i in ceili(secs / DT):
		pairs.tick(DT)
		for e: Enemy in [boss, mate]:
			e.attack.hold(0.1)
			e.attack.tick(DT, e.global_position, player)
		now += DT


func _captain(at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/waegun_captain.tres"), at)
	e.set_physics_process(false)
	e.difficulty_mode = sp.difficulty_mode
	e.target = player
	e.attack.cancel()
	e.attack.hold_left = 0.0
	return e


func _clear() -> void:
	for x: Variant in [boss, mate]:
		if is_instance_valid(x):
			x.attack.cancel()
			x.free()
	pairs.herder = null
	pairs.waiter = null
	pairs.with_boss = false
	pairs.step = FoePairs.Step.REST
	pairs.done = 0
	EnemyAttack.active_windups = 0


func test_every_commander_follows_its_captain_from_hard_on() -> void:
	for id: String in STAGES:
		for mode in [1, 2]:
			_fight(id, mode)
			var note := "%s 난이도 %d" % [id, mode]
			var hits := [-1.0, -1.0, false]
			mate.global_position = Vector2(-440, 200)  # 화살이 가장 오래 나는 자리
			var second := boss.attack.strikes
			_run(12.0, func() -> bool:
				hits[2] = hits[2] or (boss.attack.state == S.WINDUP and mate.attack.state == S.WINDUP)
				if hits[0] < 0.0 and mate.attack.state == S.RECOVER:
					var d := mate.attack.data
					hits[0] = now + (440.0 / (d.projectile_speed - player.move_speed) if d.kind == EnemyAttackData.Kind.SHOOT else 0.0)
				if hits[1] < 0.0 and boss.attack.strikes > second:
					hits[1] = now
				return pairs.done > 0)
			assert_int(pairs.done).override_failure_message(note + ": 협공이 끝까지").is_equal(1)
			assert_object(pairs.waiter).override_failure_message(note + ": 대장은 늘 뒤에").is_same(boss)
			assert_bool(hits[2]).override_failure_message(note + ": 예고 둘이 함께 뜨지 않는다").is_false()
			assert_float(hits[1] - hits[0]).override_failure_message(note + ": 떨어지는 때 사이").is_greater(0.35)
			assert_float(hits[0]).override_failure_message(note).is_greater(0.0)
			assert_float(pairs.left).is_greater(FoePairs.table().boss_every(mode) - 0.5)
			_after(1.2)
			assert_bool(boss.attack.data.has_meta(FoePairs.MINE) or mate.attack.data.has_meta(FoePairs.MINE)).override_failure_message(note + ": 회복이 끝나면 둘 다 제 공격으로").is_false()
			for x: Enemy in [boss, mate]:  # 되돌린 공격의 이어치기부터 나가지 않는다
				for i in 400:
					x.attack.hold(0.1)
					x.attack.tick(DT, x.global_position, player)
					now += DT
				assert_bool(x.attack.is_chaining()).override_failure_message("%s: %s 안 친 공격의 이어치기" % [note, x.data.id]).is_false()
			_clear()


func test_never_on_normal() -> void:
	for id: String in ["yodong_402", "silla_relief_400"]:
		_fight(id, 0)
		_run(12.0)
		assert_bool(pairs.with_boss).is_false()
		assert_int(pairs.done).is_equal(0)
		_clear()


func test_only_while_the_commander_rests() -> void:
	_fight("yodong_402", 1)
	boss.set_meta(BossBreak.UNTIL, now + 9.0)  # 무력화 동안
	_run(8.0)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	boss.remove_meta(BossBreak.UNTIL)
	_run(1.0, func() -> bool: return pairs.live())
	assert_int(pairs.step).is_equal(FoePairs.Step.CALL)
	_run(2.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_int(mate.attack.state).is_equal(S.WINDUP)
	assert_bool(FoePairs.steady(mate)).is_true()
	assert_bool(FoePairs.steady(boss)).override_failure_message("대장의 무력화는 막지 않는다").is_false()
	boss.set_meta(BossBreak.UNTIL, now + 3.0)  # 끼어든 무력화: 조용히 거둔다
	_run(0.1)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(mate.attack.state).is_equal(S.READY)
	assert_int(boss.attack.state).is_equal(S.READY)
	assert_int(pairs.delayed).is_equal(1)
	assert_int(pairs.broken).is_equal(0)


func test_a_pilsal_already_started_is_not_cancelled() -> void:
	_fight("yodong_402", 1)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_int(pairs.step).is_equal(FoePairs.Step.HERD)
	boss.attack.hold_left = 0.0
	boss.attack._cooldown = 0.0
	boss.attack.begin_windup(boss.global_position, player)
	assert_int(boss.attack.state).is_equal(S.WINDUP)
	pairs._delay()
	assert_int(boss.attack.state).override_failure_message("대장의 제 공격은 거두지 않는다").is_equal(S.WINDUP)


func test_no_captain_no_pincer_and_quiet_when_the_commander_falls() -> void:
	_fight("hansan_1592", 1, false)
	_run(8.0)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	_clear()
	_fight("hansan_1592", 1)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_int(pairs.step).is_equal(FoePairs.Step.HERD)
	boss.health.current = 0
	_run(0.05)
	assert_bool(pairs.with_boss).is_false()
	assert_int(pairs.broken).override_failure_message("대장이 쓰러지면 글이 없다").is_equal(0)
	assert_int(mate.attack.state).is_equal(S.READY)


func test_the_thrust_is_one_narrow_band() -> void:
	_fight("yodong_402", 2)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.AMBUSH)
	assert_int(pairs.step).is_equal(FoePairs.Step.AMBUSH)
	assert_bool(boss.attack.data.no_lane_flanks).is_true()
	assert_float(boss.attack.data.width).is_equal_approx(FoePairs.table().ambush.width, 0.01)
	assert_bool(FoePairs.table().ambush.no_lane_flanks).override_failure_message("적장 사냥의 자료는 그대로").is_false()


## 둘째 협공에서 몰이가 바뀌고 외치는 중에 거두면: 새 몰이도 대장도 남의 공격을 받지 않는다.
func test_a_changed_captain_keeps_its_own_attack() -> void:
	_fight("yodong_402", 1)
	_run(12.0, func() -> bool: return pairs.done > 0)
	assert_int(pairs.done).is_equal(1)
	mate.health.current = 0
	mate = sp.spawn_at(load("res://data/enemies/waegun_captain.tres"), Vector2(150, 60))
	mate.set_physics_process(false)
	mate.target = player
	mate.attack.cancel()
	var own := mate.attack.data
	var lord: EnemyAttackData = null
	boss.attack.cancel()
	_run(30.0, func() -> bool: return pairs.step == FoePairs.Step.CALL)
	assert_int(pairs.step).is_equal(FoePairs.Step.CALL)
	lord = boss.attack.data
	pairs._delay()
	assert_object(mate.attack.data).is_same(own)
	assert_object(boss.attack.data).is_same(lord)


## 협공 중에 몰이를 쓰러뜨리면 다른 옆 적장이 있어도 쉼을 다 쉰다.
func test_breaking_it_earns_the_full_rest() -> void:
	_fight("yodong_402", 1)
	var other := sp.spawn_at(load("res://data/enemies/waegun_captain.tres"), Vector2(-200, 60))
	other.set_physics_process(false)
	other.target = player
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_int(pairs.step).is_equal(FoePairs.Step.HERD)
	pairs.herder.health.current = 0
	_run(0.05)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_float(pairs.left).is_greater(FoePairs.table().boss_every(1) - 1.0)
	assert_int(boss.attack.state).is_equal(S.READY)


## 대장의 찌르기가 떨어지자마자 무력화되면: 끝난 협공이다 (2초 뒤 또 오지 않는다).
func test_a_break_right_after_the_thrust_still_rests() -> void:
	_fight("yodong_402", 1)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.AMBUSH)
	assert_int(pairs.step).is_equal(FoePairs.Step.AMBUSH)
	boss.attack.cancel()
	boss.attack.strikes += 1
	boss._stun_left = 2.0
	_run(DT * 1.5)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_int(pairs.done).is_equal(1)
	assert_float(pairs.left).is_greater(FoePairs.table().boss_every(1) - 1.0)


## 전장 장치의 예고가 떠 있으면 시작하지 않는다.
func test_it_waits_for_the_stage_hazard() -> void:
	_fight("yodong_402", 1)
	var hz: StageHazards = auto_free(StageHazards.new())
	add_child(hz)
	hz.add_to_group(StageHazards.GROUP)
	var gun: FakeHazard = auto_free(FakeHazard.new())
	gun.clock = HazardClock.new(StageHazardData.new())
	gun.clock.warn = 0.5
	hz.add_child(gun)
	assert_bool(gun.clock.warning()).is_true()
	_run(12.0, func() -> bool: return pairs.step != FoePairs.Step.REST)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	gun.clock.warn = -1.0
	_run(6.0, func() -> bool: return pairs.step != FoePairs.Step.REST)
	assert_int(pairs.step).is_equal(FoePairs.Step.CALL)


## 지옥은 바닥 표시가 없는 난이도지만, 열두 대장의 이 동작은 곧은 찌르기로 안 읽히니 협공의 띠만은 보인다. 어려움은 맞기 직전에만 (그대로).
func test_the_thrust_shows_its_band_in_hell() -> void:
	var ts := TellShowData.get_default()
	for id: String in STAGES:
		_fight(id, 2)
		_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.AMBUSH)
		assert_int(pairs.step).override_failure_message(id).is_equal(FoePairs.Step.AMBUSH)
		assert_bool(ts.floor_visible(boss.attack, boss.attack.tell_level)).override_failure_message(id + ": 예고 없는 찌르기").is_true()
		assert_bool(pairs.moves.sized(FoePairs.table().ambush, boss).floor_shown and not pairs.moves.sized(FoePairs.table().ambush, mate).floor_shown).override_failure_message("사냥의 대장도 같고 중장은 그대로").is_true()
		_clear()
	_fight("manchuria_395", 1)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.AMBUSH)
	assert_bool(ts.floor_visible(boss.attack, boss.attack.tell_level)).is_false()


## 외치는 그 자리에서 바로 멈춘다: 다음 틱 전에 보통 공격이 끼어들지 않는다.
func test_the_call_holds_everyone_at_once() -> void:
	_fight("yodong_402", 1)
	var other := _captain(Vector2(-200, 60))
	for i in 600:
		pairs.tick(DT)
		now += DT
		if pairs.live():
			break
	assert_int(pairs.step).is_equal(FoePairs.Step.CALL)
	for e: Enemy in [boss, mate, other]:
		assert_float(e.attack.hold_left).override_failure_message(e.data.id + ": 외쳤는데 아직 칠 수 있다").is_greater(DT)


## 몰이가 달리는 중에 대장이 무너져도, 달리던 몸은 끝까지 달리며 맞힌다 (충돌만 꺼져 영웅을 지나가지 않는다).
func test_a_running_captain_still_hits_when_the_commander_breaks() -> void:
	_fight("yodong_402", 1, false)
	mate = _captain(Vector2(200, 200))
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.HERD)
	assert_bool(ChargeRun.deferred(mate.attack)).is_true()
	for i in 120:
		pairs.tick(DT)
		now += DT
		if mate.attack.tick(DT, mate.global_position, player) == EnemyAttack.Result.LAUNCHED:
			break
	ChargeRun.launch(mate)
	mate.charge_run.tick(mate, DT)
	assert_object(mate.charge_run).is_not_null()
	boss.set_meta(BossBreak.UNTIL, now + 3.0)
	pairs.tick(DT)
	assert_int(pairs.step).is_equal(FoePairs.Step.REST)
	assert_float(pairs.left).override_failure_message("달리는 몰이는 이미 친 것: 쉼을 다 쉰다").is_greater(FoePairs.table().boss_every(1) - 1.0)
	for i in 60:
		if mate.charge_run == null:
			break
		mate.charge_run.tick(mate, DT)
		pairs.tick(DT)
		now += DT
	assert_object(mate.charge_run).is_null()
	assert_bool(mate.attack.last_hit).override_failure_message("달리던 몸이 영웅을 그냥 지나갔다").is_true()
	_after(1.2)
	assert_bool(mate.attack.data.has_meta(FoePairs.MINE)).is_false()


## 친 몸은 회복이 끝날 때까지 그 공격의 끝 동작이다.
func test_the_recovery_keeps_its_own_swing() -> void:
	_fight("yodong_402", 1)
	_run(12.0, func() -> bool: return pairs.step == FoePairs.Step.AMBUSH)
	assert_int(mate.attack.state).is_equal(S.RECOVER)
	assert_bool(mate.attack.data.has_meta(FoePairs.MINE)).is_true()
	_run(4.0, func() -> bool: return pairs.done > 0)
	assert_int(boss.attack.state).is_equal(S.RECOVER)
	assert_bool(boss.attack.data.has_meta(FoePairs.MINE)).is_true()
	_after(0.5)
	assert_int(boss.attack.state).is_equal(S.RECOVER)
	assert_bool(boss.attack.data.has_meta(FoePairs.MINE)).is_true()
	_after(0.7)
	assert_bool(boss.attack.data.has_meta(FoePairs.MINE)).is_false()


## 가장 가까운 적장이 화면 끝에 걸려 못 하면, 할 수 있는 다른 적장이 몬다.
func test_a_captain_on_the_edge_does_not_block_another() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	var view := get_viewport().get_visible_rect().size
	cam.zoom = Vector2.ONE * minf(view.x, view.y) / 660.0  # 짧은 쪽 반폭 330
	cam.make_current()
	_fight("yodong_402", 1, false)
	var half: Vector2 = sp.view_half()
	var short := Vector2.DOWN if half.y < half.x else Vector2.RIGHT
	var edge := minf(half.x, half.y) - 50.0
	var near := _captain(player.global_position + short * edge)
	mate = _captain(player.global_position)
	cam.global_position = player.global_position
	cam.force_update_scroll()
	near.global_position = player.global_position + short * edge
	mate.global_position = player.global_position - short * (330.0 - 130.0) + Vector2(short.y, short.x) * 220.0  # 더 멀지만 안쪽
	assert_int(FightSense.on_screen(sp, near.global_position, FoePairs.table().boss_edge)).override_failure_message("%s %s %s" % [half, near.global_position, CameraView.center(cam)]).is_equal(0)
	assert_int(FightSense.on_screen(sp, mate.global_position, FoePairs.table().boss_edge)).is_equal(1)
	_run(8.0, func() -> bool: return pairs.live())
	assert_int(pairs.step).is_equal(FoePairs.Step.CALL)
	assert_object(pairs.herder).is_same(mate)


## 옆 적장이 없으면 적 목록을 틀마다 훑지 않는다 (그동안도 쉼은 흐른다).
func test_it_looks_for_a_captain_only_now_and_then() -> void:
	_fight("yodong_402", 1, false)
	pairs.tick(DT)
	mate = _captain(Vector2(150, 60))
	pairs.tick(DT)
	assert_object(pairs.herder).override_failure_message("틀마다 훑는다").is_null()
	var spare := _captain(Vector2(150, -60))
	pairs.tick(DT)
	spare.free()
	assert_object(pairs.herder).override_failure_message("둘이면 FoePairs가 따로 훑어 짝짓는다").is_null()
	for i in 18:
		pairs.tick(DT)
		now += DT
	assert_object(pairs.herder).is_same(mate)
	mate.health.current = 0
	pairs.tick(DT)
	var left := pairs.left
	for i in 60:
		pairs.tick(DT)
		now += DT
	assert_float(pairs.left).is_equal_approx(left - 1.0, 0.05)


class FakeHazard extends Node2D:
	var clock: HazardClock
