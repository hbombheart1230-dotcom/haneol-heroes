extends GdUnitTestSuite
## 따라붙는 내닫기 (BossChaseDash, ChaseDashData — 사용자 0.4.3 안 B): 영웅이 가장 먼 공격 거리보다 멀면 예고 뒤 짧게 내달려
## 거리를 좁힌다 (맞히는 공격 아님). 공격 거리 안에서는 하지 않고, 예고·내닫기 중엔 공격을 시작하지 않으며, 단계 전환 무적이면 그만둔다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const COMMANDER := "res://data/enemies/waegun_commander.tres"
const MID := "res://data/enemies/waegun_elite.tres"
const DT := 1.0 / 60.0


func after_test() -> void:
	BossBreak.DATA.set("enabled", true)
	BossSim.reset_globals()


func _rig(path: String, gap: float) -> Array:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	add_child(sp)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, gap)
	sp.target = p
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(path)
	sp.add_child(e)
	e.set_physics_process(false)
	e.target = p
	e.global_position = Vector2.ZERO
	var s := BossStaging.of(e)
	if s == null:
		s = BossStaging.attach(sp, e)
	e.attack.hold_left = 0.0  # 등장 멈춤은 시험에서 뺀다
	return [e, s.chase, p, s]


## 내닫기 한 번이 끝날 때까지 (또는 n틱) 진행하며 내닫는 속도로 옮긴다 (적 물리는 끔).
func _run(e: Enemy, c: BossChaseDash, ticks: int) -> void:
	for i in ticks:
		c.tick(DT)
		var v := BossChaseDash.velocity_of(e)
		if v != Vector2.INF:
			e.global_position += v * DT


func test_bosses_and_melee_mids_have_it_ranged_and_support_do_not() -> void:
	# 오이당(cc_frog)은 움직이는 거인 (12-14): 따라붙기 대신 크게 뛰기 (test_oidang_giant)
	for id in ["waegun_commander", "boss_general", "jurchen_chieftain", "waegun_elite", "elite_warrior", "jurchen_elite", "cc_mantis"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(d.boss_feel.chase_dash).override_failure_message(id).is_not_null()
	for id in ["waegun_gunner_captain", "waegun_drummer", "khitan_bow_captain", "khitan_shaman", "jurchen_bow_captain", "jurchen_horn",
			"cc_hopper_captain", "cc_beetle_drummer"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(d.boss_feel.chase_dash if d.boss_feel else null).override_failure_message(id).is_null()
	var boss := load("res://data/enemies/feel/boss_chase_dash.tres") as ChaseDashData
	var mid := load("res://data/enemies/feel/mid_chase_dash.tres") as ChaseDashData
	assert_float(boss.max_dist).is_greater(mid.max_dist)  # 우두머리 길고 세게, 중간 짧고 약하게
	assert_float(boss.speed).is_greater(mid.speed)
	assert_int(boss.contact_damage).is_equal(0)  # 따라붙기만 (기본)
	assert_int(mid.contact_damage).is_equal(0)


func test_far_hero_gets_a_telegraphed_dash_that_closes_the_gap() -> void:
	var r := _rig(COMMANDER, 1100.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	var s: BossStaging = r[3]
	assert_float(c.threshold()).is_greater_equal(660.0)  # 먼 돌진(620) + 여유 밖에서만
	var started := EnemyAttack.windups_started
	c.tick(DT)
	assert_int(c.state).is_equal(BossChaseDash.State.WINDUP)
	assert_int(c.windup_serial).is_equal(1)  # 예고 시작마다 번호 (등 뒤 알림 BehindTell)
	assert_int(EnemyAttack.windups_started).is_equal(started + 1)
	assert_bool(s.can_start(e.global_position)).is_false()  # 예고 중엔 공격 시작 안 함
	assert_object(BossChaseDash.velocity_of(e)).is_equal(Vector2.INF)  # 예고 중엔 걷기 그대로
	_run(e, c, int(c.data.windup / DT) + 2)
	assert_int(c.state).is_equal(BossChaseDash.State.DASH)
	_run(e, c, 120)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)
	assert_int(c.dashes).is_equal(1)
	assert_float(e.global_position.y).is_equal_approx(c.data.max_dist, 30.0)  # 최대 거리만큼 영웅 쪽으로
	_run(e, c, 30)
	assert_int(c.dashes).is_equal(1)  # 쉬는 동안 다시 안 함


func test_no_dash_inside_attack_reach_or_near_the_hero() -> void:
	var r := _rig(COMMANDER, 600.0)  # 먼 돌진이 닿는 거리 = 기존 공격 몫
	var c: BossChaseDash = r[1]
	_run(r[0], c, 60)
	assert_int(c.dashes).is_equal(0)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)


func test_phase_invuln_cancels_the_telegraph() -> void:
	var r := _rig(COMMANDER, 1100.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	c.tick(DT)
	assert_int(c.state).is_equal(BossChaseDash.State.WINDUP)
	e.phase_invuln = 1.0
	c.tick(DT)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)
	_run(e, c, 60)
	assert_int(c.dashes).is_equal(0)


func test_mid_boss_dash_is_shorter_and_starts_closer() -> void:
	var r := _rig(MID, 700.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	assert_float(c.threshold()).is_less(660.0)
	_run(e, c, int(c.data.windup / DT) + 120)
	assert_int(c.dashes).is_equal(1)
	assert_float(e.global_position.y).is_equal_approx(c.data.max_dist, 30.0)


func test_chance_spreads_dashes_deterministically() -> void:
	var r := _rig(COMMANDER, 5000.0)
	var c: BossChaseDash = r[1]
	c.data = c.data.duplicate() as ChaseDashData
	c.data.chance = 0.5
	c.data.cooldown = 0.1
	c.data.max_dist = 10.0  # 거의 제자리: 늘 멀리
	c.data.min_dist = 0.0
	_run(r[0], c, 600)
	var first := c.dashes
	assert_int(first).is_greater(0)
	var r2 := _rig(COMMANDER, 5000.0)
	var c2: BossChaseDash = r2[1]
	c2.data = c.data
	_run(r2[0], c2, 600)
	assert_int(c2.dashes).is_equal(first)  # 씨앗과 무관하게 같은 횟수


## 내닫기 시작까지 (예고가 끝날 때까지) 진행한다.
func _to_dash(e: Enemy, c: BossChaseDash) -> void:
	_run(e, c, int(c.data.windup / DT) + 2)
	assert_int(c.state).is_equal(BossChaseDash.State.DASH)


## 우두머리는 맞아도 멈추지 않으니 (EnemyAIData.boss_freeze_scale 0, 2026-12-01 업계 기준) 타격 멈춤으로는 안 끊기고,
## 기술 기절(×boss_cc_scale로 짧아도)·휘청 게이지가 찬 휘청·쓰러진 영웅에는 끊긴다 (사용자 OK 업계 기준, 메인 결정).
func test_stunned_boss_or_fallen_hero_stops_the_dash() -> void:
	BossBreak.DATA.set("enabled", false)  # 옛 우두머리 기절 규칙을 본다 (무력화 끔, after_test가 되돌림 — 새 규칙은 test_boss_break)
	var r := _rig(COMMANDER, 1100.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	_to_dash(e, c)
	e.freeze(0.5)  # 타격 멈춤: 우두머리는 떨림만, 내닫기는 이어진다
	c.tick(DT)
	assert_int(c.state).is_equal(BossChaseDash.State.DASH)
	e.stun(1.0)
	c.tick(DT)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)
	var r3 := _rig(COMMANDER, 1100.0)  # 휘청 게이지가 차면 (피해로) 휘청 → 내닫기 멈춤
	var e3: Enemy = r3[0]
	var c3: BossChaseDash = r3[1]
	_to_dash(e3, c3)
	e3.health.damage(int(ceil(e3.poise.gauge_max)) + 1)
	assert_int(e3.poise.staggers).is_equal(1)
	c3.tick(DT)
	assert_int(c3.state).is_equal(BossChaseDash.State.IDLE)
	var r2 := _rig(COMMANDER, 1100.0)
	var c2: BossChaseDash = r2[1]
	var p: Player = r2[2]
	_to_dash(r2[0], c2)
	p.health.current = 0  # 쓰러진 영웅에게 계속 내닫지 않는다
	c2.tick(DT)
	assert_int(c2.state).is_equal(BossChaseDash.State.IDLE)


func test_slowed_boss_still_covers_the_aimed_distance() -> void:
	BossBreak.DATA.set("enabled", false)  # 옛 우두머리 기절 규칙을 본다 (무력화 끔, after_test가 되돌림 — 새 규칙은 test_boss_break)
	var r := _rig(COMMANDER, 1100.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	e.slow(0.5, 30.0)  # 느려져도 갈 거리만큼 (예전엔 시간으로 재서 반만 갔다)
	_to_dash(e, c)
	var y0 := e.global_position.y
	for i in 240:  # 이 내닫기가 끝날 때까지 (쿨타임 2.8초 뒤 다음 예고가 시작되기 전에 멈춘다)
		if c.state != BossChaseDash.State.DASH:
			break
		_run(e, c, 1)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)
	assert_float(e.global_position.y - y0).is_equal_approx(c.travel, 20.0)


func test_hero_walking_in_stops_the_dash_at_stop_dist() -> void:
	var r := _rig(COMMANDER, 760.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	var p: Player = r[2]
	_to_dash(e, c)
	for i in 120:  # 영웅이 마주 걸어온다: 지나치지 않고 stop_dist 앞에서 멈춘다
		p.global_position.y -= 300.0 * DT
		_run(e, c, 1)
		if c.state == BossChaseDash.State.IDLE:
			break
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)
	assert_float(p.global_position.y - e.global_position.y).is_greater(c.data.stop_dist - 30.0)


func test_slowed_mid_dash_still_covers_the_aimed_distance() -> void:
	BossBreak.DATA.set("enabled", false)  # 옛 우두머리 기절 규칙을 본다 (무력화 끔, after_test가 되돌림 — 새 규칙은 test_boss_break)
	var r := _rig(COMMANDER, 1100.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	_to_dash(e, c)
	var y0 := 0.0  # 예고 동안은 제자리 (_to_dash는 내닫기 첫 틱 몇 개까지 돈다)
	var aimed := c.travel
	_run(e, c, 3)
	e.slow(0.3, 30.0)  # 도중에 느려져도 끝은 남은 거리가 정한다 (시간 기한 없음)
	for i in 600:  # 이번 내닫기가 끝날 때까지만 (쉼 뒤 다음 내닫기는 빼고)
		_run(e, c, 1)
		if c.state == BossChaseDash.State.IDLE:
			break
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)
	assert_float(e.global_position.y - y0).is_equal_approx(aimed, 20.0)


func test_call_shout_or_summon_hold_stops_the_dash() -> void:
	var r := _rig(COMMANDER, 1100.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	_to_dash(e, c)
	BossChaseDash.interrupt(e)  # 대형 부르기 외침 (BossCalls._try)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)
	var r2 := _rig(COMMANDER, 1100.0)
	var e2: Enemy = r2[0]
	var c2: BossChaseDash = r2[1]
	_to_dash(e2, c2)
	e2.attack.hold(0.5)  # 주기 소환 외침 등 공격 붙잡힘
	c2.tick(DT)
	assert_int(c2.state).is_equal(BossChaseDash.State.IDLE)
	var s2: BossStaging = r2[3]
	assert_bool(s2.chase.busy()).is_false()


func test_stuck_dash_ends_after_grace() -> void:
	var r := _rig(COMMANDER, 1100.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	_to_dash(e, c)
	for i in int(c.data.stuck_grace / DT) + 3:  # 벽에 막힌 셈: 움직이지 않게 tick만
		c.tick(DT)
	assert_int(c.state).is_equal(BossChaseDash.State.IDLE)


## 맞은 기록: 내닫기 몸통 피해는 enemy.gd의 HitLog.cur 창 밖에서 나므로 우두머리를 직접 넣는다 (곁에 닿던 졸병이 아니라).
func test_contact_hit_is_logged_to_the_boss() -> void:
	var r := _rig(COMMANDER, 0.0)
	var e: Enemy = r[0]
	var c: BossChaseDash = r[1]
	var p: Player = r[2]
	var grunt: Enemy = auto_free(ENEMY_SCENE.instantiate())
	p.contact_src = grunt
	c.data = c.data.duplicate()
	c.data.contact_damage = 5
	c._contact()
	assert_object(p.hit_log.src).is_same(e)
	assert_object(HitLog.cur).is_null()
