extends GdUnitTestSuite
## 기세 (12-11 무력화 중심 '가'): 큰 수를 아슬하게 피한 수(EVADED + 내닫기가 read_window 안) 3 → 그로기·금빛. 작은 수·늦은 내닫기는 안 셈.
## 평소 피해 × 0.25, 그로기 × 3.0, 상한 30% (세 틀 모두).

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
		assert_float(f.groggy_mult).is_equal(3.0)
		assert_float(f.groggy_cap).is_equal(0.3)
		assert_float(f.groggy_time).is_equal(3.2)
		assert_int(f.momentum_stacks).is_equal(3)


func test_three_near_misses_groggy() -> void:
	var b := _boss()
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]  # 먼 돌진 (기술 4개 12-13: 돌진은 어려움+ 뽑기)
	assert_bool(BossMomentum.big(b, big)).is_true()
	_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	assert_int(BossMomentum.stacks(b)).is_equal(2)
	assert_bool(BossBreak.broken(b)).is_false()
	_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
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



## 검토 12-11: 금빛은 그로기가 정말 열린 뒤에만 — 바로 열리면 바로, 예고 중이라 밀리면 친 뒤 열릴 때.
func test_gold_only_after_groggy_opens() -> void:
	var b := _boss()
	var big: EnemyAttackData = BOSS.boss_feel.draw_pool.skills[1]  # 먼 돌진 (뽑기, 12-13)
	for i in 3:
		_struck(b, big, EnemyAttack.Result.EVADED, 0.3)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_object(BigBeatCueView.of(b)).is_not_null()  # 바로 열림 → 금빛
	BigBeatCueView.dismiss(b)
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
	assert_object(BigBeatCueView.of(c)).is_null()  # 아직 금빛 없음
	c.attack._end_windup()
	c.attack.state = EnemyAttack.State.RECOVER
	SwingThrough.tick(c)
	assert_bool(BossBreak.broken(c)).is_true()
	assert_bool(c.has_meta(BossFrame.GROGGY)).is_true()
	assert_object(BigBeatCueView.of(c)).is_not_null()
	BigBeatCueView.dismiss(c)
