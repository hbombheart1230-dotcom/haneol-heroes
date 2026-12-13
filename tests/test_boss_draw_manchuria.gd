extends GdUnitTestSuite
## 만주 우두머리 뽑기 묶음 넷 (C1, BossDraw 틀 위): 말발굽 흙먼지(느리게 장판)·기마 에워싸기(영웅 뒤 호에 기마 셋, 보스 쪽 빈틈)·
## 화살 비(둘레 세 자리 함께 터짐)·밀쳐내기 회전(충격파 밀치기). 뽑을 수 0 = 보통 그대로, 벽 + 밀치기는 함께 안 뽑는다.

const BOSS := "res://tests/data/galohan_19_2e.tres"  # 옛 갈로한: 만주 묶음은 객귀 갈로한이 그대로 씀, 4기술 갈로한은 galohan_pool (test_galohan_four_skills)
const POOL := "res://data/enemies/draw/manchuria_pool.tres"
const DIR := "res://data/enemies/draw/manchuria/%s.tres"


func after_test() -> void:
	BossSim.reset_globals()


func test_manchuria_pool_has_four_korean_skills_and_draws_nothing_by_default() -> void:
	var pool := load(POOL) as BossDrawPool
	assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)
	assert_int(BossDraw.draws_for(pool, 2)).is_equal(3)  # 똑똑함 2 (사다리 '가')
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["말발굽 흙먼지", "기마 에워싸기", "화살 비", "밀쳐내기 회전"])
	var latin := RegEx.create_from_string("[A-Za-z]")
	for n: String in names:
		assert_object(latin.search(n)).is_null()
	var boss := load(BOSS) as EnemyData
	assert_object(boss.boss_feel.draw_pool).is_equal(pool)
	assert_object(BossDraw.apply(boss, 5)).is_same(boss)


func test_riders_and_push_are_never_drawn_together() -> void:
	var pool := load(POOL) as BossDrawPool
	for s in 60:
		var names := BossDraw.pick(pool, 2, s).map(func(x: EnemyAttackData) -> String: return x.draw_name)
		assert_bool("기마 에워싸기" in names and "밀쳐내기 회전" in names).is_false()  # 가둔 쪽으로 밀지 않는다
		assert_int(names.size()).is_equal(2)


func test_ring_riders_surround_the_back_of_the_hero_and_leave() -> void:
	var r := DrawRig.make(self, BOSS, DIR % "ring_riders", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, e.attack.data)
	var riders := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"manchuria_ring_rider")
	assert_int(riders.size()).is_equal(3)
	var aim := e.attack.aim_dir
	for rd: Enemy in riders:
		var off := rd.global_position - p.global_position
		assert_float(off.length()).is_equal_approx(230.0, 1.0)
		assert_float(off.normalized().dot(aim)).is_greater_equal(-0.01)  # 보스 쪽(반대 방향)은 비어 있다
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is Lifetime).size()).is_equal(3)


func test_arrow_rain_falls_on_three_more_spots() -> void:
	var r := DrawRig.make(self, BOSS, DIR % "arrow_rain", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	assert_int(marks.size()).is_equal(3)
	for m in marks:
		assert_float(m.global_position.distance_to(p.global_position)).is_equal_approx(175.0, 1.0)


func test_push_spin_and_hoof_dust_data() -> void:
	var spin := load(DIR % "push_spin") as EnemyAttackData
	assert_int(spin.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_float(spin.push_distance).is_greater(0.0)
	assert_bool("control" in spin.draw_tags).is_true()
	var dust := load(DIR % "hoof_dust") as EnemyAttackData
	assert_object(dust.patch).is_not_null()
	assert_float(dust.patch.slow_mult).is_less(1.0)
	assert_bool("field" in dust.draw_tags).is_true()


func test_push_spin_pushes_the_hit_hero_away() -> void:
	var r := DrawRig.make(self, BOSS, DIR % "push_spin", 150.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var y0 := p.global_position.y
	EnemyActions.control(e, e.attack.data, p)
	for i in 30:
		p.global_position += p.compute_velocity(1.0 / 60.0) / 60.0
	assert_float(p.global_position.y - y0).is_greater(150.0)  # 보스(위)에서 아래로 밀려남
