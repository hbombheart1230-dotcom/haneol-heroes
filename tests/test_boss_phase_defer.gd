extends GdUnitTestSuite
## 단계 넘김도 진행 중인 공격을 끊지 않는다 (지옥 한산 막힘 8.07초, 메인 결정 가): 문턱을 넘은 순간 예고·회복·조합 중이면
## 끝까지 치게 두고, READY가 되면 BossStaging tick이 단계 넘김(공격 목록·쉼·무적·외침·부하)을 시작한다.
## 그 사이 문턱을 더 넘으면 마지막 단계만. BossStaging이 없는 적은 예전처럼 바로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := "res://tests/data/galdahap_19_2e.tres"  # 세 단계(66·33%) + 광폭, 보스 틀 없음 — 옛 갈다합 19.2e 사본 (갈다합은 4기술 틀, 12-13 북방2)

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()  # 고정 문턱 전제 (광폭 뽑기 12-22는 test_frenzy_roll)
	BossSpeed.set_override = BossSpeedAfter.legacy_set()  # 광폭 자료 빠르기 곱 길 (12-22 광폭 뒤 빠르기는 test_boss_speed_after)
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


func after_test() -> void:
	FrenzyRoll.override = null
	BossSpeed.set_override = null
	BossSim.reset_globals()


func _boss() -> Enemy:
	sp.boss_data = SimBuild.with_frenzy(load(BOSS), "none")  # 광폭 없이 (단계만 본다)
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	player.global_position = Vector2(0, 120)
	return e


func _windup(e: Enemy) -> void:
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()


func _to_frac(e: Enemy, frac: float) -> void:
	e.health.current = int(e.health.max * frac)
	BossPhases.on_damaged(e)


func test_phase_waits_for_the_windup_then_enters_at_ready() -> void:
	var e := _boss()
	_windup(e)
	var going := e.attack.data
	var before: Array = e.attack.patterns.duplicate()
	_to_frac(e, 0.6)  # 66% 넘김
	assert_int(e.phase_index).is_equal(1)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 끊기지 않음
	assert_object(e.attack.data).is_same(going)
	assert_float(e.phase_invuln).is_equal(0.0)  # 넘김은 아직
	BossPhases.tick(e)
	assert_object(e.attack.patterns[0]).is_same(before[0])
	e.attack.state = EnemyAttack.State.RECOVER
	BossPhases.tick(e)
	assert_object(e.attack.patterns[0]).is_same(before[0])  # 회복 중에도 아직
	e.attack.state = EnemyAttack.State.READY
	BossPhases.tick(e)
	assert_bool(e.has_meta(BossPhases.PENDING)).is_false()
	assert_float(e.phase_invuln).is_greater(0.0)  # 이제 넘김 (무적)
	var ph: BossPhaseData = e.data.phases[0]
	assert_float((e.attack.patterns[0] as EnemyAttackData).cooldown).is_equal_approx((ph.patterns[0] as EnemyAttackData).cooldown * ph.cooldown_mult, 0.001)


func test_crossing_two_thresholds_while_waiting_enters_the_last_once() -> void:
	var e := _boss()
	_windup(e)
	_to_frac(e, 0.6)
	_to_frac(e, 0.3)  # 33%도 넘김
	assert_int(e.phase_index).is_equal(2)
	e.attack.state = EnemyAttack.State.READY
	BossPhases.tick(e)
	var ph: BossPhaseData = e.data.phases[1]
	assert_float((e.attack.patterns[0] as EnemyAttackData).cooldown).is_equal_approx((ph.patterns[0] as EnemyAttackData).cooldown * ph.cooldown_mult, 0.001)
	assert_bool(e.has_meta(BossPhases.PENDING)).is_false()


func test_ready_boss_enters_at_once() -> void:
	var e := _boss()
	_to_frac(e, 0.6)
	assert_bool(e.has_meta(BossPhases.PENDING)).is_false()
	assert_float(e.phase_invuln).is_greater(0.0)


func test_dead_boss_drops_the_pending_phase() -> void:
	var e := _boss()
	_windup(e)
	_to_frac(e, 0.6)
	e.health.kill()
	e.attack.state = EnemyAttack.State.READY
	BossPhases.tick(e)
	assert_bool(e.has_meta(BossPhases.PENDING)).is_false()
	assert_float(e.phase_invuln).is_equal(0.0)


## BossStaging이 없는 적 (단계가 있는 정예): 미루면 tick이 없으니 예전처럼 바로 넘긴다.
func test_enemy_without_staging_enters_at_once() -> void:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/elite_warrior.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	assert_object(BossStaging.of(e)).is_null()
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	e.health.current = int(e.health.max * (e.data.phases[0] as BossPhaseData).hp_frac) - 1
	BossPhases.on_damaged(e)
	assert_bool(e.has_meta(BossPhases.PENDING)).is_false()
	assert_int(e.phase_index).is_equal(1)
	assert_float(e.phase_invuln).is_greater(0.0)  # 바로 넘김 (무적)


## 광폭과 단계 넘김이 같은 타에 (둘 다 예고 중이라 미룸): READY에서 단계가 광폭 사본을 걸고, 광폭 미룸은 버린다 — 한 번만 줄인다.
func test_phase_and_frenzy_on_the_same_hit_tune_once() -> void:
	sp.boss_data = load(BOSS)  # 광폭 있음
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	_windup(e)
	e.phase_index = 1  # 66%는 지났다
	_to_frac(e, 0.2)  # 33% 넘김 + 광폭 (25% 아래) 같은 타
	assert_bool(e.has_meta(BossPhases.PENDING)).is_true()
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_true()
	e.attack.state = EnemyAttack.State.READY
	BossStaging.of(e)._physics_process(0.0)  # 실제 연출 한 틱 (단계 tick이 광폭 tick보다 먼저인지까지)
	var ph: BossPhaseData = e.data.phases[1]
	var f := BossFrenzy.data_of(e)
	var src: EnemyAttackData = ph.patterns[0]
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()
	var normal := e.difficulty_mode <= 0  # 보통은 광폭 보통 값 (cooldown_mult_normal·gap_min_normal, 메인 12-05)
	var cd := f.cooldown_mult_normal if normal and f.cooldown_mult_normal >= 0.0 else f.cooldown_mult
	var gap := f.gap_for(e.difficulty_mode)
	assert_float((e.attack.patterns[0] as EnemyAttackData).cooldown).is_equal_approx(BossFrenzy._floor(src.cooldown * ph.cooldown_mult, cd, gap), 0.001)


## 이어치기 조합 중이면 (READY라도 다음 타 차례) 조합이 끝날 때까지 미룬다.
func test_phase_waits_for_the_combo() -> void:
	var e := _boss()
	_windup(e)
	_to_frac(e, 0.6)
	e.attack.state = EnemyAttack.State.READY
	e.attack._chained = true
	BossPhases.tick(e)
	assert_bool(e.has_meta(BossPhases.PENDING)).is_true()
	assert_float(e.phase_invuln).is_equal(0.0)
	e.attack._chained = false
	BossPhases.tick(e)
	assert_bool(e.has_meta(BossPhases.PENDING)).is_false()
	assert_float(e.phase_invuln).is_greater(0.0)
