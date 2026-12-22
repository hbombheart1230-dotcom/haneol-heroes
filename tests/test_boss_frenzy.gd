extends GdUnitTestSuite
## 우두머리 광폭 (BossFrenzy, 사용자 시험판 8): 체력 문턱 아래에서 한 번 — 체력·피해는 그대로, 틈·이어치기·따라붙기만.
## 예고는 0.8초 바닥 아래로 안, 쿨타임은 gap_min, 조합 끝 회복은 end_recovery_min 아래로 안. 광폭은 상태라 뒤 단계에도 걸린다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const A := preload("res://data/combat/boss_frenzy_a.tres")
const B := preload("res://data/combat/boss_frenzy_b.tres")


func before_test() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()  # 고정 문턱 전제 (광폭 뽑기 12-22는 test_frenzy_roll)
	BossSpeed.set_override = BossSpeedAfter.legacy_set()  # 틀·광폭 자료 빠르기 곱 길 (12-22 광폭 뒤 빠르기는 test_boss_speed_after)


func after_test() -> void:
	FrenzyRoll.override = null
	BossSpeed.set_override = null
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
	var t2: EnemyAttackData = BossFrenzy.tune([short], A, 1)[0]
	assert_float(t2.cooldown).is_equal_approx(1.2, 0.001)  # gap_min (어려움)
	assert_float((BossFrenzy.tune([short], A, 2)[0] as EnemyAttackData).cooldown).is_equal_approx(1.05, 0.001)  # 지옥 바닥 0.9 → 1.4 × 0.75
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



## 보통은 '압박과 박자'만 (사용자 확정 12-04): chain_min_mode 1이면 보통엔 이어치기 없음, 어려움부터. 보통 쿨타임은 cooldown_mult_normal.
func test_chain_and_normal_gap_by_mode() -> void:
	var d := B.duplicate() as BossFrenzyData
	d.chain_min_mode = 1
	d.cooldown_mult = 1.0
	d.cooldown_mult_normal = 0.7
	var melee := _attack(EnemyAttackData.Kind.CHARGE, 0.9, 2.0, 1.0)
	var normal: EnemyAttackData = BossFrenzy.tune([melee], d, 0)[0]
	assert_object(normal.follow_up).is_null()
	assert_float(normal.cooldown).is_equal_approx(1.4, 0.001)  # 2.0 × 0.7
	var hard: EnemyAttackData = BossFrenzy.tune([melee], d, 1)[0]
	assert_object(hard.follow_up).is_not_null()
	assert_float(hard.cooldown).is_equal_approx(2.0, 0.001)  # 어려움은 cooldown_mult
	var old: EnemyAttackData = BossFrenzy.tune([melee], B)[0]  # 난이도를 안 주면 예전 그대로 (이어치기)
	assert_object(old.follow_up).is_not_null()

func test_normal_gap_floor_only_on_normal() -> void:
	var d := B.duplicate() as BossFrenzyData
	d.cooldown_mult = 0.4
	d.cooldown_mult_normal = 0.4
	d.gap_min = 1.2
	d.gap_min_normal = 0.9
	var melee := _attack(EnemyAttackData.Kind.CHARGE, 0.9, 2.0, 1.0)
	assert_float((BossFrenzy.tune([melee], d, 0)[0] as EnemyAttackData).cooldown).is_equal_approx(0.9, 0.001)  # 보통 바닥
	assert_float((BossFrenzy.tune([melee], d, 1)[0] as EnemyAttackData).cooldown).is_equal_approx(1.2, 0.001)  # 어려움은 공용 바닥
	d.gap_min_normal = -1.0
	assert_float((BossFrenzy.tune([melee], d, 0)[0] as EnemyAttackData).cooldown).is_equal_approx(1.2, 0.001)  # 음수면 그대로


func test_existing_combo_is_tuned_not_lengthened() -> void:
	var first := _attack(EnemyAttackData.Kind.SLAM, 0.8, 2.0, 0.3)
	first.follow_up = _attack(EnemyAttackData.Kind.CONE, 0.8, 2.0, 1.4)
	var t: EnemyAttackData = BossFrenzy.tune([first], B)[0]
	assert_object(t.follow_up).is_not_null()
	assert_object(t.follow_up.follow_up).is_null()


func _boss(frenzy: BossFrenzyData) -> Enemy:
	var d := SimBuild.with_frenzy(UnframedBoss.of(BOSS), "none")  # 공용 광폭 (보스 틀 광폭은 test_boss_frame_frenzy)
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
		assert_float(got.cooldown).is_equal_approx(BossFrenzy._floor(src.cooldown * ph.cooldown_mult, A.cooldown_mult, A.gap_for(e.difficulty_mode)), 0.001)


func test_frenzy_aura_is_ink_not_red() -> void:
	for d: BossFrenzyData in [A, B, preload("res://data/combat/boss_frenzy.tres"), preload("res://data/combat/boss_frenzy_pressure.tres")]:
		assert_float(d.aura_color.r - d.aura_color.b).is_less(0.1)
		assert_float(d.hp_frac).is_greater(0.15)  # 지옥 단계(15%)와 다른 문턱
		assert_float(d.gap_min).is_greater_equal(1.2)  # 광폭 뒤 압박(노량·초충도2 12-05)도 때릴 틈 바닥은 그대로
		assert_float(d.windup_min).is_greater_equal(0.8)
		assert_float(d.gap_for(2)).is_equal_approx(0.9, 0.001)  # 지옥만 0.9 (사용자 12-07), 어려움은 1.2 그대로
		assert_float(d.gap_for(1)).is_greater_equal(1.2)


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


func _windup(e: Enemy) -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.global_position = e.global_position + Vector2(0, 120)
	assert_bool(e.attack.begin_windup(e.global_position, p)).is_true()


## 광폭이 켜질 때 예고 중이면 끊지 않는다 (만주 멈춤, 메인 결정 가): 그 공격은 그대로, 예고가 끝나면 갈아 끼우고 쉰다.
func test_frenzy_entry_keeps_the_current_windup() -> void:
	var e := _boss(A)
	_windup(e)
	var going := e.attack.data
	var before: Array = e.attack.patterns.duplicate()
	assert_bool(BossFrenzy.check(e, 0.2)).is_true()
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 끊기지 않음
	assert_object(e.attack.data).is_same(going)
	BossFrenzy.tick(e)
	assert_object(e.attack.patterns[0]).is_same(before[0])  # 예고 중엔 아직
	e.attack.state = EnemyAttack.State.RECOVER  # 쳤다 (회복 중에도 아직: 회복 그림·쉼이 그대로)
	BossFrenzy.tick(e)
	assert_object(e.attack.patterns[0]).is_same(before[0])
	assert_float(e.attack.hold_left).is_equal(0.0)
	e.attack.state = EnemyAttack.State.READY
	BossFrenzy.tick(e)
	assert_bool(e.attack.patterns[0] != before[0]).is_true()  # 이제 광폭 사본
	assert_float(e.attack.hold_left).is_greater_equal(A.enter_hold - 0.001)
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()


## 미룬 사이 단계가 넘어가면 (단계가 이미 광폭 사본을 건다) 미룬 갈아 끼우기는 버린다: 두 번 줄이지 않는다.
func test_phase_during_pending_tunes_once() -> void:
	var e := _boss(A)
	_windup(e)
	BossFrenzy.check(e, 0.2)
	var ph: BossPhaseData = e.data.phases[e.data.phases.size() - 1]
	assert_bool(ph.patterns.is_empty()).is_false()
	BossPhases.enter(e, ph)
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()
	var after_enter: Array = e.attack.patterns
	e.attack.state = EnemyAttack.State.READY
	BossFrenzy.tick(e)
	assert_object(e.attack.patterns).is_same(after_enter)  # 미룬 갈아 끼우기가 다시 줄이지 않았다 (같은 목록)


## 이어치기 조합 중이면 (READY라도 다음 타가 남았으면) 그 조합이 끝날 때까지 미룬다.
func test_pending_waits_for_the_combo_to_finish() -> void:
	var e := _boss(A)
	_windup(e)
	BossFrenzy.check(e, 0.2)
	var before: Array = e.attack.patterns.duplicate()
	e.attack.state = EnemyAttack.State.READY
	e.attack._chained = true  # 다음 타 (follow_up) 차례
	BossFrenzy.tick(e)
	assert_object(e.attack.patterns[0]).is_same(before[0])
	e.attack._chained = false
	BossFrenzy.tick(e)
	assert_bool(e.attack.patterns[0] != before[0]).is_true()


## 미룬 사이 우두머리가 죽으면 (죽음 연출 동안 BossStaging이 tick을 부른다): 갈아 끼우지 않고 미룬 것을 버린다.
func test_dead_boss_drops_the_pending_swap() -> void:
	var e := _boss(A)
	_windup(e)
	BossFrenzy.check(e, 0.2)
	var before: Array = e.attack.patterns.duplicate()
	e.health.kill()
	e.attack.state = EnemyAttack.State.READY
	BossFrenzy.tick(e)
	assert_bool(e.has_meta(BossFrenzy.PENDING)).is_false()
	assert_object(e.attack.patterns[0]).is_same(before[0])
	assert_float(e.attack.hold_left).is_equal(0.0)


## 광폭 새 기술 (add_tag, 메인 12-07): 묶음에서 그 꼴 첫 기술 하나만, 이미 뽑혀 있으면 안 더함, 꼴이 비면 예전 그대로.
func test_added_skill_takes_tagged_once() -> void:
	var pool: BossDrawPool = preload("res://data/enemies/draw/hansan_pool.tres")
	var base := [_attack(EnemyAttackData.Kind.SLAM, 0.9, 2.0, 0.5)]
	var s := BossFrenzy.added_skill(base, pool, "control")
	assert_object(s).is_not_null()
	assert_bool("control" in s.draw_tags).is_true()
	assert_object(BossFrenzy.added_skill(base + [s], pool, "control")).is_null()
	assert_object(BossFrenzy.added_skill(base, pool, "")).is_null()
	assert_object(BossFrenzy.added_skill(base, null, "control")).is_null()


## 지옥 바닥 (gap_min_hell, 사용자 12-07): 지옥만 더 짧게, 어려움은 공용 바닥, 음수면 공용.
func test_hell_gap_floor_only_on_hell() -> void:
	var d := B.duplicate() as BossFrenzyData
	d.cooldown_mult = 0.3
	d.gap_min = 1.2
	d.gap_min_hell = 0.9
	var melee := _attack(EnemyAttackData.Kind.CHARGE, 0.9, 2.0, 1.0)
	assert_float((BossFrenzy.tune([melee], d, 2)[0] as EnemyAttackData).cooldown).is_equal_approx(0.9, 0.001)
	assert_float((BossFrenzy.tune([melee], d, 1)[0] as EnemyAttackData).cooldown).is_equal_approx(1.2, 0.001)
	d.gap_min_hell = -1.0
	assert_float((BossFrenzy.tune([melee], d, 2)[0] as EnemyAttackData).cooldown).is_equal_approx(1.2, 0.001)
