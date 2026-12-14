extends GdUnitTestSuite
## 시마즈 기술 4개 (메인 12-14, B틀): ① 칼 베기 · ② 어깨 밀어 돌진 (1·2단계 1·2연, 3단계는 십자 베기 12-14) · 간판 불판자 길 · 필살 사지 돌파 + 무력화 막대 (제 틀).
## 필살 = 영웅 자리 원 + 둘레 표시 6 (틈 있음, 포위 뚫기) → 뚫고 나가는 돌진 한 번 (wae_4skills_impact). 철포는 조총병 몫 (부르기).

const BOSS := "res://data/enemies/noryang_shimazu.tres"
const FRAME := "res://data/combat/boss_frame_shimazu.tres"
const NAMES := ["칼 베기", "어깨 밀어 돌진", "불판자 길"]


func _d() -> EnemyData:
	return ResourceLoader.load(BOSS, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func _named(list: Array) -> Dictionary:
	var out := {}
	for a: EnemyAttackData in list:
		out[a.move_name] = a
	return out


func _chain(a: EnemyAttackData) -> int:
	var n := 0
	while a and a.kind == EnemyAttackData.Kind.CHARGE:
		n += 1
		a = a.follow_up
	return n


func test_four_named_skills_in_every_phase() -> void:
	var d := _d()
	assert_array(_named(d.patterns).keys()).contains_exactly_in_any_order(NAMES)
	assert_array(_named(d.phases[0].patterns).keys()).contains_exactly_in_any_order(NAMES)
	for ph: BossPhaseData in [d.phases[1], d.boss_feel.extra_phase]:  # 3단계·지옥: 3연 돌진 → 십자 베기 (12-14 '앞으로 달리기 많아')
		assert_array(_named(ph.patterns).keys()).contains_exactly_in_any_order(["칼 베기", "십자 베기", "불판자 길"])
	assert_str(d.boss_feel.big_beat.label).is_equal("사지 돌파")
	for l: Array in [d.patterns] + d.phases.map(func(p: BossPhaseData) -> Array: return p.patterns):
		for a: EnemyAttackData in l:
			assert_int(int(a.kind)).override_failure_message(a.move_name).is_not_equal(int(EnemyAttackData.Kind.SHOOT))


## 꼴 = 피하는 법: 부채꼴(뒤·옆) · 직선(옆) · 원+판자(밖으로) · 고리(틈으로 뚫기). 돌진은 1→2연, 3단계는 제자리 십자 베기.
func test_shapes_and_rules() -> void:
	var d := _d()
	var n := _named(d.patterns)
	var cut: EnemyAttackData = n["칼 베기"]
	assert_int(int(cut.kind)).is_equal(int(EnemyAttackData.Kind.CONE))
	assert_bool(cut.counter_cue).is_true()
	assert_bool(cut.momentum_big).is_true()  # 그로기 경로 (와키 4기술 교훈)
	assert_int(_chain(n["어깨 밀어 돌진"])).is_equal(1)
	assert_int(_chain(_named(d.phases[0].patterns)["어깨 밀어 돌진"])).is_equal(2)
	var cross: EnemyAttackData = _named(d.phases[1].patterns)["십자 베기"]  # 제자리: 내려 베기(줄) → 가로 베기(부채꼴) = 十
	assert_int(int(cross.kind)).is_equal(int(EnemyAttackData.Kind.THRUST))  # 칼 베기(부채꼴)와 다른 꼴 — 같은 꼴 연속 금지에 안 걸림
	assert_int(int(cross.follow_up.kind)).is_equal(int(EnemyAttackData.Kind.CONE))
	assert_float(cross.follow_up.angle_degrees).is_greater_equal(140.0)
	assert_object(cross.follow_up.follow_up).is_null()
	assert_int(_chain(cross)).is_equal(0)
	var planks: EnemyAttackData = n["불판자 길"]
	assert_int(int(planks.move_rank)).is_equal(int(EnemyAttackData.MoveRank.SIGNATURE))
	assert_object(planks.spawn_on_strike).is_not_null()
	assert_float(planks.reuse_after).is_between(25.0, 35.0)


func test_finisher_rings_with_gaps_then_breaks_out_once() -> void:
	var a := _d().boss_feel.big_beat.attack
	assert_int(int(a.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))
	assert_float(a.radius).is_greater(0.0)
	assert_object(a.spawn_on_strike).is_null()  # 판자 없음 (impact 노트)
	var m := a.marks
	assert_object(m).is_not_null()
	assert_int(int(m.place)).is_equal(int(BossMarkData.Place.AROUND))
	assert_int(m.count).is_equal(6)
	var gap := TAU * m.spread / m.count - 2.0 * m.radius
	assert_float(gap).is_greater_equal(90.0)  # 영웅 몸이 빠질 틈
	assert_bool(a.resource_name.begins_with("beat_")).is_true()
	assert_int(int(a.follow_up.kind)).is_equal(int(EnemyAttackData.Kind.CHARGE))
	assert_object(a.follow_up.follow_up).is_null()


func test_frame_without_waki_traps() -> void:
	var d := _d()
	var f := d.boss_feel.frame
	assert_str(f.resource_path).is_equal(FRAME)
	assert_object(f.flag).is_null()
	assert_float(f.guard_mult).is_equal(1.0)
	assert_float(f.plant_scale).is_equal(1.0)
	assert_float(f.hp_mult).is_less(1.0)
	assert_float(f.armor).is_equal_approx(0.25, 0.001)
	assert_float(f.big_hit_frac).is_equal_approx(0.32, 0.001)  # 12-14 사용자 "다 옮기고": 와키 틀 장치 (큰 수·내닫기 읽기)를 11명에게, 군기·막힘만 와키 고유
	assert_int(f.read_level).is_equal(1)
	# 부르기 (중장 설계 '대장 보완'): 노량 졸병·노량 조총병 줄, heavy 섞음, 광폭 중장 = 등불 무사
	assert_str(String(f.calls.groggy_melee.id)).is_equal("noryang_ashigaru")
	assert_str(String(f.calls.groggy_gunners.member.id)).is_equal("noryang_gunner")
	assert_str(String(f.calls.melee_mix.id)).is_equal("heavy")
	assert_int(f.calls.melee_cap).is_equal(16)
	var marks: Array[float] = [f.frenzy_at, f.calls.entrance_hp]
	for ph: BossPhaseData in d.phases:
		marks.append(ph.hp_frac)
	for line: float in f.pilsal_lines:
		for mk: float in marks:
			assert_float(absf(line - mk)).is_greater_equal(0.05)


func _waves(r: Resource, out: Array, seen: Dictionary) -> void:
	if r == null or seen.has(r):
		return
	seen[r] = true
	if r is WaveData:
		out.append(r)
	for pr in r.get_property_list():
		if pr["usage"] & PROPERTY_USAGE_STORAGE:
			var v: Variant = r.get(pr["name"])
			if v is Resource and not (v is EnemyData):
				_waves(v, out, seen)
			elif v is Array:
				for x in v:
					if x is Resource and not (x is EnemyData):
						_waves(x, out, seen)


## 광폭 중장 = 등불 무사 (북 박자로 노량 조총병이 일제히 쏴서 원거리를 채움).
func test_frenzy_mid_is_the_lantern() -> void:
	var f := _d().boss_feel.frame
	var ws: Array = []
	_waves(load("res://data/stages/noryang_1598.tres"), ws, {})
	var found := false
	for w: WaveData in ws:
		if w.elite_group.size() > f.calls.frenzy_mid_slot:
			assert_str(String(w.elite_group[f.calls.frenzy_mid_slot].id)).is_equal("noryang_lantern")
			found = true
	assert_bool(found).is_true()


func test_draw_pool_by_mode() -> void:
	var pool := _d().boss_feel.draw_pool
	assert_array(pool.draws_by_mode).contains_exactly([0, 1, 2])
	assert_bool(pool.announce).is_false()
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["물러서는 척 매복", "내려찍기", "베고 내려찍기"])
	for s: EnemyAttackData in pool.skills:
		assert_int(int(s.kind)).is_not_equal(int(EnemyAttackData.Kind.SHOOT))
	assert_int(BossDraw.draws_on(pool, 3, 0)).is_equal(0)
	assert_int(BossDraw.draws_on(pool, 3, 2)).is_equal(2)


## 12-14 돌진 끝에 남는 것: 1번·2연 돌진은 지나간 줄에 불판자 자국 (1~1.5초, 느림 없음, 밟으면 작은 피해).
func test_charges_leave_a_short_burning_trail() -> void:
	var d := _d()
	var seen := 0
	for l: Array in [d.patterns, d.phases[0].patterns]:
		for head: EnemyAttackData in l:
			var a := head
			while a and a.kind == EnemyAttackData.Kind.CHARGE:
				seen += 1
				assert_object(a.patch).is_not_null()
				assert_int(a.patch_trail).is_greater_equal(3)
				assert_float(a.patch.slow_mult).is_equal(1.0)  # 막기 벽·느림 아님
				assert_float(a.patch.duration).is_between(1.0, 1.5)
				assert_float(a.patch.hurt_frac).is_between(0.01, 0.05)
				assert_int(a.patch.cap).is_greater_equal(a.patch_trail * 2)  # 2연 돌진 자국이 앞 자국을 지우지 않게
				a = a.follow_up
	assert_int(seen).is_greater_equal(3)


func test_trail_spots_split_the_charge_line() -> void:
	var d := EnemyAttackData.new()
	d.length = 400.0
	d.patch_trail = 4
	var a := EnemyAttack.new(d)
	a.aim_origin = Vector2(100, 0)
	a.aim_dir = Vector2.RIGHT
	var spots := EnemyActions.patch_spots(a, d, Vector2(-1, -1))
	assert_array(spots).is_equal([Vector2(150, 0), Vector2(250, 0), Vector2(350, 0), Vector2(450, 0)])
	d.patch_trail = 0
	assert_array(EnemyActions.patch_spots(a, d, Vector2(7, 7))).is_equal([Vector2(7, 7)])
