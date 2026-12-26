extends GdUnitTestSuite
## 보스 틀 적장 이빨 (12-10, 틀이 걸린 우두머리만): 욕심 벌 털기 (쉬지 않고 때리면 충격파, 내닫기·틈이 사슬을 끊음, 허락된 상태만,
## 영웅 체력 몫 피해·밀치기만), 몰아치기 (공격 사이 틈 ×gap_mult, 몫 피해 이어치기 예고 바닥 0.45초), 회복 끝 비켜서기.
## 틀 없는 우두머리는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0


## 대장 결정타(BossCommit)는 끄고 이 장치만 본다 (결정타는 test_boss_commit).
var _commit_was: bool


func before() -> void:
	_commit_was = CommitSwitchData.get_default().enabled
	CommitSwitchData.get_default().enabled = false


func after() -> void:
	CommitSwitchData.get_default().enabled = _commit_was


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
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
	b.attack._cooldown = 1.0
	b.attack.last_kind = -1
	return b


## 영웅이 secs초 동안 every초마다 때린다 (내닫지 않음). 마지막 맞음 시각에 멈춘다.
func _hits(b: Enemy, secs: float, every: float = 0.3) -> void:
	var t := 0.0
	while t <= secs + 0.001:
		Brace.on_hit(b)
		now += every
		t += every
	now -= every


func test_greed_streak_pure() -> void:
	assert_float(Brace.streak_start(5.0, -INF, 5.0, 0.75)).is_equal(5.0)  # 처음
	assert_float(Brace.streak_start(4.0, 4.5, 5.0, 0.75)).is_equal(4.0)  # 이어짐
	assert_float(Brace.streak_start(4.0, 4.0, 5.0, 0.75)).is_equal(5.0)  # 틈
	assert_float(Brace.streak_start(4.0, 4.8, 5.0, 0.75, true)).is_equal(5.0)  # 내닫기
	assert_bool(Brace.should_shove(4.0, -INF, 5.2, FRAME.brace)).is_true()
	assert_bool(Brace.should_shove(4.5, -INF, 5.6, FRAME.brace)).is_false()  # 1.1초뿐
	assert_bool(Brace.should_shove(4.0, 3.0, 5.2, FRAME.brace)).is_false()  # 지난 털기 4초 안


func test_greed_streak_resets_on_dash_and_gap() -> void:
	var b := _boss()
	_hits(b, 0.9)
	assert_float(float(b.get_meta(Brace.START))).is_equal_approx(100.0, 0.001)
	player._since_dash_start = 0.1  # 지난 맞음 뒤 내닫음
	now += 0.3
	Brace.on_hit(b)
	assert_float(float(b.get_meta(Brace.START))).is_equal_approx(now, 0.001)
	player._since_dash_start = INF
	now += FRAME.brace.streak_gap + 0.1  # 쉬었다
	Brace.on_hit(b)
	assert_float(float(b.get_meta(Brace.START))).is_equal_approx(now, 0.001)
	_hits(b, 1.5)  # 내닫고 치고 내닫기: 0.6초마다 내닫으면 털기 없음
	var b2 := _boss()
	for i in 8:
		player._since_dash_start = 0.05 if i % 2 == 0 else INF
		Brace.on_hit(b2)
		now += 0.3
	assert_object(b2.attack.data).is_not_same(FRAME.brace.attack)


func test_greed_fires_after_greed_time() -> void:
	var b := _boss()
	_hits(b, 0.9)
	assert_object(b.attack.data).is_not_same(FRAME.brace.attack)  # 0.9초는 아직
	var before := b.attack.data
	now += 0.3
	Brace.on_hit(b)
	now += 0.3
	Brace.on_hit(b)
	var a := b.attack
	assert_object(a.data).is_same(FRAME.brace.attack)
	assert_int(a.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(a._windup_total).is_equal_approx(FRAME.brace.attack.windup, 0.001)
	assert_float(a._windup_total).is_greater_equal(0.5)  # 읽히는 털기 (①에 합침, 메인 12-13: 0.35 → 0.55)
	assert_int(int(b.get_meta(Brace.COUNT))).is_equal(1)
	assert_float(float(b.get_meta(Brace.SHOVED))).is_equal_approx(now, 0.001)
	_hits(b, 1.5)  # 4초 잠금 안에는 또 안 턴다
	assert_int(int(b.get_meta(Brace.COUNT))).is_equal(1)
	a.tick(FRAME.brace.attack.windup + 0.05, b.global_position, player)  # 친다: 맞고 밀림
	assert_int(a.state).is_equal(EnemyAttack.State.RECOVER)
	assert_int(player.health.current).is_equal(200 - roundi(200 * FRAME.brace.attack.frame_hp_frac))
	EnemyActions.on_attack_result(b, EnemyAttack.Result.HIT)
	assert_object(a.data).is_same(before)  # 원래 공격으로
	assert_bool(a._skip_follow).is_true()
	assert_bool(b.has_meta(Brace.BEFORE)).is_false()


func test_greed_only_in_allowed_states() -> void:
	var cases := ["broken", "check", "roar", "invuln", "windup", "chain", "dash", "hero_invuln", "far", "hold"]
	for c: String in cases:
		var b := _boss()
		_hits(b, 0.9)
		match c:
			"broken": b.set_meta(BossBreak.UNTIL, now + 2.0)
			"check": b.set_meta(BossBreakCheck.UNTIL, now + 2.0)
			"roar": b.set_meta(BossFrenzyRoar.ROAR, {"left": 3.0, "per_s": 0.0, "acc": 0.0})
			"invuln": b.phase_invuln = 1.0
			"windup": b.attack.state = EnemyAttack.State.WINDUP
			"chain": b.attack._chained = true
			"dash": player._dash_time_left = 0.1
			"hero_invuln": player.grant_invulnerability(0.3)
			"far": player.global_position = Vector2(0, 400)
			"hold": b.attack.hold(1.0)
		var before := b.attack.data
		now += 0.3
		Brace.on_hit(b)
		assert_object(b.attack.data).override_failure_message(c).is_same(before)
		player._dash_time_left = 0.0
		player._skill_invuln = 0.0
		player.global_position = Vector2(0, 100)
		b.queue_free()


func test_greed_restores_when_dropped() -> void:
	var b := _boss()
	var before := b.attack.data
	_hits(b, 1.5)
	assert_object(b.attack.data).is_same(FRAME.brace.attack)
	b.attack.cancel()  # 무력화 등으로 예고가 끊김
	BossFrame.tick(b, FRAME)
	assert_object(b.attack.data).is_same(before)
	assert_bool(b.has_meta(Brace.BEFORE)).is_false()


func test_greed_attack_damage_and_no_bind() -> void:
	var b := _boss()
	var g: EnemyAttackData = FRAME.brace.attack
	assert_int(g.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_float(g.windup).is_equal_approx(0.55, 0.001)  # ①에 합친 털기, 읽히게 0.35 → 0.55 (메인 12-13)
	assert_float(g.radius).is_between(150.0, 180.0)
	assert_float(g.push_distance).is_equal_approx(360.0, 0.5)  # 털기 밀림 360 (메인 12-11 승인, 예전 160~200)
	assert_float(g.root_time).is_equal(0.0)
	assert_float(g.wall_slam_root).is_equal(0.0)
	assert_int(g.hero_knock).is_equal(0)
	assert_float(g.frame_hp_frac).is_between(0.09, 0.13)  # 1장 띠로 낮춤 (12-10)
	assert_int(BossFrame.hit_damage(b, g, player)).is_equal(roundi(200 * g.frame_hp_frac))
	assert_bool(BigHit.is_big(g)).is_false()  # 큰 한 방 밀림(big_push)이 아니라 제 밀치기만


func test_unframed_greed_and_step_untouched() -> void:
	var u := _boss(UnframedBoss.of(BOSS))
	for i in 10:
		BossFrame.on_hit(u)
		now += 0.2
	assert_bool(u.has_meta(Brace.START)).is_false()
	u.set_meta(BossFrameStep.STEP, {"dir": Vector2.RIGHT, "left": 100.0, "last": Vector2.ZERO, "stuck": 0.0})
	assert_vector(BossFrameStep.velocity_of(u)).is_equal(Vector2.INF)
	var c := BossLevels.apply(UnframedBoss.of(BOSS), 0)
	for i in BOSS.patterns.size():
		assert_float((c.patterns[i] as EnemyAttackData).cooldown).is_equal((BOSS.patterns[i] as EnemyAttackData).cooldown)
		assert_float((c.patterns[i] as EnemyAttackData).recovery).is_equal((BOSS.patterns[i] as EnemyAttackData).recovery)


func test_gap_mult_framed() -> void:
	assert_float(FRAME.gap_mult).is_equal_approx(0.85, 0.001)  # 1장 띠로 낮춤 (12-10)
	var c := BossLevels.apply(BOSS, 0)
	for i in BOSS.patterns.size():
		var o: EnemyAttackData = BOSS.patterns[i]
		var n: EnemyAttackData = c.patterns[i]
		assert_float(n.cooldown).is_equal_approx(o.cooldown * FRAME.gap_mult, 0.001)
		if o.follow_up == null or n.follow_if_evaded:
			assert_float(n.recovery).is_equal_approx(o.recovery * FRAME.gap_mult, 0.001)
		else:
			assert_float(n.recovery).is_equal_approx(o.recovery, 0.001)  # 이어치기 안 틈은 그대로
		assert_float(n.miss_recovery).is_equal(o.miss_recovery)  # 빗나간 돌진 빈틈 그대로
	var dash: EnemyAttackData = c.patterns[0]  # 3연 베기 마무리 (duel_combo3)
	assert_float(dash.follow_up.follow_up.recovery).is_equal_approx(BOSS.patterns[0].follow_up.follow_up.recovery * FRAME.gap_mult, 0.001)
	var ph: EnemyAttackData = c.phases[0].patterns[2]
	assert_float(ph.cooldown).is_equal_approx((BOSS.phases[0].patterns[2] as EnemyAttackData).cooldown * FRAME.gap_mult, 0.001)


func test_chain_read_keeps_min_tell() -> void:
	var b := _boss()
	player._since_dash_start = 0.3
	player.grant_invulnerability(0.15)
	var a := b.attack
	a.data = BOSS.patterns[0].follow_up.follow_up  # 연타 셋째 (예고 0.6)
	a._chained = true
	assert_bool(a.begin_windup(b.global_position, player)).is_true()
	EnemyActions.on_windup(b)
	assert_float(a._windup_total).is_equal_approx(FRAME.chain_min_tell, 0.001)  # 0.25가 아니라 0.45


## 와키 세 자락 둘째 타 (12-26): 보통에서만 읽혀도 0.60초, 어려움·지옥과 셋째 타는 0.45초 그대로.
func test_second_cut_keeps_its_own_floor_on_normal() -> void:
	var two: EnemyAttackData = BOSS.patterns[0].follow_up
	for x: Array in [[two, 0, 0.6], [two, 1, FRAME.chain_min_tell], [two, 2, FRAME.chain_min_tell], [two.follow_up, 0, FRAME.chain_min_tell]]:
		var b := _boss()
		b.difficulty_mode = x[1]
		player._since_dash_start = 0.3
		player.grant_invulnerability(0.15)
		var a := b.attack
		a.data = x[0]
		a._chained = true
		assert_bool(a.begin_windup(b.global_position, player)).is_true()
		EnemyActions.on_windup(b)
		assert_float(a._windup_total).is_equal_approx(x[2], 0.001)
	assert_float(BossFrameRead.own_floor(two, 0, 0.45, 0.5)).is_equal_approx(0.5, 0.001)  # 적힌 예고보다 길게는 안 한다


func test_step_after_recover_only_when_free() -> void:
	var b := _boss()
	var a := b.attack
	a.state = EnemyAttack.State.RECOVER
	BossFrameStep.tick(b, FRAME)
	a.state = EnemyAttack.State.READY
	BossFrameStep.tick(b, FRAME)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()
	var v := BossFrameStep.velocity_of(b)
	assert_float(v.length()).is_equal_approx(b.move_speed * FRAME.step_speed_mult * b.speed_scale(), 0.5)
	var to_hero := (player.global_position - b.global_position).normalized()
	assert_float(v.normalized().dot(to_hero)).is_between(-0.5, -0.1)  # 옆으로, 조금 뒤로
	var first := v.normalized()
	b.global_position += first * (FRAME.step_px + 1.0)  # 다 갔다
	BossFrameStep.tick(b, FRAME)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()
	b.global_position = Vector2.ZERO
	a.state = EnemyAttack.State.RECOVER
	BossFrameStep.tick(b, FRAME)
	a.state = EnemyAttack.State.READY
	BossFrameStep.tick(b, FRAME)
	assert_float(BossFrameStep.velocity_of(b).normalized().dot(first)).is_less(0.0)  # 옆을 번갈아
	b.set_meta(BossBreak.UNTIL, now + 2.0)  # 무력화: 그만
	BossFrameStep.tick(b, FRAME)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()
	for c: String in ["broken", "check", "roar", "chain"]:
		b.remove_meta(BossBreak.UNTIL)
		match c:
			"broken": b.set_meta(BossBreak.UNTIL, now + 2.0)
			"check": b.set_meta(BossBreakCheck.UNTIL, now + 2.0)
			"roar": b.set_meta(BossFrenzyRoar.ROAR, {"left": 3.0, "per_s": 0.0, "acc": 0.0})
			"chain": a._chained = true
		a.state = EnemyAttack.State.RECOVER
		BossFrameStep.tick(b, FRAME)
		a.state = EnemyAttack.State.READY
		BossFrameStep.tick(b, FRAME)
		assert_bool(b.has_meta(BossFrameStep.STEP)).override_failure_message(c).is_false()
		b.remove_meta(BossBreakCheck.UNTIL)
		b.remove_meta(BossFrenzyRoar.ROAR)
		a._chained = false


func test_step_dir_pure() -> void:
	var d := BossFrameStep.step_dir(Vector2(0, 100), 1.0, 0.0)
	assert_float(absf(d.dot(Vector2.DOWN))).is_less(0.001)
	assert_float(d.length()).is_equal_approx(1.0, 0.001)
	assert_float(BossFrameStep.step_dir(Vector2(0, 100), -1.0, 0.4).dot(Vector2.DOWN)).is_less(0.0)


## 이미 멀리 달아난 영웅에게서는 비켜 서지도 물러나지도 않는다 (12-23).
func test_no_step_when_the_hero_is_already_far() -> void:
	var b := _boss()
	player.global_position = b.global_position + Vector2(0, FRAME.step_within + 60.0)
	BossFrameStep.start(b, FRAME)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_false()
	player.global_position = b.global_position + Vector2(0, 120.0)
	BossFrameStep.start(b, FRAME)
	assert_bool(b.has_meta(BossFrameStep.STEP)).is_true()
