extends GdUnitTestSuite
## 명량 우두머리 구루시마 미치후사 (feel/kurushima-boss, 설계 kurushima_boss_12-03.md).
## 4기술 (메인 12-13, test_kurushima_four_skills): 활·닻줄 올가미·대장기는 뺐고, 물살은 어려움+ 뽑기 묶음 (자기 묶음).
## 보통은 고정(뽑기 0), 어려움 +1·지옥 +2, 뽑기 셋은 바탕과 금지 짝이 없다.

const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"
const POOL := "res://data/enemies/draw/kurushima_pool.tres"
const SHARED_POOL := "res://data/enemies/draw/myeongnyang_pool.tres"
const DIR := "res://data/enemies/draw/myeongnyang/%s.tres"


func after_test() -> void:
	BossSim.reset_globals()


## 우두머리가 쓸 수 있는 모든 공격 (바탕·단계·지옥 단계·뽑기 묶음, 이어치기까지 펼쳐서).
static func all_attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	if d.boss_feel.extra_phase:
		lists.append(d.boss_feel.extra_phase.patterns)
	lists.append(d.boss_feel.draw_pool.skills)
	var out: Array[EnemyAttackData] = []
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


## 4기술 (메인 12-13): 활은 궁수·조총병 몫 — 우두머리 자신의 공격(바탕·단계·지옥·뽑기)에 쏘기가 없다.
func test_no_bow_on_the_boss() -> void:
	var d := load(BOSS) as EnemyData
	for a: EnemyAttackData in all_attacks(d):
		assert_int(a.kind).override_failure_message(String(a.resource_name)).is_not_equal(EnemyAttackData.Kind.SHOOT)


## 보통은 고정 (뽑기 0), 어려움 +1·지옥 +2 (자기 묶음, 중장 ny_flagship_captain의 명량 묶음은 그대로). 제어 꼴은 간판 갈고리 끌기뿐.
func test_normal_is_fixed_and_draws_follow_mode() -> void:
	var d := load(BOSS) as EnemyData
	var pool := d.boss_feel.draw_pool
	assert_object(pool).is_equal(load(POOL))
	assert_object(pool).is_not_equal(load(SHARED_POOL))
	for mode in 3:
		assert_int(BossDraw.draws_on(pool, 3, mode)).is_equal(mode)
	assert_object(BossDraw.apply(d, 5, -1, 3, 0)).is_same(d)  # 보통: 사본 없이 그대로
	for a: EnemyAttackData in all_attacks(d):
		assert_bool("control" in a.draw_tags).is_false()
		assert_float(a.root_time).is_equal(0.0)  # 닻줄 올가미 뺌 (4기술)


func test_pool_skills_are_korean_and_never_clash_with_the_base() -> void:
	var d := load(BOSS) as EnemyData
	var pool := d.boss_feel.draw_pool
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["물살 띠", "꺾인 물살", "화포 세 발"])
	var latin := RegEx.create_from_string("[A-Za-z]")
	for n: String in names:
		assert_object(latin.search(n)).is_null()
	var base := BossDraw.base_attacks(d)
	for s: EnemyAttackData in pool.skills:
		assert_bool(BossDraw.allowed(pool, [], s, base)).override_failure_message("%s clashes with the base" % s.draw_name).is_true()
	for seed in 60:  # 지옥 두 개: 늘 둘
		var got := BossDraw.pick(pool, 2, seed, base).map(func(x: EnemyAttackData) -> String: return x.draw_name)
		assert_int(got.size()).is_equal(2)


## 고정 거대형 (사용자 12-08): 걷기·쫓기 0, 밀리지 않고, 몸을 옮기는 공격(돌진·뛰어들기)이 없다. 기술은 칼·화포·갈고리 + 필살 물때 포격 (4기술).
func test_fixed_giant_never_moves() -> void:
	var d := load(BOSS) as EnemyData
	assert_float(d.move_speed).is_equal(0.0)
	assert_float(d.boss_feel.chase_speed).is_equal(0.0)
	assert_object(d.boss_feel.chase_dash).is_null()
	assert_float(d.knockback_scale).is_equal(0.0)
	assert_object(d.boss_feel.fixed_giant).is_not_null()
	for a in all_attacks(d):
		assert_bool(a.kind == EnemyAttackData.Kind.CHARGE or a.leap).override_failure_message("moves: %s" % a.resource_name).is_false()
	assert_int(d.patterns.size()).is_equal(3)  # ① 칼 · ② 화포 · 간판 갈고리 (+ 필살 큰 박자)
	for ph in d.phases:
		assert_int(ph.patterns.size()).is_equal(3)
	var opens := d.boss_feel.fixed_giant.open_after
	assert_bool(opens.has(String(d.boss_feel.big_beat.attack.resource_name))).is_true()  # 물때 포격 뒤 뱃전이 낮아짐
	assert_float(d.boss_feel.big_beat.attack.windup).is_equal(2.0)  # 다수 원 2초 예고
	assert_float(d.boss_feel.fixed_giant.open_time).is_equal(3.0)


## 꺾인 물살 (뽑기): 남는 물살 + 두 줄. 단계는 50% 하나, 지옥 단계는 같은 넷 (대장기·올가미 뺌, 4기술 12-13).
func test_turned_tide_is_a_draw_and_hell_keeps_the_four() -> void:
	var d := load(BOSS) as EnemyData
	assert_int(d.phases.size()).is_equal(1)
	var turned := d.boss_feel.draw_pool.skills.filter(func(a: EnemyAttackData) -> bool: return a.marks and a.marks.linger > 0.0)
	assert_int(turned.size()).is_equal(1)
	var t: EnemyAttackData = turned[0]
	assert_float(t.marks.owner_reel).is_greater(0.0)
	assert_object(t.follow_up).is_not_null()  # 물살 두 줄
	assert_float(t.follow_up.windup).is_greater_equal(0.7)
	var hell := d.boss_feel.extra_phase
	assert_object(hell).is_not_null()
	assert_array(hell.patterns).contains_exactly_in_any_order(d.patterns)
	for a in all_attacks(d):
		assert_object(a.spawn_on_strike).is_null()


func test_look_is_the_baked_kurushima_model() -> void:
	var d := load(BOSS) as EnemyData
	assert_str(d.sprite_sheet.resource_path).is_equal("res://assets/sprites/myeong_kurushima/myeong_kurushima.tres")
	for a in all_attacks(d):  # 지금 그림(왜군 수군 장수 자리표시)에 있는 동작만
		assert_bool(a.anim in d.sprite_sheet.anim_names).override_failure_message("anim %s" % a.anim).is_true()
