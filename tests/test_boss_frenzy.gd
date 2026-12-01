extends GdUnitTestSuite
## 우두머리 광폭 (BossFrenzy, 사용자 시험판 8): 체력 문턱 아래에서 한 번 — 체력·피해는 그대로, 틈·이어치기·따라붙기만.
## 예고는 0.8초 바닥 아래로 안, 쿨타임은 gap_min, 조합 끝 회복은 end_recovery_min 아래로 안. 광폭은 상태라 뒤 단계에도 걸린다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const A := preload("res://data/combat/boss_frenzy_a.tres")
const B := preload("res://data/combat/boss_frenzy_b.tres")


func after_test() -> void:
	BossSim.reset_globals()


func _attack(kind: EnemyAttackData.Kind, windup: float, cd: float, rec: float) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = kind
	a.windup = windup
	a.cooldown = cd
	a.recovery = rec
	a.damage = 20
	return a


func test_tune_keeps_floors_and_damage() -> void:
	var src := _attack(EnemyAttackData.Kind.SLAM, 0.8, 2.0, 1.2)
	var t: EnemyAttackData = BossFrenzy.tune([src], A)[0]
	assert_float(t.windup).is_equal(0.8)  # 예고 바닥 그대로
	assert_float(t.cooldown).is_equal_approx(1.5, 0.001)  # 2.0 × 0.75
	assert_float(t.recovery).is_equal_approx(0.9, 0.001)  # 1.2 × 0.75 = 0.9 (바닥)
	assert_int(t.damage).is_equal(20)
	var short := _attack(EnemyAttackData.Kind.SLAM, 0.8, 1.4, 0.5)
	var t2: EnemyAttackData = BossFrenzy.tune([short], A)[0]
	assert_float(t2.cooldown).is_equal_approx(1.2, 0.001)  # gap_min
	assert_float(t2.recovery).is_equal_approx(0.5, 0.001)  # 원래 바닥보다 짧으면 원래 값
	assert_float(src.cooldown).is_equal(2.0)  # 원본 그대로


func test_chain_once_repeats_melee_only() -> void:
	var melee := _attack(EnemyAttackData.Kind.CHARGE, 0.9, 2.0, 1.0)
	var shoot := _attack(EnemyAttackData.Kind.SHOOT, 0.9, 2.0, 1.0)
	var out := BossFrenzy.tune([melee, shoot], B)
	var m: EnemyAttackData = out[0]
	assert_object(m.follow_up).is_not_null()
	assert_int(int(m.follow_up.kind)).is_equal(int(EnemyAttackData.Kind.CHARGE))
	assert_bool(m.chain_repeat).is_true()
	assert_object(m.follow_up.follow_up).is_null()  # 한 번만
	assert_float(m.follow_up.recovery).is_greater_equal(0.9)  # 조합 끝 틈
	assert_object((out[1] as EnemyAttackData).follow_up).is_null()


func test_existing_combo_is_tuned_not_lengthened() -> void:
	var first := _attack(EnemyAttackData.Kind.SLAM, 0.8, 2.0, 0.3)
	first.follow_up = _attack(EnemyAttackData.Kind.CONE, 0.8, 2.0, 1.4)
	var t: EnemyAttackData = BossFrenzy.tune([first], B)[0]
	assert_object(t.follow_up).is_not_null()
	assert_object(t.follow_up.follow_up).is_null()


func _boss(frenzy: BossFrenzyData) -> Enemy:
	var d := SimBuild.with_frenzy(BOSS, "none")
	d.boss_feel.frenzy = frenzy
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_frenzy_turns_on_once_below_the_threshold() -> void:
	var e := _boss(A)
	var before: Array = e.attack.patterns.duplicate()
	assert_bool(BossFrenzy.check(e, 0.3)).is_false()
	assert_bool(BossFrenzy.check(e, 0.2)).is_true()
	assert_bool(BossFrenzy.on(e)).is_true()
	assert_bool(BossFrenzy.check(e, 0.1)).is_false()  # 한 번만
	assert_bool(e.attack.patterns[0] != before[0]).is_true()  # 사본으로 갈아 끼움
	assert_int(e.find_children("*", "BossFrenzyAura", false, false).size()).is_equal(1)


func test_no_frenzy_data_changes_nothing() -> void:
	var e := _boss(null)
	assert_bool(BossFrenzy.check(e, 0.05)).is_false()
	assert_bool(BossFrenzy.on(e)).is_false()


func test_later_phase_keeps_the_frenzy() -> void:
	var e := _boss(A)
	BossFrenzy.check(e, 0.2)
	var ph: BossPhaseData = e.data.phases[e.data.phases.size() - 1]
	BossPhases.enter(e, ph)
	var src: EnemyAttackData = ph.patterns[0] if not ph.patterns.is_empty() else null
	if src:
		var got: EnemyAttackData = e.attack.patterns[0]
		assert_float(got.cooldown).is_less_equal(src.cooldown * ph.cooldown_mult)
		assert_float(got.cooldown).is_equal_approx(BossFrenzy._floor(src.cooldown * ph.cooldown_mult, A.cooldown_mult, A.gap_min), 0.001)


func test_frenzy_aura_is_ink_not_red() -> void:
	for d: BossFrenzyData in [A, B, preload("res://data/combat/boss_frenzy.tres")]:
		assert_float(d.aura_color.r - d.aura_color.b).is_less(0.1)
		assert_float(d.hp_frac).is_greater(0.15)  # 지옥 단계(15%)와 다른 문턱


## 사용자 결정 (시험판 9): 안 다 — 간격·회복 × 0.85 + 이어치기 + 따라붙는 내닫기 쿨 × 0.5, 예고 바닥 0.8초 그대로. 우두머리 넷 모두.
func test_four_bosses_use_option_c() -> void:
	for path: String in ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres",
			"res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]:
		var f := (load(path) as EnemyData).boss_feel.frenzy
		assert_object(f).override_failure_message(path).is_not_null()
		assert_float(f.cooldown_mult).is_equal_approx(0.85, 0.001)
		assert_float(f.recovery_mult).is_equal_approx(0.85, 0.001)
		assert_bool(f.chain_once).is_true()
		assert_float(f.chase_cooldown_mult).is_equal_approx(0.5, 0.001)
		assert_float(f.windup_min).is_equal_approx(0.8, 0.001)
		assert_float(f.windup_mult).is_equal(1.0)


## 경계: 정확히 문턱(25%)에서는 아직 안 켜지고, 그 아래에서 켜진다 (결정 "25% 아래").
func test_threshold_is_strictly_below() -> void:
	var e := _boss(A)
	assert_bool(BossFrenzy.check(e, A.hp_frac)).is_false()
	assert_bool(BossFrenzy.check(e, A.hp_frac - 0.001)).is_true()


## 기운은 몸 그림보다 먼저 그린다 (첫 자식), 따라붙는 내닫기 쿨은 × chase_cooldown_mult (안 다 0.5).
func test_aura_first_child_and_chase_cooldown() -> void:
	var c := preload("res://data/combat/boss_frenzy.tres")
	var e := _boss(c)
	var d := ChaseDashData.new()
	d.cooldown = 3.0
	var cd: BossChaseDash = auto_free(BossChaseDash.new())
	cd.data = d
	e.set_meta(BossChaseDash.META, cd)
	BossFrenzy.check(e, 0.2)
	assert_bool(e.get_child(0) is BossFrenzyAura).is_true()
	assert_float((e.get_meta(BossChaseDash.META) as BossChaseDash).data.cooldown).is_equal_approx(1.5, 0.001)
	assert_float(d.cooldown).is_equal(3.0)  # 원본 그대로
