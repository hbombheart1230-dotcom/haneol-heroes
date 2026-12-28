extends GdUnitTestSuite
## 적끼리 주는 힘이 보이게 (메인 12-25): ① 중장·정예·버퍼·대장이 쓰러지면 둘레 졸병이 움찔 ② 걸음 힘은 박자 (몸짓 → 몰려옴 → 쉼).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const ELITE := preload("res://data/enemies/waegun_captain.tres")
const DRUMMER := preload("res://data/enemies/waegun_drummer.tres")

var player: Player
var sp: EnemySpawner
var now := 0.0
var d: TroopMoraleData


func before_test() -> void:
	BossSim.reset_globals()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	d = TroopFlinch.data()
	d.only_calls = false  # 여기서는 부를 무리 없이 박자만 본다 (부르는 북은 test_beat_call·test_drum_sit)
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
	d.only_calls = true
	await get_tree().process_frame
	for c in sp.get_children():
		c.free()
	BossSim.reset_globals()


func _spawn(e_data: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(e_data, at)
	e.set_physics_process(false)
	return e


func test_elite_death_makes_near_soldiers_flinch_far_ones_not() -> void:
	var el := _spawn(ELITE, Vector2(0, -200))
	var near := _spawn(SOLDIER, Vector2(150, -200))
	var far := _spawn(SOLDIER, Vector2(d.flinch_radius + 200.0, -200))
	el.health.kill()
	assert_float(near.attack.hold_left).is_greater_equal(d.flinch_lock * (1.0 - d.lock_jitter) - 0.01)
	assert_float(near.reaction.anim_left).is_greater_equal(d.flinch_anim - 0.01)
	assert_bool(near.reaction.is_staggered()).is_true()
	assert_float(near.knockback.x).is_greater(0.0)  # 영웅에게서 멀어지는 쪽으로 주춤
	assert_float(far.attack.hold_left).is_equal(0.0)
	assert_bool(far.has_meta(TroopFlinch.UNTIL)).is_false()


func test_soldier_death_does_not_trigger() -> void:
	var a := _spawn(SOLDIER, Vector2(0, -200))
	var b := _spawn(SOLDIER, Vector2(100, -200))
	a.health.kill()
	assert_bool(b.has_meta(TroopFlinch.UNTIL)).is_false()


func test_buffer_and_boss_trigger() -> void:
	assert_bool(TroopFlinch.triggers(_spawn(DRUMMER, Vector2(0, -300)))).is_true()
	assert_bool(TroopFlinch.triggers(_spawn(SOLDIER, Vector2(0, -400)))).is_false()


func test_many_deaths_do_not_stack() -> void:
	var s := _spawn(SOLDIER, Vector2(100, -200))
	var from := Vector2(0, -200)
	assert_bool(TroopFlinch.flinch(s, from, now, d)).is_true()
	var until := float(s.get_meta(TroopFlinch.UNTIL))
	now += 0.3
	assert_bool(TroopFlinch.flinch(s, from, now, d)).is_false()  # 움찔 중이면 건너뜀
	assert_float(float(s.get_meta(TroopFlinch.UNTIL))).is_equal(until)
	now += d.flinch_lock * (1.0 + d.lock_jitter)  # 가장 긴 졸병도 풀린 뒤
	assert_bool(TroopFlinch.flinch(s, from, now, d)).is_true()  # 풀린 뒤에는 다시 걸린다


func test_flinch_drops_a_windup() -> void:
	var s := _spawn(SOLDIER, Vector2(100, -200))
	assert_bool(s.attack.begin_windup(s.global_position, player)).is_true()
	assert_int(s.attack.state).is_equal(EnemyAttack.State.WINDUP)
	TroopFlinch.flinch(s, Vector2(0, -200), now, d)
	assert_int(s.attack.state).is_equal(EnemyAttack.State.READY)


## 박자: 몸짓 중엔 빨라지지 않고, 몰려옴 1.5초 ×1.5, 그 뒤 쉼.
func test_beat_is_cue_then_rush_then_rest() -> void:
	var b := _spawn(DRUMMER, Vector2(0, -200))
	var s := _spawn(SOLDIER, Vector2(80, -200))
	var a := b.data.aura
	_start_cue(b, a)  # 몸짓 시작
	assert_bool(BeatBuff.busy(b)).is_true()
	assert_float(s.speed_scale()).is_equal(1.0)  # 몸짓 중 아직 아님
	_run(b, a, d.cue_time + 0.1)
	assert_float(s.speed_scale()).is_equal_approx(d.rush_mult, 0.001)
	_run(b, a, d.rush_time + 0.1)
	assert_float(s.speed_scale()).is_equal(1.0)  # 쉼
	assert_bool(BeatBuff.busy(b)).is_false()


func test_hit_during_cue_breaks_the_beat() -> void:
	var b := _spawn(DRUMMER, Vector2(0, -200))
	var s := _spawn(SOLDIER, Vector2(80, -200))
	_start_cue(b, b.data.aura)
	assert_bool(BeatBuff.busy(b)).is_true()
	b.health.damage(1)
	_run(b, b.data.aura, d.cue_time + 0.2)
	assert_float(s.speed_scale()).is_equal(1.0)
	assert_bool(BeatBuff.busy(b)).is_false()


func test_buffer_death_cuts_a_rush() -> void:
	var b := _spawn(DRUMMER, Vector2(0, -200))
	var s := _spawn(SOLDIER, Vector2(80, -200))
	_start_cue(b, b.data.aura)
	_run(b, b.data.aura, d.cue_time + 0.1)
	assert_float(s.speed_scale()).is_equal_approx(d.rush_mult, 0.001)
	b.health.kill()
	assert_float(s.speed_scale()).is_equal(1.0)


func test_only_one_beat_on_screen() -> void:
	var b1 := _spawn(DRUMMER, Vector2(0, -200))
	var b2 := _spawn(DRUMMER, Vector2(50, -200))
	b1.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now - d.call_wait, [], 0, false, []])
	b2.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now - d.call_wait, [], 0, false, []])
	BeatBuff.tick(b1, b1.data.aura)
	BeatBuff.tick(b2, b2.data.aura)
	assert_bool(BeatBuff.busy(b1)).is_true()
	assert_bool(BeatBuff.busy(b2)).is_false()  # 하나가 쥐고 있는 동안 기다림


## 파도: 가까운 순서로 늦게 번지고, 움찔 잠금은 한꺼번에 걸려 겹쳐 길어지지 않는다.
func test_flinch_spreads_nearest_first() -> void:
	var el := _spawn(ELITE, Vector2(0, -200))
	var s1 := _spawn(SOLDIER, Vector2(100, -200))
	var s2 := _spawn(SOLDIER, Vector2(200, -200))
	var s3 := _spawn(SOLDIER, Vector2(300, -200))
	el.health.kill()
	assert_float(s1.attack.hold_left).is_greater(0.0)  # 가장 가까운 것은 바로
	assert_float(s3.attack.hold_left).is_equal(0.0)  # 먼 것은 아직 (0.06초 뒤)
	for s in [s1, s2, s3]:
		assert_bool(s.has_meta(TroopFlinch.UNTIL)).is_true()  # 잠금은 모두 바로
	for i in ceili(0.3 * Engine.physics_ticks_per_second):  # 번지는 때는 물리 틱으로 센다: 화면 시간 타이머는 앞 프레임이 길면 틱보다 먼저 끝난다
		await get_tree().physics_frame
	assert_float(s3.attack.hold_left).is_greater(0.0)


## 몸짓이 시작될 때까지 (처음 기다림이 적마다 달라서 시간으로 맞추면 어긋난다).
func _start_cue(b: Enemy, a: EnemyAuraData) -> void:
	for i in 80:
		if BeatBuff.busy(b):
			return
		now += 0.05
		BeatBuff.tick(b, a)


func _run(b: Enemy, a: EnemyAuraData, secs: float) -> void:
	var t := 0.0
	while t < secs:
		now += 0.05
		t += 0.05
		BeatBuff.tick(b, a)
		for o in sp.get_children():
			var en := o as Enemy
			if en != null:
				en._boost_left = maxf(en._boost_left - 0.05, 0.0)
