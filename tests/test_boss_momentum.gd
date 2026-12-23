extends GdUnitTestSuite
## 기세 (12-11 무력화 중심 '가'): 큰 수를 아슬하게 피한 수(EVADED + 내닫기가 read_window 안) 3 → 짧은 휘청 (12-23: 그로기·금빛은 필살의 답으로만). 작은 수·늦은 내닫기는 안 셈.
## 평소 피해 × 0.25, 그로기 × 1.5, 상한 20% (12-23, 세 틀 모두).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
var BOSS: EnemyData = BossModePick.with_mode(preload("res://data/enemies/waegun_commander.tres"), preload("res://data/enemies/waki/mode_vfast.tres"))

var player: Player
var sp: EnemySpawner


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


func _boss() -> Enemy:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	return b


func _struck(b: Enemy, d: EnemyAttackData, r: EnemyAttack.Result, dash_ago: float) -> void:
	b.attack.last_struck = d
	b.attack.state = EnemyAttack.State.RECOVER
	player._since_dash_start = dash_ago
	BossMomentum.on_strike(b, r)


func test_damage_numbers_all_frames() -> void:
	for p in ["boss_frame", "boss_frame_fast", "boss_frame_vfast"]:
		var f := load("res://data/combat/%s.tres" % p) as BossFrameData
		assert_float(f.armor).is_equal(0.25)
		assert_float(f.groggy_mult).is_equal(1.5)  # 12-23 사용자 '기꺾 12배는 너무 심해': 평소의 6배
		assert_float(f.groggy_cap).is_equal(0.2)
		assert_float(f.groggy_time).is_equal(3.2)
		assert_int(f.momentum_stacks).is_equal(3)


func test_three_near_misses_stagger_not_groggy() -> void:
	var b := _boss()
	var f := BossFrame.of(b)
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]  # 먼 돌진 (기술 4개 12-13: 돌진은 어려움+ 뽑기)
	assert_bool(BossMomentum.big(b, big)).is_true()
	_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	assert_int(BossMomentum.stacks(b)).is_equal(2)
	assert_bool(BossBreak.broken(b)).is_false()
	_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()  # 12-23: 짧은 휘청 (그로기·금빛은 답으로만)
	assert_float(float(b.get_meta(BossBreak.UNTIL)) - EnemyAttack.now_sec()).is_less_equal(f.plain_break_time + 0.01)
	assert_float(BossFrame.hp_mult(b, f)).is_less(f.groggy_mult)  # 받는 피해 ×3 없음
	assert_int(int(b.get_meta(BossMomentum.COUNT, 0))).is_equal(1)
	assert_int(BossMomentum.stacks(b)).is_equal(0)


func test_not_counted() -> void:
	var b := _boss()
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]  # 먼 돌진 (뽑기, 12-13)
	var f := BossFrame.of(b)
	_struck(b, big, EnemyAttack.Result.EVADED, f.read_window + 0.2)  # 내닫기가 오래전
	_struck(b, big, EnemyAttack.Result.MISSED, 0.3)  # 멀리 있었음
	_struck(b, big, EnemyAttack.Result.HIT, 0.3)
	var small: EnemyAttackData = null
	for a: EnemyAttackData in BOSS.patterns:
		var x := a
		while x:
			if x.frame_hp_frac > 0.0 and not x.momentum_big:  # 3연 베기 셋째는 momentum_big (12-13)
				small = x
			x = x.follow_up
	assert_object(small).is_not_null()
	_struck(b, small, EnemyAttack.Result.EVADED, 0.3)  # 빠른 작은 수
	_struck(b, BOSS.boss_feel.big_beat.attack, EnemyAttack.Result.EVADED, 0.3)  # 필살 사슬
	assert_int(BossMomentum.stacks(b)).is_equal(0)



## 예고 중이라 밀리면 친 뒤에 휘청 (그로기 아님). 밀린 사이 필살·셈이 열리면 버린다 (그로기 길로 새지 않게).
func test_deferred_stagger_and_dropped_when_pilsal_opens() -> void:
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]
	for drop in [false, true]:
		var c := _boss()
		for i in 2:
			_struck(c, big, EnemyAttack.Result.EVADED, 0.3)
		c.attack.data = BOSS.patterns[0]
		c.attack.state = EnemyAttack.State.READY
		c.attack.hold_left = 0.0
		c.attack._cooldown = 0.0
		assert_bool(c.attack.begin_windup(c.global_position, player)).is_true()  # 다음 공격 예고 중
		c.attack.last_struck = big
		player._since_dash_start = 0.3
		BossMomentum.on_strike(c, EnemyAttack.Result.EVADED)
		assert_bool(BossBreak.broken(c)).is_false()  # 밀림
		c.attack._end_windup()
		c.attack.state = EnemyAttack.State.RECOVER
		if drop:
			c.set_meta(BossBreakCheck.UNTIL, EnemyAttack.now_sec() + 3.0)  # 그새 셈이 열림
		SwingThrough.tick(c)
		assert_bool(BossBreak.broken(c)).is_equal(not drop)
		assert_bool(c.has_meta(BossFrame.GROGGY)).is_false()
		BigBeatCueView.dismiss(c)


## 필살(외침~쓰러짐 창)·셈 동안엔 칸이 차지 않는다.
func test_no_stacks_during_pilsal_or_check() -> void:
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]
	var b := _boss()
	b.set_meta(BossBreakCheck.UNTIL, EnemyAttack.now_sec() + 3.0)
	for i in 3:
		_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	assert_int(BossMomentum.stacks(b)).is_equal(0)
	assert_bool(BossBreak.broken(b)).is_false()
	var c := _boss()
	var bb := BossBigBeat.of(c)
	if bb == null:
		bb = BossBigBeat.attach(c, c.data.boss_feel.big_beat)
	assert_object(bb).is_not_null()
	bb.state = BossBigBeat.State.RUN
	for i in 3:
		_struck(c, big, EnemyAttack.Result.EVADED, 0.3)
	assert_int(BossMomentum.stacks(c)).is_equal(0)
	assert_bool(BossBreak.broken(c)).is_false()
