extends GdUnitTestSuite
## 광개토 2장 요동 모용희 · 3장 신라 구원 왜 장수 (feel/gwanggaeto-bosses-v05, 설계 gwanggaeto_bosses_12-04.md).
## 공통 규칙은 BossRuleCheck (쏠 때 서 있지 않음·외쳐 부르는 원거리도 멀 때만 + 이어치기·제어 하나·보통 고정·묶음 금지 짝).

const YODONG := "res://data/enemies/yodong_murongxi.tres"
const SILLA := "res://data/enemies/silla_relief_chief.tres"
const ANY := "res://data/enemies/draw/silla_chief/spear_twice.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _find(d: EnemyData, pred: Callable) -> EnemyAttackData:
	for a in BossRuleCheck.all_attacks(d):
		if pred.call(a):
			return a
	return null


func test_both_bosses_follow_the_common_rules() -> void:
	for path in [YODONG, SILLA]:
		var d := load(path) as EnemyData
		var probs := BossRuleCheck.problems(d)
		if d.boss_feel.frame:  # 기술 4개 (12-13 결정 7): 제어(쇠갈고리)는 어려움·지옥 뽑기로 — 보통엔 제어 없음
			probs = probs.filter(func(p: String) -> bool: return p != "control is a draw skill" and p != "pool 쇠갈고리 당기기 clashes")
		assert_array(probs).override_failure_message(path).is_empty()


func test_murongxi_hook_pulls_only_far_heroes_then_chops() -> void:
	var hook := _find(load(YODONG) as EnemyData, func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags)
	assert_int(hook.kind).is_equal(EnemyAttackData.Kind.PULL)
	assert_float(hook.min_range).is_greater_equal(320.0)
	assert_float(hook.pull_distance).is_greater(0.0)
	assert_object(hook.follow_up).is_not_null()


func test_murongxi_majesty_charge_leaves_a_big_opening() -> void:
	var d := load(YODONG) as EnemyData
	var m := _find(d, func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.CHARGE and a.windup >= 1.2)
	assert_object(m).is_not_null()
	assert_float(m.recovery).is_greater_equal(1.5)
	assert_float(m.miss_recovery).is_greater_equal(1.5)
	assert_bool(d.phases[1].patterns.has(m)).is_true()  # 3국면부터
	assert_bool(d.patterns.has(m) or d.phases[0].patterns.has(m)).is_false()


func test_murongxi_hell_is_the_snowstorm() -> void:
	var d := load(YODONG) as EnemyData
	assert_object(d.boss_feel.extra_phase.look).is_not_null()
	var lk := d.boss_feel.extra_phase.look
	assert_bool(lk.light_tint.b >= lk.light_tint.r).is_true()  # 차가운 빛 (붉지 않음)


func test_silla_shield_wall_stands_between_hero_and_boss_with_a_gap() -> void:
	var d := load(SILLA) as EnemyData
	var wall := _find(d, func(a: EnemyAttackData) -> bool: return a.move_name == "방패벽")  # ③ 간판 W_wall (뽑기 방패벽 베기와 헷갈리지 않게)
	assert_float(wall.spawn_gap).is_less(0.0)  # 보스 쪽으로
	var r := DrawRig.make(self, SILLA, ANY, 400.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, wall)
	var shields := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"silla_boss_shield")
	assert_int(shields.size()).is_equal(2)
	var to_boss := (e.global_position - p.global_position).normalized()
	var side := to_boss.orthogonal()
	var sides := []
	for s: Enemy in shields:
		var off := s.global_position - p.global_position
		assert_float(off.dot(to_boss)).is_greater(100.0)  # 영웅보다 보스 쪽
		sides.append(off.dot(side))
	assert_bool(sides[0] * sides[1] < 0.0).is_true()  # 가운데가 뚫림 (양옆에 하나씩)
	var gap := absf(sides[0] - sides[1]) - 2.0 * (shields[0] as Enemy).body_radius
	assert_float(gap).is_greater(wall.follow_up.width)  # 긴 창 줄이 빈틈을 지난다
	assert_int(wall.follow_up.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(wall.follow_up.length).is_greater_equal(400.0)


func test_boss_shield_reads_bigger_than_the_archer_captains() -> void:
	var big := load("res://data/enemies/silla_boss_shield.tres") as EnemyData
	var small := load("res://data/enemies/hansan_bamboo_shield.tres") as EnemyData  # 궁수 장 방패 틀 (작은 판)
	assert_float(big.body_radius).is_greater(small.body_radius)


func test_silla_pilsal_walls_then_arrow_rings_around_hero() -> void:  # 4기술 ④ (12-13): 방패 셋 → 영웅 둘레 화살 고리 둘
	var d := load(SILLA) as EnemyData
	var w := d.boss_feel.big_beat.attack
	assert_int(w.spawn_count).is_equal(3)
	var r1 := w.follow_up
	assert_object(r1.marks).is_not_null()
	assert_int(r1.marks.place).is_equal(BossMarkData.Place.AROUND)
	assert_int(r1.marks.count).is_equal(8)
	assert_object(r1.follow_up.marks).is_not_null()
	assert_float(r1.follow_up.marks.spread).is_less(r1.marks.spread)  # 조여 듦


func test_pools_are_korean_and_swap_out_clashing_skills() -> void:
	var latin := RegEx.create_from_string("[A-Za-z]")
	for path in [YODONG, SILLA]:
		var d := load(path) as EnemyData
		var pool := d.boss_feel.draw_pool
		var four := d.boss_feel.frame != null  # 기술 4개 (12-13 결정 7, 모용희·오시와케 둘 다 틀): 뽑기 셋, 쇠갈고리 당기기(끌기)가 어려움·지옥 뽑기로
		assert_int(pool.skills.size()).is_equal(3 if four else 4)
		for s in pool.skills:
			assert_object(latin.search(s.draw_name)).is_null()
			if not four:
				assert_bool("pull" in s.draw_tags or "wall" in s.draw_tags or "root" in s.draw_tags).is_false()


func test_looks_are_their_own_files() -> void:
	assert_str((load(YODONG) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/murongxi/murongxi.tres")
	assert_str((load(SILLA) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/silla_great_chief/silla_great_chief.tres")  # 12-08 새 왜 대수장 시트 (feat/silla-chief b2bfb61d, 18.8)


## 오시와케 틀 (12-13 북방2): 와키 틀 복사 함정 없음 + 부르기 (표 2: 호위 방패병, 광폭 궁대장, 70% 중장 없음).
func test_silla_frame_has_no_flag_traps_and_its_own_calls() -> void:
	var d := load(SILLA) as EnemyData
	var fr := d.boss_feel.frame
	assert_object(fr.flag).is_null()
	assert_float(fr.guard_mult).is_greater_equal(1.0)  # 방패벽 판자가 군기 취급이 아님
	assert_float(fr.plant_scale).is_equal(1.0)
	# 12-14 사용자 "다 옮기고": 필살 줄도 와키 틀과 같이 0.7·0.35 (단계·등장 줄과 겹쳐도 됨 — 와키도 겹침), 광폭 0.5와만 떨어짐
	assert_float(fr.pilsal_lines[0]).is_equal_approx(0.7, 0.001)
	assert_float(fr.pilsal_lines[1]).is_equal_approx(0.35, 0.001)
	for line in fr.pilsal_lines:
		assert_float(absf(line - 0.5)).is_greater(0.04)
	var c := fr.calls
	assert_str(String(c.melee_mix.id)).is_equal("silla_shieldman")
	assert_str(String(c.groggy_melee.id)).is_equal("silla_wae_soldier")
	assert_float(c.entrance_hp).is_equal(0.0)
	assert_int(c.frenzy_mid_slot).is_equal(1)  # elite_group 1째 = 궁대장
	assert_bool(BigHit.is_big(d.patterns[0])).is_false()  # ① 칼 베기는 작은 수
	assert_bool(BigHit.is_big(d.patterns[1])).is_true()  # ② 징 울려 돌진
