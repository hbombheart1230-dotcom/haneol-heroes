extends GdUnitTestSuite
## 보스 틀 (BossFrame, BossFrameData — 와키자카): 평소 갑옷 0.9, 필살은 체력 70·35% 줄과 27초 되풀이, 필살 앞 무력화 체크
## (성공 → 필살 취소 + 그로기, 실패 → 필살 0.5 영웅 체력), 체크 밖 무력화는 1초 휘청, 영웅별 깎기 배율, 군기 막는 상태.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FLAG := preload("res://data/enemies/waegun_flag.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")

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
	player.global_position = Vector2(0, 150)
	player.health.max = 200
	player.health.current = 200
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


func _boss(d: EnemyData = BOSS) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	return b


## 필살 시계를 붙이고 체력 0.69로 걸어 바로 시작 (체크 시작).
func _armed(b: Enemy) -> BossBigBeat:
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	return bb


func _hero(id: String) -> void:
	player.hero = load("res://data/heroes/%s.tres" % id) as HeroData


func test_data_is_framed_for_wakizaka_and_oidang() -> void:
	assert_object(BOSS.boss_feel.frame).is_same(FRAME)
	var frog := load("res://data/enemies/cc_frog.tres") as EnemyData  # 오이당 기술 4개 (12-13): 제 틀·제 소환 목록
	assert_str(frog.boss_feel.frame.resource_path).is_equal("res://data/combat/boss_frame_cc_frog.tres")
	assert_str(frog.boss_feel.frame.calls.resource_path).is_equal("res://data/combat/oidang_calls.tres")
	assert_float(frog.boss_feel.frame.hp_mult).is_equal_approx(0.64, 0.001)
	assert_int(frog.phases.size()).is_equal(2)
	assert_int(BOSS.phases.size()).is_equal(1)
	assert_float(BOSS.phases[0].hp_frac).is_equal(0.5)
	assert_float(BOSS.phases[0].stagger_immune).is_equal(0.0)
	for id in ["boss_general", "cc_frog", "jurchen_chieftain"]:  # 1장 우두머리 넷 모두 4기술 틀 (12-13: 갈로한·오이당·갈다합 + 와키자카 BOSS)
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(d.boss_feel.frame).override_failure_message(id).is_not_null()


func test_framed_armor_vs_unframed() -> void:
	var b := _boss()
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor, 0.001)
	var u := _boss(UnframedBoss.of(BOSS))
	assert_float(BossBreak.mult(u)).is_equal(1.0)


func test_pilsal_clock_lines_and_repeat() -> void:
	var c := BossPilsalClock.new(PackedFloat32Array([0.7, 0.35]), 27.0)
	c.tick(0.9, 30.0)
	assert_bool(c.pending).is_false()  # 줄 전에는 시간으로 걸리지 않음
	c.tick(0.69, 0.1)
	assert_bool(c.pending).is_true()
	c.take()
	c.tick(0.5, 30.0)
	assert_bool(c.pending).is_false()
	c.tick(0.34, 0.1)
	assert_bool(c.pending).is_true()
	c.take()
	c.tick(0.3, 26.8)
	assert_bool(c.pending).is_false()
	c.tick(0.3, 0.3)
	assert_bool(c.pending).is_true()  # 27초마다
	var d := BossPilsalClock.new(PackedFloat32Array([0.7, 0.35]), 27.0)
	d.tick(0.2, 0.1)  # 두 줄을 한꺼번에: 겹치지 않고 하나씩 (12-23: 줄마다 하나, 사라지지 않게)
	assert_bool(d.pending).is_true()
	d.take()
	assert_bool(d.pending).is_true()
	d.take()
	d.tick(0.2, 0.1)
	assert_bool(d.pending).is_false()


func test_pilsal_arms_at_line_not_timer() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	assert_object(bb.clock).is_not_null()
	for i in 40:  # 35초 시계가 아니라 체력 줄
		bb.tick(1.0)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)
	assert_bool(BossBreakCheck.checking(b)).is_true()
	assert_float(b.attack.hold_left).is_greater_equal(FRAME.check_time - 0.01)


func test_check_resets_gauge_and_armors() -> void:
	var b := _boss()
	b.poise.gauge = b.poise.gauge_max * 0.5
	_armed(b)
	assert_float(b.poise.gauge).is_equal(0.0)
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.check_armor, 0.001)


func test_check_success_cancels_pilsal_and_opens_groggy() -> void:
	_hero("yi_sun_sin")
	var b := _boss()
	var bb := _armed(b)
	b.set_meta(BossCheckWindows.UNTIL, now + 1.0)  # 1장은 흰 받아치기 창 안에서만 깎인다 (BossCheckWindows)
	BossBreak.chip(b, b.poise.gauge_max)  # 창 안 맞음 (1장 창당 상한 끔 = 메인 12-10)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_int(bb.state).is_equal(BossBigBeat.State.DOWN)  # 필살 취소 → 쓰러짐 창
	assert_bool(BossBreakCheck.checking(b)).is_false()
	assert_float(b._stun_left).is_greater_equal(FRAME.groggy_time - 0.01)
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.groggy_mult, 0.001)
	b.health.current -= int(b.health.max * (FRAME.groggy_cap + 0.01))  # 상한만큼 깎임 → 일찍 끝
	BossBreak.on_damage(b, 10, false)
	BossBreak.tick(b, 0.016)
	assert_bool(BossBreak.broken(b)).is_false()
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor, 0.001)
	assert_bool(b.has_meta(BossBreak.LOCK_UNTIL)).is_false()


func test_check_fail_pilsal_hits_half_hero_hp() -> void:
	var b := _boss()
	var bb := _armed(b)
	now += FRAME.check_time + 0.1
	BossBreak.tick(b, 0.016)
	assert_bool(BossBreakCheck.checking(b)).is_false()
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)  # 필살은 그대로
	var chain := b.data.boss_feel.big_beat.attack
	assert_int(BossFrame.hit_damage(b, chain, player)).is_equal(roundi(200 * FRAME.pilsal_hit_frac))  # 한 타가 사슬 전부 → 0.5 (사용자 12-14 다 맞으면 50%)
	assert_object(chain.follow_up).is_null()  # 칼바람 쓸기 한 번 (4기술, 12-13)
	var plain: EnemyAttackData = BOSS.patterns[1]  # 끌기: 작은 수 — 필살 밖 작은 수는 데이터 피해
	assert_int(BossFrame.hit_damage(b, plain, player)).is_equal(plain.damage)
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]  # 먼 돌진 (뽑기): 큰 수 — 영웅 최대 체력 × big_hit_frac (필살보다 작게)
	assert_int(BossFrame.hit_damage(b, big, player)).is_equal(roundi(200 * FRAME.big_hit_frac))
	var u := _boss(UnframedBoss.of(BOSS))
	assert_int(BossFrame.hit_damage(u, big, player)).is_equal(BigHit.damage(u, big, player))


func test_plain_break_is_short_stagger() -> void:
	var b := _boss()
	BossBreak.chip(b, b.poise.gauge_max * 2.0)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_float(b._stun_left).is_equal_approx(FRAME.plain_break_time, 0.01)
	assert_float(BossBreak.mult(b)).is_equal(1.0)
	now += FRAME.plain_break_time + 0.05
	BossBreak.tick(b, 0.016)
	assert_bool(BossBreak.broken(b)).is_false()
	assert_bool(b.has_meta(BossBreak.LOCK_UNTIL)).is_false()  # 잠금 없음


func test_check_chip_uses_hero_k() -> void:
	var got := {}
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		_hero(id)
		var b := _boss()
		_armed(b)
		b.set_meta(BossCheckWindows.UNTIL, now + 1.0)  # 창 안
		BossBreak.chip(b, 0.001 * b.poise.gauge_max)
		got[id] = b.poise.gauge / b.poise.gauge_max
		b.queue_free()
	assert_float(float(got["yi_sun_sin"]) / float(got["gwanggaeto"])).is_equal_approx(FRAME.check_k[&"yi_sun_sin"] / FRAME.check_k[&"gwanggaeto"], 0.01)  # 데이터에서 (사임당 6→8, 메인 12-13 원인 고침)
	assert_float(float(got["sejong"]) / float(got["shin_saimdang"])).is_equal_approx(FRAME.check_k[&"sejong"] / FRAME.check_k[&"shin_saimdang"], 0.01)
	var hd := HeroData.new()
	hd.id = &"someone"
	player.hero = hd
	var c := _boss()
	assert_float(BossFrame.check_k(c, FRAME)).is_equal(FRAME.check_k_default)


func test_flag_guard_while_alive() -> void:
	var b := _boss()
	var flag: Enemy = sp.spawn_at(FLAG, Vector2(120, 0))
	flag.set_physics_process(false)
	BossFrame.note_plant(b, flag)
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor * BossFrame.guard_for(1, FRAME), 0.001)  # 하나 남음 = .8 (12-22 남은 수로)
	flag.health.kill()
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor, 0.001)
	BossBreak.tick(b, 0.016)  # 배율이 바뀌면 받는 피해 배율을 새로
	assert_float(b._damage_mult).is_equal_approx(FRAME.armor, 0.01)


func test_unframed_flag_does_not_guard() -> void:
	var u := _boss(UnframedBoss.of(BOSS))
	var flag: Enemy = sp.spawn_at(FLAG, Vector2(120, 0))
	flag.set_physics_process(false)
	BossFrame.note_plant(u, flag)
	assert_float(BossBreak.mult(u)).is_equal(1.0)


func test_pilsal_chain_hit_is_fraction_only() -> void:  # 12-14 '다 맞으면 50%': 사슬 타는 몫만, 데이터 피해로 올리지 않음
	var d := load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	var b := _boss(d)
	BossBigBeat.attach(b, d.boss_feel.big_beat)
	player.health.max = 90
	var claw: EnemyAttackData = d.boss_feel.big_beat.attack.follow_up
	var frac := BossFrame.chain_frac(d.boss_feel.frame, claw)  # 메인 승인 12-16 필살 고조: 타마다 제 몫 (첫 발톱 0.04)
	assert_float(frac).is_equal_approx(claw.frame_hp_frac, 0.0001)
	assert_int(claw.damage).is_greater(roundi(90 * frac))  # 데이터 18 > 몫 4
	assert_int(BossFrame.hit_damage(b, claw, player)).is_equal(roundi(90 * frac))


func test_pilsal_chain_hit_follows_chosen_difficulty() -> void:  # 12-14: 보통 50 → 어려움 ×1.3 → 지옥 ×1.6
	var b := _boss()
	BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	var chain := b.data.boss_feel.big_beat.attack
	for mode in 3:
		b.difficulty_mode = mode
		assert_int(BossFrame.hit_damage(b, chain, player)).is_equal(roundi(200 * FRAME.pilsal_hit_frac * FRAME.pilsal_level_mult[mode]))
	assert_float(BossFrame.level_mult(FRAME, 5)).is_equal(FRAME.pilsal_level_mult[-1])  # 표 밖은 마지막 값
