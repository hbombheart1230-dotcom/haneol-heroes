extends GdUnitTestSuite
## 모용희 기술 4개 (메인 12-13 결정 7, B틀): ① 칼 휘두르기 · ② 눈보라 고리 (12-14 철기 돌진 대신) · 간판 방패 성벽 · 필살 천왕 눈보라 + 무력화 막대 (제 틀).
## 고유 = 얼음 바닥 (눈보라 끝 얼음 판). 50% 얼음 거인은 하지 않음 (메인 결정 E, 나중 boss-big-beat).
## 틀은 와키자카 값에서 '틀 복사 함정' 넷을 뺀 것 (군기·큰 수 피해·부르기·보통 이어치기·필살 줄).

const BOSS := "res://data/enemies/yodong_murongxi.tres"
const FRAME := "res://data/combat/boss_frame_murongxi.tres"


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
	assert_array(n.keys()).contains_exactly_in_any_order(["칼 휘두르기", "눈보라 고리", "방패 성벽"])
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		var names: Array = ph.patterns.map(func(a: EnemyAttackData) -> String: return a.move_name)
		assert_array(names).contains_exactly_in_any_order(["칼 휘두르기", "눈보라 고리", "방패 성벽"])
	assert_str(d.boss_feel.big_beat.label).is_equal("천왕 눈보라")
	assert_int(int((n["방패 성벽"] as EnemyAttackData).move_rank)).is_equal(int(EnemyAttackData.MoveRank.SIGNATURE))


## 꼴 = 피하는 법: 부채꼴(뒤로·옆으로) · 좁혀오는 빈 고리(가운데로 들거나 밖으로) · 벽(돌아서) — 겹치는 꼴 없음.
func test_shapes_and_rules() -> void:
	var n := _named(_d())
	var spin: EnemyAttackData = n["칼 휘두르기"]
	var ring: EnemyAttackData = n["눈보라 고리"]
	var wall: EnemyAttackData = n["방패 성벽"]
	assert_bool(spin.swept()).is_true()  # 12-24: 부채꼴 대신 칼이 지나가는 가로 띠, 피하면 내려 찍기
	assert_bool(spin.follow_if_evaded).is_true()
	assert_int(int(spin.follow_up.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))
	assert_float(spin.follow_up.recovery).is_greater_equal(1.5)
	assert_float(spin.track.lock).is_greater_equal(0.4)
	assert_bool(spin.counter_cue).is_true()
	assert_bool(spin.momentum_big).is_true()  # 그로기 경로
	assert_int(int(ring.kind)).is_equal(int(EnemyAttackData.Kind.SHOCKWAVE))  # 12-14 '앞으로 달리기 많아': 제자리 고리
	assert_float(ring.ring_inner).is_greater(0.0)
	assert_object(ring.follow_up).is_not_null()
	assert_float(ring.follow_up.radius).is_less(ring.radius)  # 좁혀옴: 다음 고리가 안쪽
	assert_float(ring.follow_up.ring_inner).is_less(ring.ring_inner)
	var d := _d()
	var ring3: EnemyAttackData = d.phases[1].patterns.filter(func(a: EnemyAttackData) -> bool: return a.move_name == "눈보라 고리")[0]
	var links := 0
	var a := ring3
	while a:
		assert_int(int(a.kind)).is_equal(int(EnemyAttackData.Kind.SHOCKWAVE))
		links += 1
		a = a.follow_up
	assert_int(links).is_equal(3)  # 3단계·지옥은 세 겹 (끝은 가운데까지)
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		for x: EnemyAttackData in ph.patterns:
			assert_int(int(x.kind)).is_not_equal(int(EnemyAttackData.Kind.CHARGE))
	assert_object(wall.spawn_on_strike).is_not_null()  # 목책 물체 (결정 D, 새 그림 없음)
	assert_int(wall.spawn_count).is_greater_equal(3)
	assert_float(wall.windup).is_greater_equal(0.8)
	assert_float(wall.reuse_after).is_greater(0.0)


## 필살 천왕 눈보라: 고리 셋 이어 (원 2·3·4개), 끝은 얼음 판 (고유 = 얼음 바닥).
func test_finisher_ends_on_ice() -> void:
	var a := _d().boss_feel.big_beat.attack
	assert_bool(a.resource_name.begins_with("beat_")).is_true()
	var links := 1
	var last := a
	while last.follow_up:
		last = last.follow_up
		links += 1
	assert_int(links).is_equal(3)
	assert_str(str(last.resource_name)).is_equal("beat_snow3")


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
	assert_object(f.calls).is_not_null()  # 제 부르기: 후연 졸병·궁수 줄, 방패병 섞음, 등장(70%) = 기병, 광폭 = 명궁 (중장 설계 '대장 보완')
	assert_str(f.calls.resource_path).is_equal("res://data/combat/murongxi_calls.tres")
	assert_str(String(f.calls.groggy_melee.id)).is_equal("yodong_soldier")
	assert_str(String(f.calls.melee_mix.id)).is_equal("yodong_shieldman")
	assert_bool(f.calls.entrance_elite).is_true()  # 기병 (12-24, test_mid_call_order)
	assert_int(f.calls.melee_cap).is_equal(16)
	assert_int(f.read_level).is_equal(1)
	var marks: Array[float] = [f.frenzy_at, f.calls.entrance_hp]
	for ph: BossPhaseData in d.phases:
		marks.append(ph.hp_frac)
	for line: float in f.pilsal_lines:
		for m: float in marks:
			assert_float(absf(line - m)).override_failure_message("필살 줄 %.2f ~ %.2f" % [line, m]).is_greater_equal(0.05)


## 어려움 +1 · 지옥 +2 (결정 7 묶음: 쇠갈고리 당기기 · 칼 회오리(360) · 칼 내려찍기), 이름은 데이터에만.
func test_draw_pool_by_mode() -> void:
	var pool := _d().boss_feel.draw_pool
	assert_array(pool.draws_by_mode).contains_exactly([0, 1, 2])
	assert_bool(pool.announce).is_false()
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["쇠갈고리 당기기", "칼 회오리", "칼 내려찍기"])
	assert_int(BossDraw.draws_on(pool, 3, 0)).is_equal(0)
	assert_int(BossDraw.draws_on(pool, 3, 1)).is_equal(1)
	assert_int(BossDraw.draws_on(pool, 3, 2)).is_equal(2)
