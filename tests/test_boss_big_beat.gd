extends GdUnitTestSuite
## 우두머리 큰 박자 (BossBigBeat, BigBeatData): 시계가 차면 쉬는 틈에 큰 기술로 바꿔 끼우고, 외침부터 쓰러짐 창 끝까지
## 다른 적은 새 예고를 시작하지 않으며(BossHush), 사슬이 끝나면 쓰러짐 창(휘청)이 열린다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const TRASH := preload("res://data/enemies/chaser.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)  # 화면 안 (BossStaging.can_start)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _beat() -> BigBeatData:
	var d := BigBeatData.new()
	var atk := EnemyAttackData.new()
	atk.kind = EnemyAttackData.Kind.SHOCKWAVE  # 왜장 공격에 없는 종류: 바로 전 종류와 겹쳐 막히지 않게
	atk.trigger_range = 2000.0
	atk.windup = 1.0
	atk.radius = 120.0
	atk.recovery = 0.4
	atk.bypass_cap = true
	d.attack = atk
	d.every = 35.0
	d.first = 5.0
	d.cue = 0.5
	d.down_time = 2.5
	return d


func _boss() -> Enemy:
	var b: Enemy = sp.spawn_at(UnframedBoss.of(BOSS), Vector2.ZERO)  # 공용 규칙 (와키자카 보스 틀은 test_boss_frame)
	b.set_physics_process(false)
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	return b


func _trash() -> Enemy:
	var e: Enemy = sp.spawn_at(TRASH, Vector2(200, 100))
	e.set_physics_process(false)
	return e


## 큰 박자와 우두머리 공격을 함께 dt씩 n번 돌린다.
func _run(bb: BossBigBeat, b: Enemy, secs: float, dt: float = 0.05) -> void:
	var t := 0.0
	while t < secs:
		bb.tick(dt)
		b.attack.tick(dt, b.global_position, player)
		b._stun_left = maxf(b._stun_left - dt, 0.0)
		t += dt


func test_clock_arms_on_rest_and_hushes_others() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	b.attack.hold(100.0)  # 우두머리는 평소 공격을 하지 않게 붙잡아 둔다 (큰 박자 외침이 hold를 더 길게 하지 않음)
	bb.tick(4.9)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_bool(BossHush.holds(_trash())).is_false()
	bb.tick(0.2)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)
	assert_object(b.attack.data).is_same(bb.data.attack)
	assert_bool(BossBigBeat.active(b)).is_true()
	assert_bool(BossHush.holds(_trash())).is_true()  # 외침 때부터 주변 새 예고 멈춤
	assert_int(int(b.get_meta(BossBigBeat.COUNT, 0))).is_equal(1)


func test_waits_while_boss_busy() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	b.attack.data = b.attack.patterns[0]
	assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
	bb.tick(5.5)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)  # 예고 중엔 끼우지 않는다
	assert_bool(BossBigBeat.can_arm(b.attack, false, false, false, false)).is_false()
	b.attack.cancel()
	assert_bool(BossBigBeat.can_arm(b.attack, false, false, false, false)).is_true()
	assert_bool(BossBigBeat.can_arm(b.attack, true, false, false, false)).is_false()  # 단계 넘김 대기
	assert_bool(BossBigBeat.can_arm(b.attack, false, true, false, false)).is_false()  # 광폭 외침
	assert_bool(BossBigBeat.can_arm(b.attack, false, false, true, false)).is_false()  # 기절
	assert_bool(BossBigBeat.can_arm(b.attack, false, false, false, true)).is_false()  # 따라붙는 내닫기
	b.attack.last_kind = -1
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)


func test_full_beat_then_down_window_then_clock_again() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	bb.tick(5.1)
	assert_int(bb.state).is_equal(BossBigBeat.State.RUN)
	_run(bb, b, 0.4)
	assert_int(b.attack.state).is_equal(EnemyAttack.State.READY)  # 외침 한 박자 (cue 0.5) 동안 서 있음
	var t := 0.0
	while b.attack.state != EnemyAttack.State.WINDUP and t < 1.5:
		_run(bb, b, 0.05)
		t += 0.05
	assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
	t = 0.0
	while bb.state != BossBigBeat.State.DOWN and t < 3.0:  # 예고 → 회복 → 끝
		_run(bb, b, 0.05)
		t += 0.05
	assert_int(bb.state).is_equal(BossBigBeat.State.DOWN)
	assert_bool(b.is_stunned()).is_true()  # 쓰러짐 창
	assert_int(int(b.get_meta(BossBigBeat.DOWNS, 0))).is_equal(1)
	assert_bool(BossHush.holds(_trash())).is_true()  # 창 동안도 주변은 조용히
	assert_bool(b.attack.has_meta(BossBigBeat.LOCK)).is_false()
	bb.tick(2.6)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_float(bb.left).is_equal_approx(35.0, 0.01)
	assert_bool(BossBigBeat.active(b)).is_false()


func test_lock_blocks_other_swaps() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	b.attack.hold(100.0)
	bb.tick(5.1)
	var other: EnemyAttackData = b.attack.patterns[0]
	b.attack.last_kind = -1
	assert_bool(AttackSwap.to(b.attack, other)).is_false()  # 버릇 읽기 등이 덮지 못함
	AttackSwap.restore(b.attack, other)
	assert_object(b.attack.data).is_same(bb.data.attack)


func test_phase_swap_before_start_aborts_and_retries() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	b.attack.hold(100.0)
	bb.tick(5.1)
	b.attack.set_patterns(b.attack.patterns)  # 단계 넘김이 공격 목록을 갈아 끼움
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_float(bb.left).is_equal_approx(bb.data.retry, 0.01)
	assert_bool(b.attack.has_meta(BossBigBeat.LOCK)).is_false()


func test_gives_up_when_it_cannot_start() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	b.attack.hold(100.0)
	bb.tick(5.1)
	for i in 120:
		bb.tick(0.05)  # 6초: cue 0.5 + max_wait 4 넘음
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_object(b.attack.data).is_not_same(bb.data.attack)  # 평소 고르기로 되돌림


func test_phase_invuln_pauses_clock_and_none_without_data() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	b.phase_invuln = 10.0
	bb.tick(6.0)
	assert_float(bb.left).is_equal_approx(5.0, 0.01)
	assert_object(BossBigBeat.attach(b, null)).is_null()
	assert_object(BossBigBeat.attach(b, BigBeatData.new())).is_null()  # 공격 없음


## 큰 기술 예고가 휘청·기절로 끊기면 쓰러짐 창은 열리되, 큰 기술이 평소 공격으로 남지 않는다 (독립 검토 1).
func test_cancelled_windup_restores_normal_attack() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	bb.tick(5.1)
	var t := 0.0
	while b.attack.state != EnemyAttack.State.WINDUP and t < 1.5:
		_run(bb, b, 0.05)
		t += 0.05
	bb.tick(0.0)  # 예고 시작을 본다
	assert_bool(BossBigBeat.started(b)).is_true()
	b.attack.cancel()  # 휘청
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.DOWN)
	assert_bool(bb.in_chain(b.attack.data)).is_false()
	assert_bool(b.attack.has_meta(BossBigBeat.LOCK)).is_false()


## 화면 밖(시작 문이 닫힘)이면 외치지 않고 접는다 — 고정 거대형이 화면 밖에서 외침·멈춤을 되풀이하지 않게 (독립 검토 2).
func test_no_arm_when_boss_cannot_start() -> void:
	var b := _boss()
	var bb := BossBigBeat.attach(b, _beat())
	b.attack.start_check = func(_p: Vector2) -> bool: return false
	bb.tick(5.1)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_bool(BossBigBeat.active(b)).is_false()
	for i in 90:
		bb.tick(0.05)
	assert_int(int(b.get_meta(BossBigBeat.COUNT, 0))).is_equal(0)
	assert_float(bb.left).is_less_equal(bb.data.retry)


## 휘청이 필살을 끊으면 까닭 글, 마지막 타까지 친 뒤 휘청하면 글 없음 (필살은 제대로 나갔다), 그로기(제대로 푼 것)도 아님.
func test_stagger_that_cuts_the_beat_says_so() -> void:
	for how: String in ["cut", "landed", "groggy"]:
		var b := _boss()
		var bb := BossBigBeat.attach(b, _beat())
		bb.tick(5.1)
		var t := 0.0
		while b.attack.state != EnemyAttack.State.WINDUP and t < 2.0:
			_run(bb, b, 0.05)
			t += 0.05
		assert_int(b.attack.state).is_equal(EnemyAttack.State.WINDUP)
		if how == "landed":
			while b.attack.state == EnemyAttack.State.WINDUP and t < 5.0:
				_run(bb, b, 0.05)
				t += 0.05
			bb.tick(0.01)
		BigBeatCueView.dismiss(b)
		b.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() + 100.0)
		if how == "groggy":
			b.set_meta(BossFrame.GROGGY, true)
		b.attack.cancel()
		bb.tick(0.05)
		assert_int(bb.state).is_equal(BossBigBeat.State.DOWN)
		var v := BigBeatCueView.of(b)
		assert_str(v.stagger_word if v else "").override_failure_message(how).is_equal(BreakSlump.DATA.cut_word if how == "cut" else "")
		BigBeatCueView.dismiss(b)
		b.free()


## 틀 우두머리: 마지막 칼 예고 중에 막대가 차면 칼은 끝까지 나가고 그 뒤에 휘청한다 → 맞은 필살이니 '끊겼다'가 아니다 (게임 순서: 공격 → 무력화 → 큰 박자).
func test_stagger_after_the_last_blow_is_not_a_cut() -> void:
	var b: Enemy = sp.spawn_at(load("res://data/enemies/noryang_shimazu.tres"), Vector2.ZERO)
	b.set_physics_process(false)
	assert_bool(BossFrame.of(b).swing_through).is_true()
	b.phase_invuln = 0.0
	var bb := BossBigBeat.attach(b, _beat())
	b.attack.cancel()
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	b.attack.data = bb.data.attack
	bb.state = BossBigBeat.State.RUN
	bb._started = true
	assert_bool(b.attack.begin_windup(b.global_position, player)).is_true()
	bb.tick(0.05)
	BossBreak.open(b)
	assert_bool(SwingThrough.pending(b, &"break")).is_true()
	for i in 100:
		b.attack.tick(0.05, b.global_position, player)
		BossBreak.tick(b, 0.05)
		bb.tick(0.05)
		if bb.state == BossBigBeat.State.DOWN:
			break
	assert_int(bb.state).is_equal(BossBigBeat.State.DOWN)
	assert_bool(BossBreak.broken(b)).is_true()
	var v := BigBeatCueView.of(b)
	assert_str(v.stagger_word if v else "").is_not_equal(BreakSlump.DATA.cut_word)
	BigBeatCueView.dismiss(b)
