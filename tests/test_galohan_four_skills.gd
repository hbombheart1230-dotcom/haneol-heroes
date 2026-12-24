extends GdUnitTestSuite
## 갈로한 기술 4개 (메인 12-13 결정 7, B틀): ① 도끼 내려찍기 · ② 말 돌진 (1단계; 2·3단계는 12-14 말 위 활 세 발) · 간판 올가미 낚기 · 필살 말발굽 몰이 + 무력화 막대 (제 틀).
## 틀은 와키자카 값에서 '틀 복사 함정' 넷을 뺀 것 (군기·큰 수 피해·부르기·보통 이어치기·필살 줄).

const BOSS := "res://data/enemies/boss_general.tres"
const FRAME := "res://data/combat/boss_frame_galohan.tres"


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
	assert_array(n.keys()).contains_exactly_in_any_order(["도끼 내려찍기", "말 돌진", "올가미 낚기"])
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		var names: Array = []
		for a: EnemyAttackData in ph.patterns:
			if not names.has(a.move_name):
				names.append(a.move_name)
		assert_array(names).contains_exactly_in_any_order(["도끼 내려찍기", "말 위 활·도끼", "올가미 낚기"])  # 12-14 '앞으로 달리기 많아': 2연 돌진 대신
	assert_str(d.boss_feel.big_beat.label).is_equal("말발굽 몰이")
	assert_int(int((n["올가미 낚기"] as EnemyAttackData).move_rank)).is_equal(int(EnemyAttackData.MoveRank.SIGNATURE))


## 꼴 = 피하는 법: 원(밖으로) · 직선(옆으로) · 원(밖으로, 묶기) — 직선은 말 돌진 하나 (메인 12-13: 올가미를 직선에서 원으로).
func test_shapes_and_rules() -> void:
	var n := _named(_d())
	var chop: EnemyAttackData = n["도끼 내려찍기"]
	var ride: EnemyAttackData = n["말 돌진"]
	var lasso: EnemyAttackData = n["올가미 낚기"]
	assert_int(int(chop.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))
	assert_bool(chop.counter_cue).is_true()  # 받아치기 신호
	assert_bool(chop.momentum_big).is_true()  # 그로기 경로: 필살 아닌 큰 수 하나
	assert_int(int(ride.kind)).is_equal(int(EnemyAttackData.Kind.CHARGE))
	assert_int(int(lasso.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))
	assert_float(lasso.radius).is_greater(0.0)
	assert_float(lasso.root_time).is_greater(0.0)  # 걷기만 묶임, 내닫기로 풀림
	assert_float(lasso.windup).is_greater_equal(0.8)
	assert_float(lasso.reuse_after).is_greater(0.0)  # 간판은 판당 2~3번 (와키 군기 10~14번 교훈)


func test_finisher_rings_then_rides_once() -> void:
	var a := _d().boss_feel.big_beat.attack
	assert_object(a.spawn_on_strike).is_not_null()  # 기마 에워싸기
	assert_int(a.spawn_count).is_greater_equal(3)
	assert_bool(a.resource_name.begins_with("beat_")).is_true()  # 이름표는 외침 글로만 (BossMoveName이 건너뜀)
	assert_int(int(a.follow_up.kind)).is_equal(int(EnemyAttackData.Kind.CHARGE))
	assert_object(a.follow_up.follow_up).is_null()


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
	assert_object(f.calls).is_not_null()  # 제 부르기: 거란 졸병·궁수 줄, heavy 섞음, 등장 = 명궁, 광폭 = 무당 (중장 설계 '대장 보완')
	assert_str(f.calls.resource_path).is_equal("res://data/combat/galohan_calls.tres")
	assert_str(String(f.calls.groggy_melee.id)).is_equal("chaser")
	assert_str(String(f.calls.melee_mix.id)).is_equal("heavy")
	assert_int(f.calls.melee_cap).is_equal(16)
	assert_int(f.read_level).is_equal(1)
	var marks: Array[float] = [f.frenzy_at, f.calls.entrance_hp]
	for ph: BossPhaseData in d.phases:
		marks.append(ph.hp_frac)
	for line: float in f.pilsal_lines:
		for m: float in marks:
			assert_float(absf(line - m)).override_failure_message("필살 줄 %.2f ~ %.2f" % [line, m]).is_greater_equal(0.05)


## 어려움 +1 · 지옥 +2 (결정 7 묶음: 돌진 회전 베기 · 밀쳐내기 회전 · 쓸고 도끼), 이름은 데이터에만.
func test_draw_pool_by_mode() -> void:
	var pool := _d().boss_feel.draw_pool
	assert_array(pool.draws_by_mode).contains_exactly([0, 1, 2])
	assert_bool(pool.announce).is_false()
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["돌진 회전 베기", "밀쳐내기 회전", "쓸고 도끼"])
	assert_int(BossDraw.draws_on(pool, 3, 0)).is_equal(0)
	assert_int(BossDraw.draws_on(pool, 3, 1)).is_equal(1)
	assert_int(BossDraw.draws_on(pool, 3, 2)).is_equal(2)


## 12-14 돌진 끝에 이어지는 것: 말 돌진이 도착하자마자 말에서 내려찍는 도끼 부채 베기 (짧은 예고, 묶기 없음, 내닫기로 피함).
func test_ride_ends_with_axe_fan() -> void:
	var ride: EnemyAttackData = _named(_d())["말 돌진"]
	var axe := ride.follow_up
	assert_object(axe).is_not_null()
	assert_int(BossPatternPicker.kind_of(axe)).is_equal(int(EnemyAttackData.Kind.CONE))  # 29: 모양은 옆구리로 빠지는 곧은 띠
	assert_float(maxf(ride.recovery, ride.follow_gap)).is_between(0.3, 0.7)  # 도착하고 바로 (빗나간 긴 빈틈은 도끼 뒤로)
	assert_float(ride.miss_recovery).is_equal(0.0)
	assert_float(axe.windup).is_greater_equal(UnframedBoss.min_windup(_d(), axe))
	assert_float(axe.root_time).is_equal(0.0)
	assert_bool(BigHit.is_big(axe)).is_false()  # 이어지는 작은 타
	assert_float(axe.recovery).is_greater_equal(0.9)  # 빈틈은 도끼 뒤 (12-22 피할 틈: 1.1 → .90 = 홑공격 규칙 아래 끝, 실판 1.30초)


## 활 사슬 끝은 남은 두 수(도끼 내려찍기·올가미 = 내려찍기 꼴)와 다른 꼴 — 영웅이 가까워 활을 못 쓸 때 고르기가 도끼로 돌아가도
## 같은 꼴 연속이 아니게 (test_boss_balance_sim 'same attack twice', 12-14 통합 b324b7ac).
func test_bow_chain_end_differs_from_other_moves() -> void:
	var d := _d()
	for ph: BossPhaseData in d.phases:
		var bow: EnemyAttackData = null
		for a: EnemyAttackData in ph.patterns:
			if a.kind == EnemyAttackData.Kind.SHOOT:
				bow = a
		assert_object(bow).is_not_null()
		var tail := bow
		while tail.follow_up:
			tail = tail.follow_up
		for a: EnemyAttackData in ph.patterns:
			if a.move_name != bow.move_name:  # 같은 칸(멀면 활, 가까우면 도끼 부채)은 빼고
				assert_int(int(a.kind)).override_failure_message(a.move_name).is_not_equal(int(tail.kind))


## ② 한 칸 = 거리별 두 모양 (메인 12-14 A): 멀면 말 위 활 (280 밖), 가까우면 도끼 부채 — 가까워 활을 못 쓸 때도
## 도끼 내려찍기·올가미(둘 다 원) 말고 다른 꼴이 남는다 (balance_sim 사임당 seed 11 '올가미 → 도끼').
func test_second_slot_has_far_bow_and_near_axe_fan() -> void:
	var d := _d()
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		var slot: Array = ph.patterns.filter(func(a: EnemyAttackData) -> bool: return a.move_name == "말 위 활·도끼")
		assert_int(slot.size()).is_equal(2)
		var near_other := false
		for a: EnemyAttackData in ph.patterns:
			if a.min_range < 120.0 and a.kind != EnemyAttackData.Kind.SLAM:
				near_other = true
		assert_bool(near_other).is_true()
		var fan: EnemyAttackData = slot.filter(func(a: EnemyAttackData) -> bool: return BossPatternPicker.kind_of(a) == EnemyAttackData.Kind.CONE)[0]
		assert_float(fan.trigger_range).is_less_equal(320.0)  # 가까울 때만
		assert_float(fan.recovery).is_greater_equal(0.9)
