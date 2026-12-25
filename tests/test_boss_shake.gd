extends GdUnitTestSuite
## 우두머리 떨쳐내기 (BossShake, 사용자 12-08): 무력화가 아닌 우두머리에 걸린 글자 고리는 shake_delay초 뒤 깨지고
## 무력화 게이지가 깎인다. 졸병에 걸린 고리는 그대로, 무력화 동안에는 깨지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const TRASH := preload("res://data/enemies/chaser.tres")
const MID := preload("res://data/enemies/jurchen_elite.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 400)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	BossShake.reset()


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _ring(on: Node2D, age: float) -> OrbitGlyphs:
	var o := OrbitGlyphs.new()
	o.follow = on
	o.radius = 110.0
	o.add_to_group(OrbitGlyphs.GROUP)
	sp.add_child(o)
	o.set_process(false)
	o.set_physics_process(false)
	o.global_position = on.global_position
	o._age = age
	return o


func test_boss_shakes_off_ring_and_gauge_chips() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var young := _ring(b, 0.0)
	BossShake.tick(b)
	assert_bool(young.is_queued_for_deletion()).is_false()  # 아직 shake_delay 전
	young._age = 1.0
	BossShake.tick(b)
	assert_bool(young.is_queued_for_deletion()).is_true()
	assert_int(int(b.get_meta(BossShake.COUNT, 0))).is_equal(1)
	assert_float(BossBreak.ratio(b)).is_less(1.0)


## 흔들림·소리는 대장마다 2초에 한 번, 고리 부서짐과 게이지는 매번 (12-24).
func test_shake_feel_is_grouped_but_rules_are_not() -> void:
	var t := [10.0]
	EnemyAttack.clock = func() -> float: return t[0]
	var fb: Feedback = auto_free(Feedback.new())
	fb.bank = load("res://data/audio/sfx_bank.tres")
	add_child(fb)
	var heard := []
	FeedbackAudio.probe = func(kind: StringName, _g: float, _p: float, _d: float, _k: bool) -> void: heard.append(kind)
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var felt := []
	var left := []
	for at: float in [10.0, 11.0, 11.9, 12.1]:
		t[0] = at
		heard.clear()
		var o := _ring(b, 1.0)
		BossShake.tick(b)
		assert_bool(o.is_queued_for_deletion()).is_true()
		felt.append(heard.has(&"confirm_big"))
		left.append(BossBreak.ratio(b))
	FeedbackAudio.probe = Callable()
	assert_array(felt).is_equal([true, false, false, true])
	assert_int(int(b.get_meta(BossShake.COUNT, 0))).is_equal(4)
	for i in 3:
		assert_float(left[i + 1]).is_less(left[i])


func test_trash_ring_stays_and_broken_boss_keeps_it() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var t: Enemy = sp.spawn_at(TRASH, Vector2(600, 0))
	t.set_physics_process(false)
	var on_trash := _ring(t, 1.0)
	BossShake.tick(b)
	assert_bool(on_trash.is_queued_for_deletion()).is_false()
	BossBreak.open(b)  # 무력화 동안은 다 먹음
	var on_boss := _ring(b, 1.0)
	BossShake.tick(b)
	assert_bool(on_boss.is_queued_for_deletion()).is_false()


## 우두머리 몸을 덮은 고리는 누가 붙었든(졸병 포함) 0.25초 뒤 쳐 낸다 (실측 12-22: 졸병에게 걸려 대장을 덮는 고리). 영웅 고리는 제외,
## 대장 몸을 안 덮는 고리는 그대로 (시험 기준 변경, 메인 승인 12-22).
func test_rings_covering_the_boss_are_shaken_whoever_owns_them() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var t: Enemy = sp.spawn_at(TRASH, Vector2(60, 0))
	t.set_physics_process(false)
	var far: Enemy = sp.spawn_at(TRASH, Vector2(600, 0))
	far.set_physics_process(false)
	var on_trash := _ring(t, 1.0)
	var away := _ring(far, 1.0)
	player.global_position = Vector2(40, 0)
	var on_hero := _ring(player, 1.0)
	BossShake.tick(b)
	assert_bool(on_trash.is_queued_for_deletion()).is_false()  # 덮은 지 0.25초 전
	now[0] += 0.3
	BossShake.tick(b)
	assert_bool(on_trash.is_queued_for_deletion()).is_true()
	assert_bool(away.is_queued_for_deletion()).is_false()
	assert_bool(on_hero.is_queued_for_deletion()).is_false()


## 풀벌레도: 졸병을 무는 벌레라도 대장 몸 위에 머물면 쳐 낸다.
func test_critter_biting_a_minion_on_the_boss_is_swatted() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var t: Enemy = sp.spawn_at(TRASH, Vector2(40, 0))
	t.set_physics_process(false)
	var c := SummonCritter.new()
	c.add_to_group(CritterSkill.GROUP)
	sp.add_child(c)
	c.set_physics_process(false)
	c.set_process(false)
	c.target = t
	c.global_position = b.global_position
	BossShake.tick(b)
	now[0] += 0.3
	BossShake.tick(b)
	assert_bool(c.is_queued_for_deletion()).is_true()


## 화접도에서 갈라진 나비는 털리되 무력화 게이지 몫이 없다 (30: 한 번 부름에 게이지가 세 배로 깎이던 것).
## 많이 패의 작은 나비와 이미 흩어진 벌레도 몫이 없다 (31).
func test_spilled_butterfly_is_swatted_without_gauge() -> void:
	for kind: String in ["", "spilled", "little", "scattered"]:
		var now := [10.0]
		EnemyAttack.clock = func() -> float: return now[0]
		var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
		b.set_physics_process(false)
		b.phase_invuln = 0.0
		var c := SummonCritter.new()
		if kind != "":
			c.set(kind, true)
		c.add_to_group(CritterSkill.GROUP)
		sp.add_child(c)
		c.set_physics_process(false)
		c.set_process(false)
		c.global_position = b.global_position
		BossShake.tick(b)
		now[0] += 0.3
		BossShake.tick(b)
		assert_bool(c.is_queued_for_deletion()).is_true()
		assert_int(int(b.get_meta(BossShake.COUNT, 0))).override_failure_message(kind).is_equal(1 if kind == "" else 0)
		b.free()


## 사용자 12-22 "정음진 대장한테 둘러져서": 가운데 고리를 떨치면 겹·띠 줄(그림만)도 같이 부서진다.
func test_shake_takes_the_echo_rows_too() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	var inner := _ring(b, 1.0)
	var echo := OrbitGlyphs.new()
	echo.follow = b
	echo.show_only = true
	echo.radius = 174.0
	sp.add_child(echo)
	echo.set_physics_process(false)
	inner.echoes.append(echo)
	BossShake.tick(b)
	assert_bool(inner.is_queued_for_deletion()).is_true()
	assert_bool(echo.is_queued_for_deletion()).override_failure_message("겹 줄이 남음").is_true()


## 중장(중간 우두머리, 여진 용사)에게 걸린 고리도 쳐 낸다 (대장으로 보이는 적, 12-22).
func test_mid_boss_shakes_off_ring() -> void:
	var m: Enemy = sp.spawn_at(MID, Vector2.ZERO)
	m.set_physics_process(false)
	m.phase_invuln = 0.0
	var ring := _ring(m, 1.0)
	BossShake.tick(m)
	assert_bool(ring.is_queued_for_deletion()).is_true()


## Codex 12-22: 우두머리가 여럿(중장 셋)이면 먼 우두머리의 틱이 가까운 우두머리가 재던 머문 시간을 지우면 안 된다.
func test_far_boss_does_not_reset_the_dwell_of_a_near_one() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var near: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	near.set_physics_process(false)
	near.phase_invuln = 0.0
	var away: Enemy = sp.spawn_at(MID, Vector2(900, 0))
	away.set_physics_process(false)
	away.phase_invuln = 0.0
	var t: Enemy = sp.spawn_at(TRASH, Vector2(60, 0))
	t.set_physics_process(false)
	var ring := _ring(t, 1.0)
	BossShake.tick(near)
	BossShake.tick(away)
	now[0] += 0.3
	BossShake.tick(near)
	assert_bool(ring.is_queued_for_deletion()).is_true()
