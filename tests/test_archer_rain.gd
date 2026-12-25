extends GdUnitTestSuite
## 4군 털가죽 궁수의 둘째 공격 '화살 비' (12-25): 보통부터 활과 번갈아, 피해는 활과 같다 (적장 꾸러미가 큰 한 방으로 바꾸지 않음).

const ARCHER := preload("res://data/enemies/fg_archer.tres")

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/sejong.tres")
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func _spawn(mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(ARCHER, Vector2(0, -320))
	e.set_physics_process(false)
	return e


func _rain(list: Array) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.marks:
			return a
	return null


func test_three_circles_with_a_full_second() -> void:
	var r := _rain(ARCHER.patterns)
	assert_int(ARCHER.patterns.size()).is_equal(2)
	assert_int(r.marks.count + 1).is_equal(3)  # 발밑 하나 + 옆 둘
	assert_float(r.windup).is_equal(1.0)
	assert_int(r.damage).is_equal(12)
	assert_float(r.min_range).is_equal(0.0)  # 가까워도 번갈아


## 어느 난이도에서도 활 한 발과 같은 피해. 예고도 그대로.
func test_hits_as_hard_as_an_arrow_on_every_difficulty() -> void:
	for mode in 3:
		var e := _spawn(mode)
		var r := _rain(e.attack.patterns)
		var shot: EnemyAttackData = null
		for a: EnemyAttackData in e.attack.patterns:
			if a.kind == EnemyAttackData.Kind.SHOOT and shot == null:
				shot = a
		assert_int(e.attack.hit_damage.call(r, player)).override_failure_message("난이도 %d" % mode).is_equal(e.attack.hit_damage.call(shot, player))
		assert_bool(r.has_meta(CommanderKit.FRAC) or r.has_meta(CommanderKit.BIG)).is_false()
		assert_float(r.windup).is_equal(1.0)
		e.free()


## 배율(능력치 띠)을 받아도 활과 같은 비율.
func test_stat_bands_scale_both_alike() -> void:
	var done := {}
	var m := {"damage": 1.7, "attack_speed": 1.0}
	var r := StatBands._atk(_rain(ARCHER.patterns), m, done)
	var s := StatBands._atk(ARCHER.patterns[0], m, done)
	assert_int(r.damage).is_equal(s.damage).is_equal(20)
	assert_bool(BigHit.is_big(r)).is_false()  # 배율 뒤 20이어도 큰 한 방 문턱은 배율 전 피해로


## 어려움부터의 뽑기에 화살 비가 또 들어 있지 않다.
func test_not_drawn_twice() -> void:
	for a: EnemyAttackData in ARCHER.boss_feel.draw_pool.skills:
		assert_str(a.draw_name).is_not_equal("화살 비")
		assert_object(a.marks).is_null()


## 뽑기는 둘 가운데 하나 (활·비와 합쳐 셋, 전과 같은 수). 둘 다 뽑으면 늘 '눈 덮인 땅'이 들어 몰이꾼의 통나무가 막힌다 (field+lane, 독립 검토).
func test_draw_is_not_always_the_same() -> void:
	var pool := ARCHER.boss_feel.draw_pool
	var seen := {}
	for lv in [2, 3, 4, 5]:
		for s in 24:
			var got := BossDraw.pick(pool, BossDraw.draws_for(pool, lv), s, ARCHER.patterns)
			assert_int(got.size()).is_equal(1)
			seen[got[0].draw_name] = true
	assert_int(seen.size()).is_equal(2)


## 가까이서도 멀리서도 활과 비를 번갈아.
func test_takes_turns_near_and_far() -> void:
	var list := ARCHER.patterns
	var bow: EnemyAttackData = list[0]
	var rain := _rain(list)
	var stop := ARCHER.preferred_range + EnemySteer.RANGE_BAND
	for dist: float in [80.0, 200.0, 340.0, 460.0]:
		for i in 5:
			assert_object(BossPatternPicker.pick_fresh(list, EnemyAttackData.Kind.SHOOT, bow, dist, i / 5.0, stop)).is_same(rain)
			assert_object(BossPatternPicker.pick_fresh(list, EnemyAttackData.Kind.SLAM, rain, dist, i / 5.0, stop)).is_same(bow)
