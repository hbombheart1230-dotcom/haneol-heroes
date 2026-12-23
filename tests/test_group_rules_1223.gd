extends GdUnitTestSuite
## 적이 함께 싸우는 규칙 7장 1·2번 (12-23 사용자 '추천'):
##   1. 광폭 전 대장의 큰 한 방 동안 졸병은 영웅에게서 140px로 비켜서고, 끌기·묶기 뒤 (끌린 시간 + 0.6초)에는 모든 적이 새 공격을 시작하지 않는다.
##   2. 광폭에는 열두 대장 모두 졸병이 같이 덤빈다 — 졸병 예고는 한 번에 하나, 정예·중장은 숨죽임 그대로, 필살 동안은 모두 숨죽임.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ELITE := preload("res://data/enemies/elite_warrior.tres")
const TRASH := preload("res://data/enemies/chaser.tres")

var player: Player
var sp: EnemySpawner
var _t := 100.0


func before_test() -> void:
	_t = 100.0
	EnemyAttack.clock = func() -> float: return _t
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	BossSim.reset_globals()


func _boss(sid: String) -> Enemy:
	var st := DodgeBuild.stage(sid)
	var b: Enemy = sp.spawn_at(DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0), Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	return b


## 대장을 큰 한 방 예고 중으로 (필살 사슬 밖의 큰 수 하나를 골라). 없으면 false.
func _big_windup(b: Enemy) -> bool:
	var all: Array = b.data.patterns.duplicate()
	if b.data.boss_feel and b.data.boss_feel.draw_pool:
		all.append_array(b.data.boss_feel.draw_pool.skills)
	for p: EnemyAttackData in all:
		if BigHit.is_big(p) and BigHit.applies_to(b):
			b.attack.data = p
			b.attack.state = EnemyAttack.State.WINDUP
			return true
	return false


func _other(d: EnemyData, at: Vector2 = Vector2(200, 100)) -> Enemy:
	var e: Enemy = sp.spawn_at(d, at)
	e.set_physics_process(false)
	return e


func test_data_values() -> void:
	var d := BossHush.DATA
	assert_float(d.aside_dist).is_equal(140.0)
	assert_bool(d.control_rest).is_true()
	assert_bool(d.frenzy_trash_free).is_true()
	assert_int(d.frenzy_trash_cap).is_equal(1)


## 1: 광폭 전엔 비켜서고 (140px), 광폭이면 풀리지 않은 적(정예)은 예전 거리 (trigger_range 안쪽).
func test_step_aside_only_before_frenzy() -> void:
	var b := _boss("noryang_1598")
	assert_bool(_big_windup(b)).is_true()
	var t := _other(TRASH, player.global_position + Vector2(40, 0))
	var el := _other(ELITE, player.global_position + Vector2(-40, 0))
	assert_bool(BossHush.gate(t)).is_true()
	assert_bool(BossHush.gate(el)).is_true()
	assert_int(BossHush.why(t)).is_equal(BossHush.Why.BIG)
	assert_float(BossHush.keep_dist(t)).is_equal_approx(140.0, 0.01)
	assert_float(BossHush.keep_dist(el)).is_greater_equal(140.0)
	var dir := EnemySteer.chase(t, [])
	assert_float(dir.dot(player.global_position - t.global_position)).is_less(0.0)  # 물러난다
	b.set_meta(BossFrenzy.META, true)
	assert_int(BossHush.why(el)).is_equal(BossHush.Why.BIG_FRENZY)
	assert_float(BossHush.keep_dist(el)).is_less(140.0)  # 광폭: 비켜서지 않음 (예전 keep_off 거리)
	assert_int(BossHush.why(t)).is_equal(BossHush.Why.NONE)  # 졸병은 풀림


## 1: 끌기·묶기가 걸린 뒤 (끌린 시간 + control_grace 0.6초) 안에는 어느 적도 새 예고를 시작하지 않는다.
func test_no_new_tell_within_rest_after_control() -> void:
	var b := _boss("hansan_1592")
	var f := BossFrame.of(b)
	assert_float(f.control_grace).is_equal_approx(0.6, 0.001)
	var pull := EnemyAttackData.new()
	pull.pull_time = 0.3
	var t := _other(TRASH, player.global_position + Vector2(40, 0))
	var el := _other(ELITE, player.global_position + Vector2(-40, 0))
	assert_bool(BossHush.holds(t)).is_false()
	BossFairGate.on_control(b, pull)
	var started := 0
	while _t < 100.0 + 0.3 + 0.6 - 0.01:
		for e: Enemy in [t, el]:
			assert_int(BossHush.why(e)).is_equal(BossHush.Why.CONTROL)
			e.attack.state = EnemyAttack.State.READY
			e.attack._cooldown = 0.0
			e.attack.hold_left = 0.0
			e.attack.tick(0.05, e.global_position, player)
			started += int(e.attack.state == EnemyAttack.State.WINDUP)
		_t += 0.05
	assert_int(started).is_equal(0)  # 끌린 뒤 0.6초 안에 시작한 예고 0
	_t = 100.0 + 0.3 + 0.6 + 0.02
	assert_bool(BossHush.holds(t)).is_false()
	assert_bool(BossHush.holds(el)).is_false()
	var off := BossHushData.new()
	off.control_rest = false
	_t = 100.2
	assert_bool(BossHush.holds(t, off)).is_false()  # 끄면 예전 그대로 (대장 자신만 쉼)


## 2: 열두 대장 모두 — 광폭 전 큰 한 방엔 졸병이 숨죽이고, 광폭이면 졸병만 풀린다 (정예는 그대로). 필살 동안은 졸병도 숨죽임.
func test_frenzy_frees_trash_on_all_twelve() -> void:
	var none: Array = []
	for sid: String in DodgeBuild.STAGES:
		var b := _boss(sid)
		if not _big_windup(b):
			none.append(sid)
			b.queue_free()
			continue
		var t := _other(TRASH)
		var el := _other(ELITE)
		assert_bool(BossHush.holds(t)).override_failure_message(sid + " 광폭 전 졸병").is_true()
		b.set_meta(BossFrenzy.META, true)
		assert_bool(BossHush.holds(t)).override_failure_message(sid + " 광폭 졸병").is_false()
		assert_bool(BossHush.holds(el)).override_failure_message(sid + " 광폭 정예").is_true()
		var bb := BossBigBeat.of(b)
		if bb:
			bb.state = BossBigBeat.State.RUN
			assert_bool(BossHush.holds(t)).override_failure_message(sid + " 필살").is_true()
		for e: Enemy in [b, t, el]:
			e.remove_from_group(Enemy.BOSS_GROUP)
			e.remove_from_group(Enemy.GROUP)
			e.queue_free()
	print("[group-rules] 필살 밖 큰 수 없는 대장: ", none)
	assert_int(none.size()).is_less(12)


## 2: 풀린 졸병 예고는 한 번에 하나 — 하나가 예고 중이면 다른 졸병은 기다리고, 끝나면 풀린다.
func test_one_trash_tell_at_a_time_in_frenzy() -> void:
	var b := _boss("noryang_1598")
	assert_bool(_big_windup(b)).is_true()
	b.set_meta(BossFrenzy.META, true)
	var a := _other(TRASH, Vector2(200, 100))
	var c := _other(TRASH, Vector2(-200, 100))
	assert_bool(BossHush.holds(a)).is_false()
	assert_bool(BossHush.holds(c)).is_false()
	a.attack.state = EnemyAttack.State.WINDUP
	EnemyAttack.active_windups += 1  # 예고 시작 (같은 걸음이어도 다시 센다)
	assert_bool(BossHush.holds(c)).is_true()
	assert_bool(BossHush.holds(a)).is_false()  # 제 예고는 세지 않는다
	a.attack.state = EnemyAttack.State.RECOVER
	EnemyAttack.active_windups -= 1
	assert_bool(BossHush.holds(c)).is_false()
	var two := BossHushData.new()
	two.frenzy_trash_cap = 0
	var basic := CommanderBasic.of(b)  # 시마즈 대장 평타 쪽 상한도 같이 본다 (검토 12-23에 되살림): 둘 다 0이어야 상한 없음
	if basic:
		assert_bool(BossHush.holds(c, two)).is_true()  # 그쪽 상한(1)이 아직 막는다
		basic.data = basic.data.duplicate()
		basic.data.frenzy_trash_cap = 0
	a.attack.state = EnemyAttack.State.WINDUP
	EnemyAttack.active_windups += 1
	assert_bool(BossHush.holds(c, two)).is_false()  # 상한 0 = 없음
