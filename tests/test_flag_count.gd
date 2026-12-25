extends GdUnitTestSuite
## 와키 필살의 깃발은 늘 셋 (12-25 사용자 "깃발 수가 들쑥날쑥"): 미리 꺾여 모자란 만큼 빈 자리에 채우고, 서로·영웅과 200px 넘게 떨어진다.

const BOSS := preload("res://data/enemies/waegun_commander.tres")
const VFAST := preload("res://data/combat/boss_frame_vfast.tres")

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
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	player.global_position = Vector2(0, 250)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _data() -> EnemyData:
	var c := BOSS.duplicate() as EnemyData
	c.boss_feel = BOSS.boss_feel.duplicate() as BossFeelData
	c.boss_feel.frame = VFAST
	return c


func _boss() -> Enemy:
	var b: Enemy = sp.spawn_at(_data(), Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.target = player
	return b


func _spots(b: Enemy) -> PackedVector2Array:
	return PackedVector2Array(BossFlag.live(b).map(func(w: Enemy) -> Vector2: return w.global_position))


func _fell(w: Enemy) -> void:
	w.health.current = 1
	w.health.damage(999999)


func _open(b: Enemy) -> void:
	b.set_meta(BossBigBeat.COUNT, 1)
	b.set_meta(BossFrenzy.META, true)
	assert_float(PilsalAnswerStart.begin(b, BossPilsalAnswer.data_of(b), sp, "필살")).is_greater(0.0)


## 하나·둘을 미리 꺾어도 필살은 셋으로 열리고, 남은 깃발은 그 자리에 있다. 꽂는 동안 대장은 쉰다.
func test_the_window_always_opens_with_three() -> void:
	for broken in [0, 1, 2]:
		var b := _boss()
		EnemyActions.plant(b, BossFlag.plant_attack(b))
		assert_int(BossFlag.live(b).size()).is_equal(3)
		for i in broken:
			_fell(BossFlag.live(b)[0])
		var stay := _spots(b)
		assert_int(stay.size()).is_equal(3 - broken)
		player.global_position += Vector2(150, 60)  # 그 사이 영웅이 옮겨 갔다
		b.attack.hold_left = 0.0
		_open(b)
		var at := _spots(b)
		assert_int(at.size()).override_failure_message("미리 %d" % broken).is_equal(3)
		for v in stay:
			assert_bool(at.has(v)).is_true()
		assert_float(b.attack.hold_left).is_equal(BossFlagFar.REFILL_POSE if broken else 0.0)
		assert_bool(b.has_meta(BossFlagFar.REFILL)).is_false()
		for i in at.size():
			for j in i:
				assert_float(at[i].distance_to(at[j])).is_greater(BossFlagFar.MIN_GAP)
		for w in BossFlag.live(b):
			w.free()
		b.free()


## 진짜 길 (BossBigBeat): 필살이 걸리면 셋으로 열리고, 창 길이·몸짓 동안 쉼이 그대로 남고, 창 동안 평소 꽂기로 늘지 않는다.
func test_the_real_start_refills_and_never_grows_during_the_window() -> void:
	sp.boss_data = _data()
	sp.boss_point = Vector2.ZERO
	var b := sp.spawn_boss()  # 게임과 같은 길 (BossStaging이 필살 시계를 단다)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.target = player
	b.attack._cooldown = 0.0
	EnemyActions.plant(b, BossFlag.plant_attack(b))
	_fell(BossFlag.live(b)[0])
	_fell(BossFlag.live(b)[0])
	b.set_meta(BossFrenzy.META, true)
	b.attack.hold_left = 0.0
	var bb := BossBigBeat.of(b)
	bb._arm(b.attack)
	assert_bool(BossPilsalAnswer.answering(b)).is_true()
	assert_int(BossFlag.live(b).size()).is_equal(3)
	assert_int(BossPilsalAnswer.left(b)).is_equal(3)
	assert_float(b.attack.hold_left).is_equal(BossFlagFar.REFILL_POSE)
	assert_bool(BossFlagFar.posing(b)).is_true()
	var d := BossPilsalAnswer.data_of(b)
	assert_float(float(b.get_meta(BossPilsalAnswer.UNTIL)) - now).is_equal_approx(d.time_for(0, 1), 0.01)
	var flag := BossFlag.plant_attack(b)
	assert_bool(BossPatternPicker._ready(flag, b.attack.used_at, b.attack.age + d.time_for(0, 1))).is_false()
	now += BossFlagFar.REFILL_POSE + 0.01
	assert_bool(BossFlagFar.posing(b)).is_false()


## 난이도 배율이 군기 자료를 복사해도 셋을 넘지 않는다 (예전 셈은 복사된 자료를 못 알아봐 0으로 셌다).
func test_scaled_flags_never_pile_past_three() -> void:
	sp.band_scaler = func(d: EnemyData, _only: bool) -> EnemyData: return d.duplicate()
	var b := _boss()
	for i in 3:
		EnemyActions.plant(b, BossFlag.plant_attack(b))
	assert_int(BossFlag.live(b).size()).is_equal(3)


## 미리 셋을 다 꺾은 보상은 그대로: 필살이 막히고, 채우지 않는다.
func test_breaking_all_three_early_still_blocks_the_pilsal() -> void:
	var b := _boss()
	EnemyActions.plant(b, BossFlag.plant_attack(b))
	for w in BossFlag.live(b):
		_fell(w)
	assert_bool(BossFlag.pilsal_blocked(b)).is_true()
	assert_int(int(b.get_meta(BossFlagSweep.COUNT, 0))).is_equal(1)
	assert_float(PilsalAnswerStart.begin(b, BossPilsalAnswer.data_of(b), sp, "필살")).is_equal(0.0)
	assert_int(BossFlag.live(b).size()).is_equal(0)


## 채운 필살에서 셋을 다 꺾으면 남은 것이 없다 (답이 된다).
func test_all_three_can_be_answered_after_a_refill() -> void:
	var b := _boss()
	EnemyActions.plant(b, BossFlag.plant_attack(b))
	_fell(BossFlag.live(b)[1])
	_open(b)
	for w in BossFlag.live(b):
		_fell(w)
	assert_int(BossPilsalAnswer.left(b)).is_equal(0)


## 열린 곳은 예전처럼 고른 세 자리 그대로.
func test_open_ground_keeps_the_even_triangle() -> void:
	var c := Vector2(100, 50)
	var got := BossFlagFar.places(c, Vector2.ZERO, 560.0, 3, PackedVector2Array(), func(p: Vector2) -> Vector2: return p)
	assert_array(Array(got)).is_equal(Array(BossFlagFar.points(c, Vector2.ZERO, 560.0, 3)))


## 전장 어디에 서도 (벽·구석), 대장이 어느 쪽이어도, 몇이 남았어도: 셋이 되고 서로·영웅과 200px 넘게.
func test_walls_and_corners_never_squeeze_flags_together() -> void:
	var arena := Rect2(-700, -900, 1400, 1800)
	var safe := func(p: Vector2) -> Vector2: return p.clamp(arena.position, arena.end)
	var bad := PackedStringArray()
	for x: float in [-690.0, -350.0, 0.0, 690.0]:
		for y: float in [-890.0, 0.0, 600.0, 890.0]:
			for k in 8:
				var c := Vector2(x, y)
				var boss: Vector2 = safe.call(c + Vector2.from_angle(TAU * k / 8.0) * 200.0)
				var all := BossFlagFar.places(c, boss, 560.0, 3, PackedVector2Array(), safe)
				if all.size() != 3 or BossFlagFar.room(all, c) < BossFlagFar.MIN_GAP:
					bad.append("새로 %s 대장 %d: %.0f" % [c, k, BossFlagFar.room(all, c)])
				for keep: int in [1, 2]:  # 앞서 꽂은 것이 남은 채 영웅이 옮겨 갔다
					var taken := all.slice(0, keep)
					var hero: Vector2 = safe.call(c + Vector2(180, -140))
					var more := BossFlagFar.places(hero, boss, 560.0, 3, taken, safe)
					var sum := taken + more
					if sum.size() != 3 or BossFlagFar.room(more, hero) < BossFlagFar.MIN_GAP or BossFlagFar.room(sum, Vector2.INF) < BossFlagFar.MIN_GAP:
						bad.append("남은 %d %s 대장 %d" % [keep, hero, k])
	assert_array(bad).override_failure_message(", ".join(bad)).is_empty()
