extends GdUnitTestSuite
## 세종 2장 대마도 왜구 두목 · 3장 4군 6진 여진 추장 (feat/sejong-bosses-v05, 설계 sejong_bosses_12-04.md, 메인 결정 12-04).
## 공통 규칙은 BossRuleCheck (쏠 때 서 있지 않음·제어 하나·보통 고정·묶음 금지 짝). 여기는 두 우두머리만의 약속.

const TSUSHIMA := "res://data/enemies/tsushima_pirate_chief.tres"
const OLD_T := "res://tests/data/soda_19_2e.tres"  # 옛 소다 (12-14 4기술 전): 쇠사슬→내려찍기·매복·화약 단지 장치 시험, 4기술은 test_soda_four_skills
const FOUR := "res://data/enemies/four_garrisons_chief.tres"
const HOUND := "res://data/enemies/four_garrisons_hound.tres"
const ANY_T := "res://data/enemies/draw/tsushima_chief/stair_leap.tres"
const ANY_F := "res://data/enemies/draw/four_garrisons_chief/tower_leap.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _find(d: EnemyData, pred: Callable) -> EnemyAttackData:
	for a in BossRuleCheck.all_attacks(d):
		if pred.call(a):
			return a
	return null


func test_both_bosses_follow_the_common_rules() -> void:
	for path in [TSUSHIMA, FOUR]:
		var d := load(path) as EnemyData
		var probs := BossRuleCheck.problems(d)
		if d.boss_feel.frame:  # 기술 4개 (12-13 결정 7): 제어(쌍칼 회오리 밀기)는 어려움·지옥 뽑기로 — 보통엔 제어 없음
			var ctrl: Array = d.boss_feel.draw_pool.skills.filter(func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags) \
				.map(func(a: EnemyAttackData) -> String: return "pool %s clashes" % a.draw_name)
			probs = probs.filter(func(p: String) -> bool: return p != "control is a draw skill" and not ctrl.has(p))
		assert_array(probs).override_failure_message(path).is_empty()


## 두목 제어: 쇠사슬 묶기 (THRUST, 1초 이하) → 큰 칼 내려찍기. 내려찍기 예고가 묶기보다 길어 끊지 않아도 맞기 전에 풀린다.
func test_pirate_chain_roots_then_slams_after_the_root_ends() -> void:
	var d := load(OLD_T) as EnemyData
	var c := _find(d, func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags)
	assert_int(c.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_bool("root" in c.draw_tags).is_true()
	assert_float(c.root_time).is_between(0.1, 1.0)
	assert_int(c.follow_up.kind).is_equal(EnemyAttackData.Kind.SLAM)
	assert_float(c.follow_up.windup).is_greater(c.root_time)
	assert_bool(d.patterns.has(c)).is_true()  # 보통에도 (사용자 "제어 1개 이상, 보통 고정")


## 장치 숲 매복: 영웅 뒤 호에 세운다 (보스 쪽은 빈틈), 3국면은 셋.
func test_pirate_ambush_stands_behind_the_hero() -> void:
	var d := load(OLD_T) as EnemyData
	var amb := _find(d, func(a: EnemyAttackData) -> bool: return "summon" in a.draw_tags and a.spawn_count == 2)
	assert_float(amb.spawn_arc).is_between(1.0, 180.0)
	var three := _find(d, func(a: EnemyAttackData) -> bool: return "summon" in a.draw_tags and a.spawn_count == 3)
	assert_bool(d.phases[1].patterns.has(three)).is_true()
	var r := DrawRig.make(self, OLD_T, ANY_T, 400.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, amb)
	var to_boss := (e.global_position - p.global_position).normalized()
	var made := 0
	for c in sp.get_children():
		if c is Enemy and c != e:
			made += 1
			assert_float(((c as Enemy).global_position - p.global_position).dot(to_boss)).is_less(0.0)  # 영웅 뒤
	assert_int(made).is_equal(2)


## 2국면 화약 단지: 원 하나, 멀 때만, 끝에 근접 이어치기 (던지는 원거리 R3·R4). 바탕 묶기와 금지 짝(multi)이 아니다.
func test_pirate_powder_jar_only_far_then_melee() -> void:
	var d := load(OLD_T) as EnemyData
	var jar := _find(d, func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SLAM and a.min_range >= 280.0 and a.windup <= 1.0)
	assert_object(jar).is_not_null()
	assert_object(jar.marks).is_null()
	assert_bool("multi" in jar.draw_tags).is_false()
	assert_int(jar.follow_up.kind).is_equal(EnemyAttackData.Kind.CONE)  # 쓸기 (근접)
	assert_bool(d.phases[0].patterns.has(jar)).is_true()  # 2국면부터
	assert_bool(d.patterns.has(jar)).is_false()
	var later := false  # 3국면: 화약 단지 → 돌진 (먼 영웅에게 쓰는 공격도 이어치기, 3단계 규칙 나)
	for a: EnemyAttackData in d.phases[1].patterns:
		if a.kind == EnemyAttackData.Kind.SLAM and a.min_range >= 280.0 and a.follow_up and a.follow_up.kind == EnemyAttackData.Kind.CHARGE:
			later = true
	assert_bool(later).is_true()


## 1419년: 조총(소리 e_gun)도 장판도 없다 (나뭇잎 그림자 가독성).
## 예외 하나: 12-16 사용자 '초대형은 적용시켜' 소다 불타는 배 거인의 불 갑판(soda_burning_deck)만 (giants f6d78614, 20.10 전체 시험에서 맞춤).
func test_pirate_has_no_guns_and_no_ground_patches() -> void:
	for a in BossRuleCheck.all_attacks(load(TSUSHIMA) as EnemyData):
		assert_str(String(a.strike_sfx)).is_not_equal("e_gun")
		if a.patch:
			assert_str(a.patch.resource_path).is_equal("res://data/enemies/patch/soda_burning_deck.tres")


func test_pirate_hell_is_the_storm() -> void:
	var hell := (load(TSUSHIMA) as EnemyData).boss_feel.extra_phase
	assert_object(hell.look).is_not_null()
	assert_bool(hell.look.light_tint.b >= hell.look.light_tint.r).is_true()  # 젖은 잿빛 (붉지 않음)


## 추장 제어 (기술 4개 12-13): 쌍칼 회오리 밀기는 어려움·지옥 뽑기로 — 홑 밀기 하나와 그 줄로 돌진 → 베기 이어치기 하나.
func test_chief_whirl_pushes_then_charges_from_phase_two() -> void:
	var d := load(FOUR) as EnemyData
	var pool := d.boss_feel.draw_pool.skills
	var base := _find(d, func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags and pool.has(a) and a.follow_up == null)
	assert_int(base.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_float(base.push_distance).is_greater(0.0)
	var later := false
	for a: EnemyAttackData in pool:
		if "control" in a.draw_tags and a.follow_up and a.follow_up.kind == EnemyAttackData.Kind.CHARGE:
			later = true
	assert_bool(later).is_true()
	for a: EnemyAttackData in d.patterns:
		assert_bool("control" in a.draw_tags).is_false()  # 보통 고정 넷엔 제어 없음


## 필살 사냥개 풀기: 영웅을 에워싸는 개 (호), 개는 여진 전사보다 세지 않다 (수치 올리기 없음). 2·3단계 부르기에도 개.
func test_chief_hounds_flank_the_hero_and_stay_weak() -> void:
	var d := load(FOUR) as EnemyData
	var dogs := d.boss_feel.big_beat.attack
	assert_str(String(dogs.spawn_on_strike.resource_path)).is_equal(HOUND)
	assert_float(dogs.spawn_arc).is_greater(0.0)
	var hound := load(HOUND) as EnemyData
	var soldier := load("res://data/enemies/jurchen_soldier.tres") as EnemyData
	assert_int(hound.max_hp).is_less_equal(soldier.max_hp)
	assert_float(hound.move_speed).is_less_equal(soldier.move_speed)
	var r := DrawRig.make(self, FOUR, ANY_F, 400.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, dogs)
	var side := (e.global_position - p.global_position).normalized().orthogonal()
	var left := 0
	var right := 0
	for c in sp.get_children():
		if c is Enemy and c != e:
			if ((c as Enemy).global_position - p.global_position).dot(side) < 0.0:
				left += 1
			else:
				right += 1
	assert_int(left).is_greater(0)
	assert_int(right).is_greater(0)  # 양옆에서 몰이


func test_pools_are_korean_and_swap_out_clashing_skills() -> void:
	var latin := RegEx.create_from_string("[A-Za-z]")
	for path in [TSUSHIMA, FOUR]:
		var d := load(path) as EnemyData
		var pool := d.boss_feel.draw_pool
		var four := d.boss_feel.frame != null  # 기술 4개 (12-13 결정 7): 뽑기 셋 = 회오리·회오리 돌진 베기·사냥개 부르고 내려찍기
		assert_int(pool.skills.size()).is_equal(3 if four else 4)
		for s in pool.skills:
			assert_object(latin.search(s.draw_name)).is_null()
			if not four:
				assert_bool("control" in s.draw_tags or "summon" in s.draw_tags or "wall" in s.draw_tags).is_false()
	for s in (load(TSUSHIMA) as EnemyData).boss_feel.draw_pool.skills:
		assert_bool("multi" in s.draw_tags or "field" in s.draw_tags).override_failure_message(s.draw_name).is_false()  # 바탕 root와 금지 짝


func test_looks_are_their_own_files() -> void:
	assert_str((load(TSUSHIMA) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/tsushima_chief/tsushima_chief.tres")
	assert_str((load(FOUR) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/four_garrisons_chief/four_garrisons_chief.tres")
