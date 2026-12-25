extends GdUnitTestSuite
## 내린 자리 이어 노리기 (메인 12-25, LandingRead): 어려움·지옥만, 다른 적장 하나가 내린 뒤 노려보고 온전한 예고로 친다. 걸어서 나갈 여유가 있을 때만.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const INFERNO := "res://data/enemies/myeong_inferno.tres"
const SHADOW := "res://data/enemies/myeong_shadow.tres"
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner
var reads: LandingRead
var a: Enemy
var b: Enemy


func before_test() -> void:
	BossSim.reset_globals()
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
	reads = LandingRead.attach(sp)
	reads.set_physics_process(false)
	a = _foe(INFERNO, Vector2(0, -150))
	b = _foe(SHADOW, Vector2(200, 60))


func after_test() -> void:
	BossSim.reset_globals()


func _foe(path: String, at: Vector2, mode: int = 1) -> Enemy:
	var e := sp.spawn_at(load(path) as EnemyData, at)
	e.set_physics_process(false)
	e.difficulty_mode = mode
	return e


func _tick() -> void:
	reads.tick(DT)
	for c in sp.get_children():
		var e := c as Enemy
		if e and not e.health.is_dead():
			if not e.attack.is_chaining():  # 이어치기는 막지 않는다
				e.attack._cooldown = maxf(e.attack._cooldown, 0.05)  # 제 공격은 시작하지 않는다 (이어 노리기만 본다)
			e.attack.tick(DT, e.global_position, player)


func _run(secs: float, stop: Callable = Callable()) -> void:
	for i in ceili(secs / DT):
		_tick()
		if stop.is_valid() and stop.call():
			return


## a의 내려치기 예고를 영웅이 내닫기로 벗어나 land에 내린다.
func _dodge(land: Vector2) -> void:
	_tick()  # 신호를 듣기 시작
	a.attack.data = a.attack.patterns[0]
	a.attack._cooldown = 0.0
	a.attack.hold_left = 0.0
	assert_bool(a.attack.begin_windup(a.global_position, player)).is_true()
	player._dash_start_pos = player.global_position
	player.global_position = land
	a.attack._evaded = true  # EnemyAttackHit.check_escape가 하는 일
	player.register_evade()


func test_other_commander_reads_the_landing() -> void:
	var was := b.attack.data
	_dodge(Vector2(-60, 160))
	assert_int(reads.step).is_equal(LandingRead.Step.WATCH)
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	assert_object(reads.reader).is_same(b)
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).is_true()  # 제자리에서 노려본다
	assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.TELL)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_int(a.attack.state).is_not_equal(EnemyAttack.State.WINDUP)  # 앞 예고가 끝난 뒤에만
	var d := b.attack.data
	assert_bool(b.attack.contains(player.global_position)).is_true()
	assert_int(d.damage).is_equal(b.attack.patterns[0].damage)  # 피해 그대로
	assert_object(d.follow_up).is_null()
	assert_bool(TellShowData.get_default().floor_visible(b.attack, 1)).is_true()  # 바닥 예고가 처음부터
	assert_bool(TellShowData.get_default().floor_visible(b.attack, 2)).is_true()
	# 한 걸음 더: 자리는 안 따라오고, 빗나가면 긴 빈틈
	var aim := b.attack.aim_dir
	player.global_position += aim.orthogonal() * 60.0
	_run(0.3)
	assert_vector(b.attack.aim_dir).is_equal(aim)
	assert_bool(b.attack.contains(player.global_position)).is_false()
	var hp := player.health.current
	_run(2.0, func() -> bool: return b.attack.state == EnemyAttack.State.RECOVER)
	assert_int(player.health.current).is_equal(hp)
	assert_float(b.attack._timer).is_greater_equal(reads.data.open_time - 0.05)
	_run(3.0)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_bool(b.attack.data.has_meta(LandingRead.MINE)).is_false()
	assert_bool(b.attack.patterns.has(b.attack.data) or b.attack.data == was).is_true()
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).is_false()


## 빗나가면 다른 적장은 빈틈 동안 새 공격을 미룬다 (되받아칠 틈).
func test_miss_keeps_others_off_the_opening() -> void:
	_dodge(Vector2(-60, 160))
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.TELL)
	player.global_position += b.attack.aim_dir.orthogonal() * 80.0
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.AFTER)
	_run(0.9)
	assert_float(a.attack.hold_left).is_greater(0.0)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.RECOVER)


func test_stay_and_be_hit() -> void:
	_dodge(Vector2(-60, 160))
	_run(4.0, func() -> bool: return reads.step == LandingRead.Step.AFTER)
	assert_int(int(reads.counts["hit"])).is_equal(1)


## 쉬는 동안은 또 노리지 않는다 (이어서 셋 없음).
func test_rest_between() -> void:
	_dodge(Vector2(-60, 160))
	_run(4.0, func() -> bool: return reads.step == LandingRead.Step.IDLE)
	assert_float(reads.rest).is_greater(2.0)
	player.global_position = Vector2.ZERO
	_dodge(Vector2(-60, 160))
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_int(int(reads.counts["tell"])).is_equal(1)


func test_only_hard_and_hell() -> void:
	assert_array(Array(LandingRead.table().on_by_mode)).is_equal([0, 1, 1])
	a.difficulty_mode = 0
	b.difficulty_mode = 0
	_dodge(Vector2(-60, 160))
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)


## 걸어서 못 나갈 만큼 넓으면 안 한다 (내닫기 칸이 비었을 수 있다).
func test_never_without_a_way_to_walk() -> void:
	var wide := EnemyAttackData.new()
	wide.trigger_range = 900.0
	wide.windup = 0.9
	wide.radius = 260.0
	b.attack.patterns.assign([wide])
	b.attack.data = wide
	_dodge(Vector2(-60, 160))
	_run(reads.data.pick_wait + 0.3)
	assert_int(int(reads.counts["look"])).is_equal(0)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)


func test_hero_who_left_is_let_go() -> void:
	_dodge(Vector2(-60, 160))
	_run(0.1)
	player.global_position = Vector2(-1500, 1500)
	_run(1.5)
	assert_int(int(reads.counts["tell"])).is_equal(0)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_float(reads.rest).is_equal(0.0)


## 줄 끝이 안 닿는 곳이면 기다리다 그만두고, 그 사이 다가와 닿으면 노린다.
func test_waits_for_reach() -> void:
	b.global_position = Vector2(500, 160)
	_dodge(Vector2(-60, 160))
	_run(0.3)
	assert_int(reads.step).is_equal(LandingRead.Step.WATCH)
	b.global_position = Vector2(250, 160)
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)


func test_foe_pairs_come_first() -> void:
	var pairs := FoePairs.attach(sp)
	pairs.set_physics_process(false)
	pairs.step = FoePairs.Step.CALL
	_dodge(Vector2(-60, 160))
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	pairs.step = FoePairs.Step.REST
	player.register_evade()
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	pairs.step = FoePairs.Step.CALL
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).is_false()


## 피한 공격의 주인은 다시 치기를 쉰다: 노린 적장의 공격과 빈틈이 끝날 때까지 다른 예고가 없다 (이어서 셋 없음).
func test_first_foe_does_not_strike_again() -> void:
	a.attack.data = a.attack.patterns[0]
	assert_bool(a.attack.data.follow_if_evaded).override_failure_message("중장의 큰 공격에는 다시 치기가 붙어 있다").is_true()
	_dodge(Vector2(-60, 160))
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.TELL)
	player.global_position += b.attack.aim_dir.orthogonal() * 80.0
	var again := [false]
	_run(2.2, func() -> bool:
		again[0] = again[0] or a.attack.state == EnemyAttack.State.WINDUP
		return false)
	assert_bool(again[0]).is_false()
	assert_int(int(reads.counts["tell"])).is_equal(1)


## 노려보던 적장이 죽어 사라져도 오류 없이 접는다.
func test_reader_freed_while_looking() -> void:
	_dodge(Vector2(-60, 160))
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	b.free()
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)


## 묶였거나 아주 느려진 영웅은 노리지 않는다 (걸어서 못 나간다).
func test_never_on_a_bound_or_slowed_hero() -> void:
	player.slow_for(5.0, 0.1)
	_dodge(Vector2(-60, 160))
	_run(reads.data.pick_wait + 0.3)
	assert_int(int(reads.counts["look"])).is_equal(0)


## 졸병이 같은 박자로 끼지 않는다. 이어 친 타를 피한 것은 세지 않는다.
func test_no_grunts_and_no_chain_hits() -> void:
	var d := EnemyAttackData.new()
	d.set_meta(CommanderKit.BIG, true)
	assert_bool(reads.once(d).has_meta(CommanderKit.BIG)).is_false()
	_tick()
	a.attack._chained = true
	a.attack._cooldown = 1.0
	_dodge(Vector2(-60, 160))
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)


## 예고가 이미 떴으면 협공이 시작해도 끝까지 친다. 협공의 차례는 막지 않는다.
func test_shown_tell_is_finished_when_a_pair_calls() -> void:
	var pairs := FoePairs.attach(sp)
	pairs.set_physics_process(false)
	_dodge(Vector2(-60, 160))
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.TELL)
	pairs.step = FoePairs.Step.CALL
	a.attack.hold_left = 0.0
	_run(0.1)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(a.attack.hold_left).is_equal(0.0)
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.AFTER)
	assert_int(int(reads.counts["hit"])).is_equal(1)


## 협공이 깨져 머뭇거리는 적장 (때릴 틈)은 고르지 않는다.
func test_hesitating_foe_is_not_picked() -> void:
	b.set_meta(BossPilsalAnswer.STAND, true)
	b.attack.hold(5.0)
	_dodge(Vector2(-60, 160))
	_run(0.3)
	assert_int(int(reads.counts["look"])).is_equal(0)
	assert_bool(b.has_meta(BossPilsalAnswer.STAND)).is_true()


func test_gives_way_when_the_first_foe_chains() -> void:
	_dodge(Vector2(-60, 160))
	_run(0.05)
	a.attack._chained = true
	reads.tick(DT)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)


func test_reader_down_or_stunned_ends_it() -> void:
	_dodge(Vector2(-60, 160))
	_run(2.0, func() -> bool: return reads.step == LandingRead.Step.TELL)
	b.attack.cancel()
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_bool(b.attack.data.has_meta(LandingRead.MINE)).is_false()


## 묶기·끌기·밀기·쏘기·뛰기는 이어 노리기에 안 쓴다.
func test_which_attacks_fit() -> void:
	var d := EnemyAttackData.new()
	assert_bool(LandingRead.fits(d)).is_true()
	for k: Array in [["kind", EnemyAttackData.Kind.PULL], ["kind", EnemyAttackData.Kind.SHOOT], ["pull_distance", 80.0], ["push_distance", 80.0],
			["root_time", 0.5], ["wall_slam_root", 0.5], ["hit_slow", 0.6], ["leap", true], ["marks", BossMarkData.new()], ["damage", 0]]:
		var c := d.duplicate() as EnemyAttackData
		c.set(k[0], k[1])
		assert_bool(LandingRead.fits(c)).override_failure_message(str(k)).is_false()


## 사본은 피해 띠 표시 (난이도 배율)를 잃지 않는다.
func test_copy_keeps_damage_bands() -> void:
	var d := EnemyAttackData.new()
	d.set_meta(CommanderKit.FRAC, PackedFloat32Array([0.1, 0.2, 0.3]))
	assert_bool(reads.once(d).has_meta(CommanderKit.FRAC)).is_true()


## 노려보다 맞아 짧게 멈칫해도 접지 않는다: 풀린 뒤에 예고를 시작한다 (봇 재기 12-25: 접힌 까닭의 대부분).
func test_hit_stop_does_not_cancel_the_look() -> void:
	_dodge(Vector2(-60, 160))
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	b._freeze_left = 0.05
	_run(0.5)  # 적의 틱을 멈춰 두어 멈칫이 그대로다
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	b._freeze_left = 0.0
	_run(1.0, func() -> bool: return reads.step == LandingRead.Step.TELL)
	assert_int(reads.step).is_equal(LandingRead.Step.TELL)
	assert_object(reads.reader).is_same(b)


## 찾는 동안 처음 적장의 다시 치기는 채비된 채 기다린다 (빈틈 자세가 아니다). 못 찾고 접으면 그 적장이 다시 친다 (셋째 없음).
func test_author_waits_then_strikes_again_when_nobody_reads() -> void:
	b.global_position = Vector2(900, 160)  # 다른 적장은 있지만 안 닿는다
	_dodge(Vector2(-60, 160))
	a.attack._timer = 0.1  # 예고 끝이 가깝게
	a.attack.late_hold = 0.0
	_run(0.7)
	assert_int(reads.step).is_equal(LandingRead.Step.WATCH)
	assert_int(a.attack.state).is_equal(EnemyAttack.State.READY)
	assert_bool(LandingReadAuthor.waits(a.attack)).is_true()
	_run(2.0, func() -> bool: return a.attack.state == EnemyAttack.State.WINDUP)
	assert_bool(a.attack.is_chain_hit()).is_true()
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_int(int(reads.counts["tell"])).is_equal(0)


## 노려보다 접으면 처음 적장의 다시 치기는 살아 있다 (둘 다 사라지지 않게).
func test_drop_while_looking_keeps_the_authors_strike() -> void:
	_dodge(Vector2(-60, 160))
	a.attack._timer = 0.02
	a.attack.late_hold = 0.0
	_run(0.35, func() -> bool: return LandingReadAuthor.waits(a.attack))
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	reads.drop("l_reach")
	_run(1.0, func() -> bool: return a.attack.state == EnemyAttack.State.WINDUP)
	assert_bool(a.attack.is_chain_hit()).is_true()


## 처음 적장이 이미 다시 치고 있거나 다른 적장이 피한 뒤 이미 쳤으면 노리지 않는다.
func test_no_third_after_a_second_strike() -> void:
	_dodge(Vector2(-60, 160))
	a.attack._chain_hit = true
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_int(int(reads.counts["look"])).is_equal(0)


func test_no_third_after_another_commander_strikes() -> void:
	var c := _foe(SHADOW, Vector2(-900, 160))
	_dodge(Vector2(-60, 160))
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.LOOK)
	c.attack.strikes += 1
	c.attack._since_strike = 0.0
	_run(0.05)
	assert_int(reads.step).is_equal(LandingRead.Step.IDLE)
	assert_int(int(reads.counts["struck"])).is_equal(1)


## 찾는 동안 다른 적장은 새 공격을 시작하지 않는다.
func test_search_keeps_others_quiet() -> void:
	var c := _foe(SHADOW, Vector2(-900, 160))
	b.global_position = Vector2(900, 160)
	_dodge(Vector2(-60, 160))
	_run(0.1)
	assert_int(reads.step).is_equal(LandingRead.Step.WATCH)
	assert_float(c.attack.hold_left).is_greater(0.0)
