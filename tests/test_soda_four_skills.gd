extends GdUnitTestSuite
## 소다 기술 4개 (메인 12-14, B틀): ① 해적칼 쓸기 · ② 올가미 던지기 (묶기 한 방) · 간판 화약 항아리 · 필살 연막 낙하 + 무력화 막대 (제 틀).
## 1419년이라 총 없음 (부르기는 활 줄·왜구). 매복은 이름 없는 부르기 수로 남김 (연기·숲에 숨기). 낭인은 부르지 않음 (올가미 뒤 돌진은 못 피함).

const BOSS := "res://data/enemies/tsushima_pirate_chief.tres"
const FRAME := "res://data/combat/boss_frame_soda.tres"
const NAMES := ["해적칼 쓸기", "올가미 던지기", "화약 항아리", ""]


func _d() -> EnemyData:
	return ResourceLoader.load(BOSS, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData


func _named(list: Array) -> Dictionary:
	var out := {}
	for a: EnemyAttackData in list:
		if a.resource_name.begins_with("giant_"):
			continue  # 거인 발 구르기 (12-16, 이름 없는 거인 수 — 기술 넷 밖, test_giant_threats)
		out[a.move_name] = a
	return out


func test_four_named_skills_in_every_phase() -> void:
	var d := _d()
	assert_array(_named(d.patterns).keys()).contains_exactly_in_any_order(NAMES)
	for ph: BossPhaseData in d.phases + [d.boss_feel.extra_phase]:
		assert_array(_named(ph.patterns).keys()).contains_exactly_in_any_order(NAMES)
	assert_str(d.boss_feel.big_beat.label).is_equal("연막 낙하")
	assert_array(BossRuleCheck.problems(d)).is_empty()


## 꼴 = 피하는 법: 부채꼴(뒤·옆) · 직선(옆, 묶기 한 방) · 원(밖으로) · 고리(틈으로). 기술 거리 띠가 비지 않게 (impact 노트 고르기 함정).
func test_shapes_and_rules() -> void:
	var d := _d()
	var n := _named(d.patterns)
	var sweep: EnemyAttackData = n["해적칼 쓸기"]
	assert_int(int(sweep.kind)).is_equal(int(EnemyAttackData.Kind.CONE))
	assert_bool(sweep.counter_cue).is_true()
	assert_bool(sweep.momentum_big).is_true()
	assert_float(sweep.trigger_range).is_greater_equal(260.0)
	var snare: EnemyAttackData = n["올가미 던지기"]
	assert_int(int(snare.kind)).is_equal(int(EnemyAttackData.Kind.THRUST))
	assert_float(snare.root_time).is_between(0.1, 1.0)
	assert_object(snare.follow_up).is_null()  # 묶은 뒤 이어치기 없음 (틀 읽기가 0.35초로 줄이는 함정)
	var jar: EnemyAttackData = n["화약 항아리"]
	assert_int(int(jar.move_rank)).is_equal(int(EnemyAttackData.MoveRank.SIGNATURE))
	assert_float(jar.min_range).is_less_equal(150.0)
	assert_float(jar.reuse_after).is_between(15.0, 20.0)
	assert_object(jar.follow_up).is_null()
	var amb: EnemyAttackData = n[""]
	assert_bool("summon" in amb.draw_tags).is_true()
	assert_int(_named(d.phases[0].patterns)["해적칼 쓸기"].follow_up.kind).is_equal(int(EnemyAttackData.Kind.CONE))  # 2단계 +1타
	for ph: BossPhaseData in d.phases:
		var ids: Array = ph.summon.map(func(x: EnemyData) -> String: return String(x.id))
		assert_array(ids).contains_exactly_in_any_order(["tsushima_wako_c", "tsushima_wako_heavy"])  # 주기 부르기
	for a in BossRuleCheck.all_attacks(d):
		assert_str(String(a.strike_sfx)).is_not_equal("e_gun")


func test_finisher_smoke_leap_then_jar_ring() -> void:
	var a := _d().boss_feel.big_beat.attack
	assert_bool(a.leap).is_true()
	assert_object(a.smoke_vfx).is_not_null()  # 연기에 숨기: 뛰어오르는 자리·내리는 자리 연기
	var j := a.follow_up
	var m := j.marks
	assert_int(int(m.place)).is_equal(int(BossMarkData.Place.AROUND))
	assert_int(m.count).is_equal(6)
	assert_float(TAU * m.spread / m.count - 2.0 * m.radius).is_greater_equal(90.0)
	assert_bool(j.resource_name.begins_with("beat_")).is_true()
	assert_object(j.follow_up).is_null()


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
	# 부르기 (중장 설계 '대장 보완'): 왜구·궁수 줄 (총 없음), 왜구 중갑 섞음, 등장 = 쇠뇌수, 광폭 중장 = 모래바람 무사, 낭인 없음
	assert_str(String(f.calls.groggy_melee.id)).is_equal("tsushima_wako_c")
	assert_str(String(f.calls.groggy_gunners.member.id)).is_equal("tsushima_archer")
	assert_str(String(f.calls.entrance_gunners.member.id)).is_equal("tsushima_archer")
	assert_str(String(f.calls.melee_mix.id)).is_equal("tsushima_wako_heavy")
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


## 광폭 중장 = 모래바람 무사 (장판으로 메움), 등장 = 쇠뇌수 — 낭인은 부르지 않음.
func test_frenzy_mid_is_the_sand() -> void:
	var f := _d().boss_feel.frame
	var ws: Array = []
	_waves(load("res://data/stages/tsushima_1419.tres"), ws, {})
	var found := false
	for w: WaveData in ws:
		if w.elite_group.size() > f.calls.frenzy_mid_slot:
			assert_str(String(w.elite_group[f.calls.frenzy_mid_slot].id)).is_equal("tsushima_sand")
			assert_str(String(w.elite_group[f.calls.entrance_mid_slot].id)).is_equal("tsushima_crossbow")
			found = true
	assert_bool(found).is_true()


func test_draw_pool_by_mode() -> void:
	var pool := _d().boss_feel.draw_pool
	assert_array(pool.draws_by_mode).contains_exactly([0, 1, 2])
	assert_bool(pool.announce).is_false()
	var names: Array = pool.skills.map(func(a: EnemyAttackData) -> String: return a.draw_name)
	assert_array(names).contains_exactly_in_any_order(["내려찍기", "쓸고 돌진", "먼 돌진"])
	for s: EnemyAttackData in pool.skills:
		assert_bool("control" in s.draw_tags).is_false()  # 묶기는 보통 ② 하나 (BossRuleCheck)
	assert_int(BossDraw.draws_on(pool, 3, 0)).is_equal(0)
	assert_int(BossDraw.draws_on(pool, 3, 2)).is_equal(2)
