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


## 죽림공 기술 4개 (메인 12-13 결정 7): 간판 '대숲 낫질' = 받아치기 자세(피해 0) → 제 둘레 원 베기. 자세 중 이어 치면 낚아채기
## 자세 중 맞으면만 받아치기 잡기 (공용 on_hit_counter, 12-13 A안). 묶인 채 맞지 않는다.
func test_mantis_stance_then_reap_or_counter_grab() -> void:
	var d := load(MANTIS) as EnemyData
	var stance := _find(d, func(a: EnemyAttackData) -> bool: return a.move_rank == EnemyAttackData.MoveRank.SIGNATURE)
	assert_object(stance).is_not_null()
	assert_bool(d.patterns.has(stance)).is_true()  # 보통 바탕에
	assert_int(stance.damage).is_equal(0)
	assert_float(stance.windup).is_between(0.5, 0.9)
	var reap := stance.follow_up
	assert_int(reap.kind).is_equal(EnemyAttackData.Kind.CONE)
	assert_float(reap.angle_degrees).is_equal(360.0)  # 원: 밖으로 피한다
	var grab := stance.on_hit_counter  # 받아치기 자세 (HitCounter): 자세 중 맞으면만 잡기, 안 치면 아무 일 없음
	assert_object(grab).is_not_null()
	assert_int(d.boss_feel.frame.brace.attack.kind).is_not_equal(EnemyAttackData.Kind.THRUST)  # 욕심 벌은 공용 그대로
	assert_int(grab.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(grab.root_time).is_between(0.01, 1.0)
	assert_object(grab.follow_up).is_null()  # 묶인 채 맞지 않는다
	assert_object(_find(d, func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.SHOOT)).is_null()  # 쏘지 않는다


func _fold() -> EnemyAttackData:
	return _find(load(SQUIRREL) as EnemyData, func(a: EnemyAttackData) -> bool: return a.marks != null and a.marks.pull_to_line > 0.0)


## 접기 하나로 실제 놓기 길(BossMark.spawn)을 탄다: [보스, 영웅, 표시].
func _fold_rig() -> Array:
	var r := DrawRig.make(self, SQUIRREL, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	e.attack.data = _fold()
	e.attack.begin_windup(e.global_position, p)
	var marks := BossMark.spawn(e)
	return [e, p, marks[0] if marks.size() == 1 else null]


func test_squirrel_fold_pulls_a_hero_inside_the_band_to_the_crease() -> void:
	var fold := _fold()
	assert_object(fold).is_not_null()
	assert_bool("control" in fold.draw_tags).is_true()
	assert_float(fold.windup).is_greater_equal(0.8)
	assert_float(fold.marks.across_offset).is_between(1.0, fold.marks.band_width * 0.5 - 1.0)  # 접힌 선은 보스 쪽, 영웅은 띠 안
	var r := _fold_rig()
	var e: Enemy = r[0]
	var p: Player = r[1]
	var m: BossMark = r[2]
	assert_object(m).is_not_null()
	var to_boss := (e.global_position - p.global_position).normalized()
	assert_float((m.global_position - p.global_position).dot(to_boss)).is_equal_approx(fold.marks.across_offset, 1.0)
	assert_bool(m.contains(p.global_position)).is_true()
	m._strike()
	assert_bool(m.hit).is_true()
	assert_bool(p.cc_guard.pulling()).is_true()  # 맞으면 접힌 선(보스 쪽)으로 끌린다
	assert_float(p.cc_guard._pull_vel.normalized().dot(to_boss)).is_greater(0.9)


func test_fold_does_not_pull_when_the_hit_does_not_land() -> void:
	var r := _fold_rig()
	var p: Player = r[1]
	var m: BossMark = r[2]
	p.grant_invulnerability(5.0)  # 무적이면 피해도 끌림도 없다 (제어는 맞았을 때만)
	m._strike()
	assert_bool(m.hit).is_false()
	assert_bool(p.cc_guard.pulling()).is_false()


func test_squirrel_hides_acorns_that_go_off_late() -> void:
	var d := load(SQUIRREL) as EnemyData
	var hide := _find(d, func(a: EnemyAttackData) -> bool: return a.marks != null and a.marks.strike_delay > 0.0)
	assert_object(hide).is_not_null()
	assert_float(hide.marks.strike_delay).is_between(0.8, 1.5)
	assert_bool(d.patterns.has(hide)).is_true()  # 간판 도토리 벼락 (메인 12-13 결정 7): 처음부터
	assert_int(hide.move_rank).is_equal(EnemyAttackData.MoveRank.SIGNATURE)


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


## 12-14 돌진 끝에 남는 것: 죽림공 뛰어 덮치기는 지나가며 양옆 낫질 — 제 띠(흩날리는 잎)가 우두머리 공용 띠보다 먼저, 조금 늦게 닫힌다.
## 줄 앞쪽 비낀 곳·끝 너머·몸 뚫기 길은 남고, 묶기 없음.
func test_mantis_pounce_reaps_both_sides() -> void:
	var d := load(MANTIS) as EnemyData
	var pounce := _find(d, func(a: EnemyAttackData) -> bool: return a.move_name == "뛰어 덮치기")
	assert_object(pounce).is_not_null()
	var m := pounce.marks
	assert_object(m).is_not_null()
	assert_int(m.place).is_equal(BossMarkData.Place.FLANKS)
	assert_bool(m.band_fx).is_true()  # 12-23 main: 낫 그림 → 띠를 채워 흩날리는 잎 (09816863, 영상 확인)
	assert_object(m.scatter_tex).is_not_null()
	assert_object(m.top_vfx).is_null()  # 옛 낫 그림이 다시 붙지 않게
	assert_float(m.strike_delay).is_between(0.2, 0.45)  # 주 공격을 내닫기로 넘긴 뒤 옆에 내려앉으면 맞음
	assert_float(m.flank_from).is_greater(0.0)  # 우두머리 옆 비낀 길
	assert_float(pounce.root_time).is_equal(0.0)
