extends GdUnitTestSuite
## 재진입이 끊길 때 (검토 12-23): 휘청·기절·필살·외침·단계 전환 무적·셈 — 길마다 제가 건 공격 쉼과 물러나는 내닫기를 푼다.
## 안 풀면 풀려난 대장이 남은 쉼 동안 멍하니 서거나 뒤로 더 물러난다. 남이 건 더 긴 쉼(그로기 등)은 건드리지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DATA := preload("res://data/combat/boss_reentry.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	BossReentry.override = null
	BossSim.reset_globals()


## 물러나는 중 (0.1초 지남)인 대장.
func _hopping() -> Enemy:
	var st := DodgeBuild.stage("noryang_1598")
	var b: Enemy = sp.spawn_at(DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0), Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.global_position = player.global_position + Vector2(0, -90)
	assert_bool(BossReentry.start(b, DATA)).is_true()
	assert_bool(BossReentry.active(b)).is_true()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()
	assert_float(b.attack.hold_left).is_greater(DATA.back_time)
	now += 0.1
	b.attack.hold_left -= 0.1
	return b


func _cut_clean(b: Enemy, what: String) -> void:
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).override_failure_message(what + ": 아직 재진입 중").is_false()
	assert_bool(b.has_meta(BossFrameStep.STEP)).override_failure_message(what + ": 물러나는 내닫기가 남음").is_false()
	assert_float(b.attack.hold_left).override_failure_message(what + ": 공격 쉼이 남음").is_equal(0.0)


func test_cut_by_stun() -> void:
	var b := _hopping()
	b._stun_left = 1.0
	_cut_clean(b, "기절")


func test_cut_by_pilsal() -> void:
	var b := _hopping()
	var bb := BossBigBeat.of(b)
	if bb == null:  # 이 판 꾸밈에는 필살 박자가 안 붙는다: 도는 상태만 세운다
		bb = BossBigBeat.new()
		bb.boss = b
		b.set_meta(BossBigBeat.META, bb)
	bb.state = BossBigBeat.State.RUN
	assert_bool(BossBigBeat.active(b)).is_true()
	_cut_clean(b, "필살")


func test_cut_by_frenzy_roar() -> void:
	var b := _hopping()
	b.set_meta(BossFrenzyRoar.ROAR, {"left": 1.0})
	_cut_clean(b, "외침")


func test_cut_by_phase_invuln() -> void:
	var b := _hopping()
	b.phase_invuln = 1.0
	_cut_clean(b, "단계 전환")


func test_cut_by_break_check() -> void:
	var b := _hopping()
	b.set_meta(BossBreakCheck.UNTIL, now + 2.0)
	_cut_clean(b, "셈")


## 휘청·기꺾: 무력화가 건 더 긴 쉼은 그대로 둔다 (제 것만 푼다). 내닫기는 멈춘다.
func test_cut_by_break_keeps_the_longer_hold() -> void:
	var b := _hopping()
	BossBreak.open(b)
	assert_bool(BossBreak.broken(b)).is_true()
	b.attack.hold_left = 3.2  # 그로기 쉼
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_false()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()
	assert_float(b.attack.hold_left).is_equal(3.2)
	var c := _hopping()
	BossBreak.open(c)
	c.attack.hold_left = minf(c.attack.hold_left, 0.6)  # 제가 건 쉼만 남은 때 (휘청이 따로 쉼을 걸지 않은 경우)
	BossReentry.tick(c)
	assert_float(c.attack.hold_left).is_equal(0.0)


## 다 물러난 뒤 (노려보는 중) 끊기면: 그때 걸려 있는 걸음은 제 것이 아니니 (옆걸음 등) 건드리지 않는다.
func test_cut_while_glaring_leaves_other_steps() -> void:
	var b := _hopping()
	BossFrameStep.stop(b)
	now += DATA.back_time + 0.2
	b.set_meta(BossFrameStep.STEP, {"dir": Vector2.RIGHT, "left": 50.0, "speed": 100.0})
	b._stun_left = 1.0
	BossReentry.tick(b)
	assert_bool(BossReentry.active(b)).is_false()
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()
