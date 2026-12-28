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
			var was := boss.attack.data
			var hits := [-1.0, -1.0, false]
			mate.global_position = Vector2(-440, 200)  # 화살이 가장 오래 나는 자리
			var second := boss.attack.strikes
			_run(12.0, func() -> bool:
				hits[2] = hits[2] or (boss.attack.state == S.WINDUP and mate.attack.state == S.WINDUP)
				if hits[0] < 0.0 and mate.attack.state == S.RECOVER:
					var d := mate.attack.data
					hits[0] = now + (440.0 / d.projectile_speed if d.kind == EnemyAttackData.Kind.SHOOT else 0.0)
				if hits[1] < 0.0 and boss.attack.strikes > second:
					hits[1] = now
				return pairs.done > 0)
			assert_int(pairs.done).override_failure_message(note + ": 협공이 끝까지").is_equal(1)
			assert_object(pairs.waiter).override_failure_message(note + ": 대장은 늘 뒤에").is_same(boss)
			assert_bool(hits[2]).override_failure_message(note + ": 예고 둘이 함께 뜨지 않는다").is_false()
			assert_float(hits[1] - hits[0]).override_failure_message(note + ": 떨어지는 때 사이").is_greater(0.35)
			assert_float(hits[0]).override_failure_message(note).is_greater(0.0)
			assert_object(boss.attack.data).override_failure_message(note + ": 대장은 제 공격으로").is_same(was)
			assert_float(pairs.left).is_greater(8.0)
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
