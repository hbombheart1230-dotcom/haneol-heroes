extends GdUnitTestSuite
## 이만주 기술 4개 (메인 12-13 결정 7, B틀): ① 칼 베기 · ② 사냥 덫 (12-14 먼 돌진 대신) · 간판 사냥 도약 · 필살 사냥개 풀기 + 무력화 막대 (제 틀).
## 고유 = 거리 두고 사냥개로 몰기: 사냥개는 2·3단계 부르기로 계속 (옛 사냥개 부르기 수를 뺀 자리).
## 틀은 와키자카 값에서 '틀 복사 함정' 넷을 뺀 것 (군기·큰 수 피해·부르기·보통 이어치기·필살 줄).

const BOSS := "res://data/enemies/four_garrisons_chief.tres"
const FRAME := "res://data/combat/boss_frame_limanju.tres"


func _d() -> EnemyData:
	return ResourceLoader.load(BOSS, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func _named(d: EnemyData) -> Dictionary:
	var out := {}
	for a: EnemyAttackData in d.patterns:
		out[a.move_name] = a
	return out


func test_four_named_skills_in_every_phase() -> void:
	var d := _d()
	var n := _named(d)
	assert_array(n.keys()).contains_exactly_in_any_order(["칼 베기", "사냥 덫", "사냥 도약"])
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		var names: Array = ph.patterns.map(func(a: EnemyAttackData) -> String: return a.move_name)
		assert_array(names).contains_exactly_in_any_order(["칼 베기", "사냥 덫", "사냥 도약"])
	assert_str(d.boss_feel.big_beat.label).is_equal("사냥개 풀기")
	assert_int(int((n["사냥 도약"] as EnemyAttackData).move_rank)).is_equal(int(EnemyAttackData.MoveRank.SIGNATURE))


## 꼴 = 피하는 법: 부채꼴(뒤로) · 덫 셋(가운데 먼저, 둘레는 늦게 — 빈 곳을 골라 빠짐) · 원(뛰어 덮침, 밖으로) — 고리는 필살 몫.
func test_shapes_and_rules() -> void:
	var n := _named(_d())
	var cut: EnemyAttackData = n["칼 베기"]
	var trap: EnemyAttackData = n["사냥 덫"]
	var leap: EnemyAttackData = n["사냥 도약"]
	# 12-24: 부채꼴 대신 칼이 지나가는 띠, 피하면 가로 쓸기 → 덮치기 (맞으면 거기서 끝), 끝에 큰 빈틈
	assert_int(int(cut.kind)).is_equal(int(EnemyAttackData.Kind.THRUST))
	assert_bool(cut.swept()).is_false()
	assert_bool(cut.follow_up.swept()).is_true()
	assert_bool(cut.follow_up.follow_up.leap).is_true()
	for c: EnemyAttackData in [cut, cut.follow_up, trap]:
		assert_bool(c.follow_if_evaded).is_true()
		assert_float(c.follow_up.windup).is_greater_equal(0.8)
	assert_float(cut.follow_up.follow_up.recovery).is_greater_equal(1.5)
	assert_float(cut.track.lock).is_greater_equal(0.4)
	assert_bool(cut.counter_cue).is_true()
	assert_bool(cut.momentum_big).is_true()  # 그로기 경로
	assert_int(int(trap.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))  # 12-14 '앞으로 달리기 많아': 몸은 제자리, 영웅 둘레에 덫
	assert_bool(trap.leap).is_false()
	assert_object(trap.marks).is_not_null()
	assert_int(trap.marks.count).is_greater_equal(2)  # 가운데 + 둘레 둘 (3단계 셋)
	assert_float(trap.marks.strike_delay).is_greater(0.0)  # 둘레 덫이 늦게 닫힘
	assert_float(trap.windup).is_greater_equal(1.0)
	var d := _d()
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		for a: EnemyAttackData in ph.patterns:
			assert_int(int(a.kind)).is_not_equal(int(EnemyAttackData.Kind.CHARGE))  # 보통 기술에 돌진 없음 (버릇 읽기 먼 돌진은 어려움+)
	assert_bool(leap.leap).is_true()
	assert_float(leap.radius).is_greater(0.0)
	assert_float(leap.windup).is_greater_equal(0.8)
	assert_float(leap.reuse_after).is_greater(0.0)


## 사냥개는 2·3단계 부르기로 계속 몰려온다 (옛 사냥개 부르기 수가 빠져도 필살 때만 나오지 않게).
func test_hounds_keep_coming_in_phases() -> void:
	var d := _d()
	for ph: BossPhaseData in d.phases:
		var ids: Array = ph.summon.map(func(e: EnemyData) -> String: return String(e.id))
		assert_array(ids).contains(["four_garrisons_hound"])
	assert_object(d.boss_feel.big_beat.attack.spawn_on_strike).is_not_null()
	assert_object(d.boss_feel.big_beat.attack.follow_up).is_not_null()  # 풀고 → 사냥 도약


## 틀 복사 함정 (boss-big-beat 12-13): 군기 없음·막는 배율 1·세운 것 크기 1, 데이터 피해 그대로, 부르기는 제 것, 보통 이어치기 없음,
## 필살 줄은 단계(0.66·0.33)·광폭(0.5)·등장(0.75)과 겹치지 않음.
func test_frame_without_waki_traps() -> void:
	var d := _d()
	var f := d.boss_feel.frame
	assert_object(f).is_not_null()
	assert_str(f.resource_path).is_equal(FRAME)
	assert_object(f.flag).is_null()
	assert_float(f.guard_mult).is_equal(1.0)
	assert_float(f.plant_scale).is_equal(1.0)
	assert_float(f.hp_mult).is_less(1.0)  # 틀 함정 5 (12-14): 와키 체력에 맞춘 1.15를 그대로 두면 판 +60~120% → 대장별로 낮춤, armor는 그대로
	assert_float(f.armor).is_equal_approx(0.25, 0.001)
	assert_float(f.big_hit_frac).is_equal_approx(0.32, 0.001)  # 12-14 사용자 "다 옮기고": 와키 틀 장치 (큰 수·내닫기 읽기)를 11명에게, 군기·막힘만 와키 고유
	assert_object(f.calls).is_not_null()  # 제 부르기: 여진 털옷 전사·사냥꾼 줄, 방패병 섞음, 등장(75%) = 기병, 광폭 = 털가죽 궁수 (중장 설계 '대장 보완')
	assert_str(f.calls.resource_path).is_equal("res://data/combat/limanju_calls.tres")
	assert_str(String(f.calls.groggy_melee.id)).is_equal("fg_soldier")
	assert_str(String(f.calls.melee_mix.id)).is_equal("fg_shieldman")
	assert_bool(f.calls.entrance_elite).is_true()  # 기병 (12-24, test_mid_call_order)
	assert_int(f.calls.melee_cap).is_equal(16)
	assert_int(f.read_level).is_equal(1)
	var marks: Array[float] = [f.frenzy_at, f.calls.entrance_hp]
	for ph: BossPhaseData in d.phases:
		marks.append(ph.hp_frac)
	for line: float in f.pilsal_lines:
		for m: float in marks:
			assert_float(absf(line - m)).override_failure_message("필살 줄 %.2f ~ %.2f" % [line, m]).is_greater_equal(0.05)


## 어려움 +1 · 지옥 +2 (결정 7 묶음: 쌍칼 회오리 · 회오리 돌진 베기 · 사냥개 부르고 내려찍기), 이름은 데이터에만.
func test_draw_pool_by_mode() -> void:
	var pool := _d().boss_feel.draw_pool
	assert_array(pool.draws_by_mode).contains_exactly([0, 1, 2])
	assert_bool(pool.announce).is_false()
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["쌍칼 회오리", "회오리 돌진 베기", "사냥개 부르고 내려찍기"])
	assert_int(BossDraw.draws_on(pool, 3, 0)).is_equal(0)
	assert_int(BossDraw.draws_on(pool, 3, 1)).is_equal(1)
	assert_int(BossDraw.draws_on(pool, 3, 2)).is_equal(2)


## 12-14 도약 끝에 이어지는 것: 착지하며 둥근 베기 (가운데 빈 곳 없는 원, 짧은 예고, 묶기 없음, 내닫기로 밖으로).
func test_leap_lands_into_round_cut() -> void:
	var leap: EnemyAttackData = _named(_d())["사냥 도약"]
	var spin := leap.follow_up
	assert_object(spin).is_not_null()
	assert_int(int(spin.kind)).is_equal(int(EnemyAttackData.Kind.SHOCKWAVE))
	assert_float(spin.ring_inner).is_equal(0.0)
	assert_float(spin.radius).is_greater(leap.radius)  # 도약 자리보다 넓게 — 착지 자리 옆에 서 있으면 맞음
	assert_float(maxf(leap.recovery, leap.follow_gap)).is_between(0.3, 0.7)
	assert_float(spin.windup).is_greater_equal(UnframedBoss.min_windup(_d(), spin))
	assert_float(spin.windup).is_between(0.8, 0.9)  # 12-24: 모든 예고 0.8초 이상 (0.5초였다)
	assert_float(spin.root_time).is_equal(0.0)
	assert_bool(BigHit.is_big(spin)).is_false()
	assert_float(spin.recovery).is_greater_equal(1.0)  # 빈틈은 베기 뒤


## 덫 이어치기 뒤에 덫만 되풀이되지 않는다: 다음 고르기는 칼 베기나 사냥 도약 (12-24: 덮치기를 칼질로 세어 칼 베기가 안 나오던 것).
func test_cut_can_follow_the_trap_chain() -> void:
	var d := _d()
	for list: Array in [d.patterns, d.phases[0].patterns, d.phases[1].patterns]:
		var trap: EnemyAttackData = list.filter(func(a: EnemyAttackData) -> bool: return a.move_name == "사냥 덫")[0]
		for roll: float in [0.0, 0.3, 0.6, 0.99]:
			assert_str(BossPatternPicker.pick(list, BossPatternPicker.shape_of(trap.follow_up), 150.0, roll).move_name).is_not_equal("사냥 덫")
