extends GdUnitTestSuite
## 한 수 단계 (MoveTier, 사용자 2026-12-04 '가'): 보통 = 영웅을 안 보고 박자마다 같은 수, 어려움 = 영웅 보고 맞받아, 지옥 = + 아군과 합.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const MIDS := ["myeong_inferno", "myeong_shadow", "myeong_ronin", "noryang_ironclad", "noryang_ninja", "noryang_lantern",
	"yodong_rider", "yodong_archer", "yodong_horn", "silla_spear", "silla_archer", "silla_shaman",
	"tsushima_ronin", "tsushima_crossbow", "tsushima_sand", "fg_rider", "fg_archer", "fg_driver",
	"cc2_mantis", "cc2_frog", "cc2_toad", "mk_beast", "mk_frog", "mk_squirrel"]

var sp: EnemySpawner
var player: Player
var _t := 0.0


func before_test() -> void:
	_t = 0.0
	EnemyAttack.clock = func() -> float: return _t  # 시뮬 시계 (반복이 실제 시간보다 빨라서)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = 100
	player.health.current = 100
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.clock = Callable()
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func _spawn(id: String, at: Vector2, mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func test_all_24_mids_read_from_hard_allies_from_hell() -> void:
	for id: String in MIDS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_int(d.move_read_from).override_failure_message(id).is_equal(1)
		assert_int(d.move_ally_from).override_failure_message(id).is_equal(2)
		assert_float(d.move_rhythm).override_failure_message(id).is_greater(0.0)
	for id in ["waegun_gunner_captain", "khitan_bow_captain", "waegun_elite", "cc_mantis"]:  # 1장은 영웅을 안 보는 수라 그대로
		var d1 := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_int(d1.move_read_from).override_failure_message(id).is_equal(0)


func test_tiers() -> void:
	var e := _spawn("noryang_ninja", Vector2(0, -300), 0)
	assert_bool(MoveTier.reads(e)).is_false()
	assert_bool(MoveTier.allies(e)).is_false()
	e = _spawn("noryang_ninja", Vector2(100, -300), 1)
	assert_bool(MoveTier.reads(e)).is_true()
	assert_bool(MoveTier.allies(e)).is_false()
	e = _spawn("noryang_ninja", Vector2(200, -300), 2)
	assert_bool(MoveTier.allies(e)).is_true()
	var soldier := _spawn("waegun_soldier", Vector2(300, -300), 0)
	assert_bool(MoveTier.reads(soldier)).is_true()  # 단계 칸이 없는 적은 지금 그대로


func test_normal_uses_the_answer_on_rhythm_without_a_cue() -> void:
	var e := _spawn("noryang_ninja", Vector2(0, -300), 0)
	player.global_position = Vector2.ZERO
	var ans := e.data.behaviour.line_answer
	e.attack.set("_cooldown", 0.0)
	var t := 0.0
	var swapped := false
	while t < e.data.move_rhythm + 1.5 and not swapped:
		MidAnswers.tick(e, DT)
		swapped = e.attack.data == ans
		t += DT
		_t += DT
	assert_bool(swapped).is_true()  # 영웅이 줄 기술을 안 써도 박자에 물길 던지기
	assert_bool(e.has_meta(MidAnswers.LINE)).is_true()  # 줄은 영웅 쪽으로 채움
	assert_float(t).is_greater(e.data.move_rhythm - 0.1)  # 나오자마자가 아니라 한 박자 뒤


func test_hard_waits_for_the_cue() -> void:
	var e := _spawn("noryang_ninja", Vector2(0, -300), 1)
	player.global_position = Vector2.ZERO
	e.attack.set("_cooldown", 0.0)
	var t := 0.0
	while t < 10.0:
		MidAnswers.tick(e, DT)
		t += DT
		_t += DT
	assert_bool(e.attack.data == e.data.behaviour.line_answer).is_false()  # 줄 기술을 안 쓰면 안 던짐


func test_ally_moves_only_in_hell() -> void:
	var beast := _spawn("mk_beast", Vector2(0, -200), 1)
	beast.brain.ready_in = 5.0
	_spawn("mk_frog", Vector2(0, -400), 1)
	assert_vector(EnemySteer.guard_goal(beast)).is_equal(Vector2.INF)  # 어려움: 덩치 막아서기 없음
	sp.difficulty_mode = 2
	var beast2 := _spawn("mk_beast", Vector2(50, -200), 2)
	beast2.brain.ready_in = 5.0
	assert_vector(EnemySteer.guard_goal(beast2)).is_not_equal(Vector2.INF)


func test_normal_keeps_fixed_distance_not_hero_reach() -> void:
	var e := _spawn("myeong_inferno", Vector2(0, -300), 0)
	e.brain.ready_in = 5.0
	var beh := e.data.behaviour
	assert_float(EnemySteer.outside_reach(e)).is_equal_approx(beh.keep_outside_fixed + e.body_radius * e.size_mult + beh.keep_outside_reach, 0.01)


func test_shieldman_blocks_dash_only_from_hard() -> void:
	var e := _spawn("silla_shieldman", Vector2(0, -50), 0)
	e.set_meta(ShieldBlock.FACE, Vector2.DOWN)
	player.global_position = Vector2.ZERO
	player._dash_time_left = 0.2
	player.velocity = Vector2(0, -600)
	ShieldGrunt.tick(e, DT, 5.0)
	assert_float(player._dash_time_left).is_greater(0.1)  # 보통: 통과


func _tick_until(e: Enemy, d: EnemyAttackData, seconds: float, fn: Callable) -> bool:
	e.attack.set("_cooldown", 0.0)
	var t := 0.0
	while t < seconds:
		fn.call()
		if e.attack.data == d:
			return true
		t += DT
		_t += DT
	return false


func test_normal_horn_shouts_on_rhythm_hard_on_stun() -> void:
	var horn := _spawn("yodong_horn", Vector2(0, -300), 0)
	player.global_position = Vector2.ZERO
	var w := horn.data.aura.wake_attack
	assert_bool(_tick_until(horn, w, horn.data.move_rhythm + 1.0, func() -> void: EnemyAura.tick(horn))).is_true()
	var hard := _spawn("yodong_horn", Vector2(300, -300), 1)
	assert_bool(_tick_until(hard, w, 3.0, func() -> void: EnemyAura.tick(hard))).is_false()  # 기절 없으면 안 붊
	for i in 2:
		var s := _spawn("waegun_soldier", Vector2(300 + 40 * i, -260), 1)
		s.stun(5.0)
	assert_bool(_tick_until(hard, w, 1.0, func() -> void: EnemyAura.tick(hard))).is_true()  # 어려움: 기절을 보고 외침


func test_normal_frog_wall_leap_gets_a_direction() -> void:
	var frog := _spawn("cc2_frog", Vector2(0, -300), 0)
	player.global_position = Vector2.ZERO
	var d := frog.data.behaviour.wall_answer
	assert_bool(_tick_until(frog, d, frog.data.move_rhythm + 1.0, func() -> void: MidAnswers.tick(frog, DT))).is_true()
	assert_bool(frog.has_meta(MidCues.WALL_DIR)).is_true()


## 4군 6진 기마 되돌아 돌진은 답 공격이 아니라 데이터 이어치기 (메인 12-08: 같은 공격 연속 금지의 예외는 follow_up뿐):
## 돌진이 빗나가면(맞았으면 없음) 되돌아 돌진. 모든 난이도 같은 데이터.
func test_rider_ride_back_is_a_data_follow_up() -> void:
	var d := load("res://data/enemies/fg_rider.tres") as EnemyData
	var charge: EnemyAttackData = null
	for a: EnemyAttackData in d.patterns:
		if a.kind == EnemyAttackData.Kind.CHARGE:
			charge = a
	assert_object(charge).is_not_null()
	assert_object(charge.follow_up).is_not_null()
	assert_int(int(charge.follow_up.kind)).is_equal(int(EnemyAttackData.Kind.CHARGE))
	assert_bool(charge.follow_if_evaded).is_true()
	assert_object(d.behaviour).is_null()
