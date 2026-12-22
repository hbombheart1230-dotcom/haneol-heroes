extends GdUnitTestSuite
## 광폭 채우기 (BossFrenzyRoar, 사용자 시험판 10 "광폭하고 피통 채워, 중간 보스도 소환하고"):
## 광폭 공격 목록이 걸리는 순간 외침 1.2초 — 무적·기절/휘청 안 걸림, 체력 +35%p를 고르게, 끝나면 그 전장 정예를 공용 부르기 줄로.
## 보통·어려움 정예 1, 지옥 2 (둘째는 체력 30% 아래). 어려움 이상 광폭 중 부르기 5초마다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := "res://data/enemies/waegun_commander.tres"
const DT := 1.0 / 60.0

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()  # 고정 문턱 전제 (광폭 뽑기 12-22는 test_frenzy_roll)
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
	sp.elite_data = load("res://data/enemies/waegun_elite.tres")
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	FrenzyRoll.override = null
	BossBreak.DATA.set("enabled", true)
	BossSim.reset_globals()


func _boss(level: int = 0) -> Enemy:
	sp.difficulty_level = level
	sp.boss_level = level  # 격노 정예 수는 우두머리 고유 수단 단계 (메인 12-08)
	sp.boss_data = UnframedBoss.of(load(BOSS))  # 공용 광폭 채우기 (보스 틀 광폭은 test_boss_frame_frenzy)
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	player.global_position = Vector2(0, 300)
	return e


func _frenzy(e: Enemy) -> void:
	e.health.current = int(e.health.max * 0.24)
	assert_bool(BossFrenzy.check(e, 0.24)).is_true()  # READY라 바로 갈아 끼우고 외침


func _elites() -> int:
	var n := 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data and (c as Enemy).data.id == sp.elite_data.id:
			n += 1
	return n + sp._warnings


func _roar_through(e: Enemy) -> void:
	var t := 0.0
	while t < 1.3:
		t += DT
		BossFrenzyRoar.tick(e, DT)
	e.phase_invuln = 0.0  # 물리 틱을 안 돌려 무적 시간이 안 줄었다: 외침이 끝난 셈
	sp.call_queue.tick(0.01)  # 외침 마지막 틱에 줄 앞에서 기다리던 정예 (게임·시뮬은 생성기가 줄을 굴린다)


func test_data_values() -> void:
	var d := load("res://data/combat/boss_frenzy.tres") as BossFrenzyData
	assert_float(d.heal_frac).is_equal_approx(0.35, 0.001)
	assert_float(d.heal_time).is_equal_approx(1.2, 0.001)
	assert_array(Array(d.elite_by_level)).is_equal([1, 1, 2])
	assert_float(d.elite_next_hp).is_equal_approx(0.3, 0.001)
	assert_float(d.summon_every_hard).is_equal_approx(5.0, 0.001)
	assert_float(d.summon_every).is_equal_approx(6.0, 0.001)


func test_roar_heals_35_points_invulnerable_then_calls_one_elite() -> void:
	var e := _boss(0)
	_frenzy(e)
	var before := e.health.current
	assert_bool(BossFrenzyRoar.roaring(e)).is_true()
	assert_float(e.phase_invuln).is_greater_equal(1.2 - 0.001)  # 무적 (막대 금빛 맥박)
	_roar_through(e)
	assert_bool(BossFrenzyRoar.roaring(e)).is_false()
	assert_int(e.health.current - before).is_between(int(e.health.max * 0.34), int(e.health.max * 0.36))  # +35%p
	assert_int(_elites()).is_equal(1)  # 외침 끝에 정예 하나 (공용 줄)
	e.health.current = int(e.health.max * 0.2)
	BossFrenzyRoar.tick(e, DT)
	assert_int(_elites()).is_equal(1)  # 보통은 하나뿐


## 무적 중 받는 피해 배율(×0)이 채우기를 막지 않는다: 그 배율은 체력 애드온 NONE·KINETIC modifier라
## heal(NONE)에도 곱해져, 첫 틱 뒤 배율이 다시 걸리면 채우기가 0이 됐다 (boss_balance 띠 시험에서 광폭 구간 ~12초).
func test_heal_survives_the_invulnerable_damage_mult() -> void:
	var e := _boss(0)
	_frenzy(e)
	var before := e.health.current
	var t := 0.0
	while t < 1.3:
		t += DT
		EnemyDamage.update_mult(e)  # 게임·시뮬은 맞을 때마다 배율을 다시 건다 (무적 = ×0)
		BossFrenzyRoar.tick(e, DT)
	assert_float(e._damage_mult).is_equal(0.0)  # 무적 배율이 실제로 걸렸다
	assert_int(e.health.current - before).is_between(int(e.health.max * 0.34), int(e.health.max * 0.36))


func test_stun_and_stagger_ignored_while_roaring() -> void:
	BossBreak.DATA.set("enabled", false)  # 옛 우두머리 기절 규칙을 본다 (무력화 끔, after_test가 되돌림 — 새 규칙은 test_boss_break)
	var e := _boss(0)
	e.stun(2.0)
	assert_float(e._stun_left).is_greater(0.0)
	_frenzy(e)
	assert_float(e._stun_left).is_equal(0.0)  # 외침이 기절을 털어 냄
	EnemyStatus.stun(e, 2.0)
	assert_float(e._stun_left).is_equal(0.0)  # 외침 중엔 안 걸림
	EnemyHits.on_poise(e, EnemyPoise.Event.STAGGER)
	assert_float(e._stun_left).is_equal(0.0)
	_roar_through(e)
	EnemyStatus.stun(e, 2.0)
	assert_float(e._stun_left).is_greater(0.0)  # 끝나면 다시 걸림


func test_hell_calls_a_second_elite_below_30_percent() -> void:
	var e := _boss(2)
	_frenzy(e)
	_roar_through(e)
	assert_int(_elites()).is_equal(1)
	e.health.current = int(e.health.max * 0.4)
	BossFrenzyRoar.tick(e, DT)
	assert_int(_elites()).is_equal(1)  # 아직 30% 위
	e.health.current = int(e.health.max * 0.29)
	BossFrenzyRoar.tick(e, DT)
	assert_int(_elites()).is_equal(2)
	BossFrenzyRoar.tick(e, DT)
	assert_int(_elites()).is_equal(2)  # 둘까지


func test_elite_waits_while_boss_is_invulnerable() -> void:
	var e := _boss(0)
	_frenzy(e)
	var t := 0.0
	while t < 1.3:
		t += DT
		BossFrenzyRoar.tick(e, DT)
	assert_float(e.phase_invuln).is_greater(0.0)  # 무적이 아직 남았다 (물리 틱 안 돌림)
	assert_int(_elites()).is_equal(0)  # 줄 앞에서 기다림
	e.phase_invuln = 0.0
	sp.call_queue.tick(0.01)
	assert_int(_elites()).is_equal(1)


func test_dead_boss_stops_the_roar() -> void:
	var e := _boss(0)
	_frenzy(e)
	e.health.kill()
	BossFrenzyRoar.tick(e, DT)
	assert_bool(BossFrenzyRoar.roaring(e)).is_false()
	assert_int(e.health.current).is_equal(0)


func test_hard_summons_every_five_seconds() -> void:
	var e := _boss(1)
	sp.set_meta(FrenzySummons.POOL, SimBuild.stage_of(e.data).waves)
	_frenzy(e)
	FrenzySummons.tick(e, sp, DT)
	assert_float(float(e.get_meta(FrenzySummons.TIMER))).is_equal_approx(5.0, 0.02)


## 광폭이 부른 정예가 쓰러져도 우두머리 싸움은 계속된다 (독립 검토 8c1f5b23: 정예의 중간 우두머리 처치 연출이 무대 우두머리까지 쓰러뜨리던 것).
func test_killing_the_summoned_elite_keeps_the_boss_alive() -> void:
	var e := _boss(0)
	_frenzy(e)
	_roar_through(e)
	var elite: Enemy = null
	for c in sp.get_children():
		if c is Enemy and c != e and (c as Enemy).data and (c as Enemy).data.id == sp.elite_data.id:
			elite = c
	assert_object(elite).is_not_null()
	assert_bool(elite.has_meta(BossFrenzyRoar.SUMMONED)).is_true()
	elite.health.kill()
	await get_tree().process_frame
	assert_bool(e.health.is_dead()).override_failure_message("정예가 쓰러지며 우두머리도 쓰러짐").is_false()
	assert_bool(sp.finale_playing()).is_false()


## 광폭이 부른 정예가 쓰러져도 중간 우두머리 부르기('mid' 대형)를 쓰지 않는다 (독립 검토 b77386c2).
func test_summoned_elite_death_does_not_use_mid_calls() -> void:
	var e := _boss(2)
	_frenzy(e)
	_roar_through(e)
	var elite: Enemy = null
	for c in sp.get_children():
		if c is Enemy and c != e and (c as Enemy).has_meta(BossFrenzyRoar.SUMMONED):
			elite = c
	assert_object(elite).is_not_null()
	BossCalls.on_killed(elite, sp)
	assert_int(int(sp.get_meta(&"mid_calls", 0))).is_equal(0)


## 보통: 외침 끝에 정예 1 + 그 전장의 다른 중간 우두머리 1 (사용자 2026-12-01, BossFrenzyData.mid_by_level).
## 한산 무리(돌격 정예·철포 대장·북잡이)에서 정예가 아닌 첫째 = 철포 대장. 부른 둘 다 SUMMONED (처치 연출·mid_calls 없음).
func test_normal_roar_calls_one_mid_boss_with_the_elite() -> void:
	var e := _boss(0)
	sp.set_meta(FrenzySummons.POOL, SimBuild.stage_of(e.data).waves)
	var pool := BossFrenzyRoar.mid_pool(sp)
	assert_bool(pool.any(func(m: EnemyData) -> bool: return m.id == sp.elite_data.id)).is_false()  # 정예는 빼고
	assert_str(String(pool[0].id)).is_equal("waegun_gunner_captain")
	_frenzy(e)
	_roar_through(e)
	sp.call_queue.tick(2.0)  # 한 순간 2묶음까지: 둘 다 차례가 온다
	var called: Array = []
	for c in sp.get_children():
		if c is Enemy and c != e and (c as Enemy).has_meta(BossFrenzyRoar.SUMMONED):
			called.append(String((c as Enemy).data.id))
	called.sort()
	assert_array(called).is_equal([String(sp.elite_data.id), "waegun_gunner_captain"])
