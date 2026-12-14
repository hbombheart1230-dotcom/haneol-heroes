extends GdUnitTestSuite
## K2 (12-13, 중장·정예 설계 공용): 중장 뽑기의 금지 짝을 무리 단위로 본다 — 판에 살아 있는 다른 중장의 ①·뽑은 기술과도.

const Rig := preload("res://tests/boss_check_windows_rig.gd")

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	Rig.teardown()


func _atk(tags: Array, draw_name: String = "") -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.draw_tags = PackedStringArray(tags)
	a.draw_name = draw_name
	return a


func _mid(first: EnemyAttackData, pool: BossDrawPool) -> EnemyData:
	var d := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
	d.is_boss = false
	d.boss_feel = BossFeelData.new()
	d.boss_feel.draw_pool = pool
	var pats: Array[EnemyAttackData] = [first]
	d.patterns = pats
	return d


func _pool() -> BossDrawPool:
	var p := BossDrawPool.new()
	var skills: Array[EnemyAttackData] = [_atk(["field"], "장판"), _atk(["charge"], "돌진")]
	p.skills = skills
	p.forbidden = PackedStringArray(["field+field"])
	return p


func test_group_first_move_blocks_same_field_draw() -> void:
	var pool := _pool()
	var other := rig.sp.spawn_at(_mid(_atk(["field"]), BossDrawPool.new()), Vector2(200, 0))  # 무리 동료 ① = 장판
	assert_object(other).is_not_null()
	var group := BossDraw.group_moves(rig.sp)
	for seed in 24:
		var d := BossDraw.apply(_mid(_atk([]), pool), seed, 1, 2, 2, group)
		var names := BossDraw.picks_of(d).map(func(a: EnemyAttackData) -> String: return a.draw_name)
		assert_array(names).is_equal(["돌진"])


func test_without_group_field_can_be_drawn() -> void:
	var pool := _pool()
	var seen := {}
	for seed in 24:
		var d := BossDraw.apply(_mid(_atk([]), pool), seed, 1, 2, 2)
		for a in BossDraw.picks_of(d):
			seen[a.draw_name] = true
	assert_bool(seen.has("장판")).is_true()


func test_group_moves_include_draws_and_skip_dead_and_bosses() -> void:
	var pool := _pool()
	var drawn := BossDraw.apply(_mid(_atk([]), pool), 1, 2, 2, 2)  # 둘 다 뽑음
	var m := rig.sp.spawn_at(drawn, Vector2(200, 0))
	var g := BossDraw.group_moves(rig.sp)
	assert_int(g.filter(func(a: EnemyAttackData) -> bool: return a.draw_name != "").size()).is_equal(2)
	m.health.kill()
	assert_bool(BossDraw.group_moves(rig.sp).is_empty()).is_true()  # 죽은 중장·대장(rig 대장 없음)은 빠짐


## 실제 길: spawn_elite로 중장 둘을 차례로 (첫째 ① = 장판) → 둘째 뽑기에 장판이 안 나옴.
func test_spawn_elite_path_uses_group() -> void:
	var pool := _pool()
	rig.sp.difficulty_level = 2
	rig.sp.difficulty_mode = 2
	var pool1 := BossDrawPool.new()
	var first := rig.sp.spawn_elite(Vector2(200, 0), _mid(_atk(["field"]), pool1))
	assert_object(first).is_not_null()
	for seed in 12:
		rig.sp.draw_seed = seed
		var d := _mid(_atk([]), pool)
		d.id = &"k2_second_%d" % seed
		var m := rig.sp.spawn_elite(Vector2(-200, 0), d)
		var names := BossDraw.picks_of(m.data).map(func(a: EnemyAttackData) -> String: return a.draw_name)
		assert_array(names).is_equal(["돌진"])  # 하나는 뽑혔고 장판이 아님
		m.free()
