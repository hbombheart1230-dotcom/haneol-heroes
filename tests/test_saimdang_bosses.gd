extends GdUnitTestSuite
## 사임당 2장 초충도 다른 폭 사마귀 · 3장 묵포도도 큰 다람쥐 (feat/saimdang-bosses-v05, 설계 saimdang_bosses_12-04.md).
## 공통 규칙은 BossRuleCheck. 사마귀: 기도하는 자세(피해 0) → 붙잡기(묶기) → 베기. 다람쥐: 그림 폭 접기(띠 안 영웅을 접힌 선으로), 도토리 숨기기(늦게 터짐), 장판 없음.

const MANTIS := "res://data/enemies/chochungdo2_mantis.tres"
const SQUIRREL := "res://data/enemies/mukpodo_squirrel.tres"
const ANY := "res://data/enemies/draw/mukpodo_squirrel/big_grape.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _find(d: EnemyData, pred: Callable) -> EnemyAttackData:
	for a in BossRuleCheck.all_attacks(d):
		if pred.call(a):
			return a
	return null


func test_both_bosses_follow_the_common_rules() -> void:
	for path in [MANTIS, SQUIRREL]:
		assert_array(BossRuleCheck.problems(load(path) as EnemyData)).override_failure_message(path).is_empty()


func test_mantis_stance_then_grab_then_claw() -> void:
	var d := load(MANTIS) as EnemyData
	var stance := _find(d, func(a: EnemyAttackData) -> bool: return a.follow_up != null and "root" in a.follow_up.draw_tags and a.damage == 0)
	assert_object(stance).is_not_null()
	assert_bool(d.patterns.has(stance)).is_true()  # 보통 바탕에
	assert_float(stance.windup).is_between(0.5, 0.8)
	var grab := stance.follow_up
	assert_int(grab.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(grab.windup).is_greater_equal(0.8)
	assert_float(grab.root_time).is_between(0.01, 1.0)
	assert_float(grab.follow_up.windup).is_greater(grab.root_time)  # 묶인 채 맞지 않는다
	assert_object(_find(d, func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOOT)).is_null()  # 쏘지 않는다


func test_squirrel_fold_pulls_a_hero_inside_the_band_to_the_crease() -> void:
	var d := load(SQUIRREL) as EnemyData
	var fold := _find(d, func(a: EnemyAttackData) -> bool: return a.marks != null and a.marks.pull_to_line > 0.0)
	assert_object(fold).is_not_null()
	assert_bool("control" in fold.draw_tags).is_true()
	assert_float(fold.windup).is_greater_equal(0.8)
	var r := DrawRig.make(self, SQUIRREL, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var m := BossMark.new()
	m.data = fold.marks
	m.source = e
	m.player = p
	m.dir = Vector2.RIGHT  # 가로 띠, 폭 방향은 위아래
	(r[2] as Node).add_child(m)
	m.global_position = p.global_position + Vector2(0, -50)  # 영웅은 접힌 선보다 50px 아래 (띠 안)
	assert_bool(m.contains(p.global_position)).is_true()
	var to := BossFold.folded_to(m, p.global_position)
	assert_float(to.y).is_equal_approx(m.global_position.y, 0.5)
	assert_bool(BossFold.pull(m)).is_true()
	m.global_position = p.global_position + Vector2(0, -200)  # 띠 밖이면 끌지 않는다
	assert_bool(BossFold.pull(m)).is_false()


func test_squirrel_hides_acorns_that_go_off_late() -> void:
	var d := load(SQUIRREL) as EnemyData
	var hide := _find(d, func(a: EnemyAttackData) -> bool: return a.marks != null and a.marks.strike_delay > 0.0)
	assert_object(hide).is_not_null()
	assert_float(hide.marks.strike_delay).is_between(0.8, 1.5)
	assert_bool(d.phases[0].patterns.has(hide)).is_true()  # 2국면부터


func test_mukpodo_lays_no_floor_patches() -> void:
	for a in BossRuleCheck.all_attacks(load(SQUIRREL) as EnemyData):
		assert_object(a.patch).is_null()  # 흑백 화면: 장판이 넝쿨 그림자에 묻힌다 (11-30)


func test_hell_looks_keep_telegraphs_readable() -> void:
	var ink := (load(SQUIRREL) as EnemyData).boss_feel.extra_phase.look
	assert_float(ink.saturation).is_equal(0.0)  # 흑백 그대로 → 붉은 예고가 가장 또렷
	assert_float(ink.value_mult).is_greater_equal(0.8)  # 너무 어둡지 않게 (그림 검사로도 확인)
	var torn := (load(MANTIS) as EnemyData).boss_feel.extra_phase.look
	assert_bool(torn.light_tint.r - torn.light_tint.b < 0.2).is_true()  # 붉게 물들이지 않음


func test_looks_are_their_own_files() -> void:
	assert_str((load(MANTIS) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/cc2_mantis/cc2_mantis.tres")
	assert_str((load(SQUIRREL) as EnemyData).sprite_sheet.resource_path).is_equal("res://assets/sprites/mukpodo_squirrel/mukpodo_squirrel.tres")
