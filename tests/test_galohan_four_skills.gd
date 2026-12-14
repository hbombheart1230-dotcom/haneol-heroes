extends GdUnitTestSuite
## 갈로한 기술 4개 (메인 12-13 결정 7, B틀): ① 도끼 내려찍기 · ② 말 돌진 · 간판 올가미 낚기 · 필살 말발굽 몰이 + 무력화 막대 (제 틀).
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
		var names: Array = ph.patterns.map(func(a: EnemyAttackData) -> String: return a.move_name)
		assert_array(names).contains_exactly_in_any_order(["도끼 내려찍기", "말 돌진", "올가미 낚기"])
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
	# 12-14 사용자 "다 옮기고": 필살 줄도 와키 틀과 같이 0.7·0.35 (단계·등장 줄과 겹쳐도 됨 — 와키도 겹침), 광폭 줄과만 떨어짐
	assert_float(f.pilsal_lines[0]).is_equal_approx(0.7, 0.001)
	assert_float(f.pilsal_lines[1]).is_equal_approx(0.35, 0.001)
	for line: float in f.pilsal_lines:
		assert_float(absf(line - f.frenzy_at)).is_greater_equal(0.05)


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
