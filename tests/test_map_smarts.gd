extends GdUnitTestSuite
## 지도 차례 → 똑똑함 (사용자 2026-12-01, build/plan/growth_smarts_plan.md 2판): 적은 영웅 영구 성장이 아니라 지도(전장 차례)를 따른다.
## 지도 차례 = 전장이 주인 영웅 캠페인의 몇 번째 칸인지 (RunPick.step_of). 똑똑함 단계 = 난이도 + 지도 덤 (SmartsLadder).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _heroes() -> Array:
	var out: Array = []
	for id in HEROES:
		out.append(load("res://data/heroes/%s.tres" % id))
	return out


## 지금 만든 넷은 모두 캠페인 첫 칸 = 차례 0 (누가 원정으로 와도 같다). 다음 칸(0.5 새 전장)은 1·2.
func test_map_step_is_the_campaign_slot() -> void:
	var hs := _heroes()
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		assert_int(RunPick.step_of(hs, StringName(id))).override_failure_message(id).is_equal(0)
	assert_int(RunPick.step_of(hs, &"myeongnyang_1597")).is_equal(1)
	assert_int(RunPick.step_of(hs, &"noryang_1598")).is_equal(2)
	assert_int(RunPick.step_of(hs, &"no_such_stage")).is_equal(0)
	assert_int(RunPick.step_of(hs, &"")).is_equal(0)


## 사다리 (사용자 2026-12-01, difficulty_structure.md 8-1): 자기 1칸 < 원정 1칸 < 어려움 1칸 < 지옥 1칸, 칸이 뒤일수록 위.
## 원정 덤은 보통에서만 (어려움·지옥은 자기·원정 같음), 수치 단계는 지도 칸 + 원정 한 칸 (난이도는 수치 없음).
func test_ladder_order() -> void:
	var l := SmartsLadder.get_default()
	assert_object(l).is_not_null()
	var own := l.smarts(0, 0)
	var away := l.smarts(0, 0, true)
	var hard := l.smarts(1, 0)
	var hell := l.smarts(2, 0)
	assert_array([own, away, hard, hell]).is_equal([0, 0, 2, 3])  # 보통은 0 — 영리함 끔 (메인 12-08)
	assert_int(l.smarts(1, 0, true)).is_equal(hard)  # 어려움은 자기·원정 같음
	assert_int(l.smarts(2, 0, true)).is_equal(hell)
	assert_int(l.smarts(0, 2)).is_equal(0)  # 자기 3칸 보통도 0
	assert_int(l.smarts(0, 2, true)).is_equal(0)  # 원정 3칸 보통도 0
	assert_int(l.smarts(1, 2)).is_equal(4)
	assert_int(l.smarts(2, 2)).is_equal(5)
	assert_int(l.smarts(-1, 0)).is_equal(0)  # 판 시작 전(-1) = 보통
	var e := l.expedition_tier  # 데이터 값 (지금 0: 전장 넷에서는 원정에 수치 한 칸이 지옥만큼 어려웠다)
	assert_array([l.tier(0), l.tier(0, true), l.tier(2), l.tier(2, true)]).is_equal([0, e, 2, 2 + e])


## 판(main 모양)에서: 판 설정의 난이도 + 그 전장 칸 + 원정(지금 영웅의 캠페인에 없는 전장).
func test_level_of_reads_run_stage_hero_and_difficulty() -> void:
	var m := _Main.new()
	m.heroes = _heroes()
	m.player = _P.new()
	m.player.hero = m.heroes[0]  # 이순신
	m.run_config = RunConfig.new()
	m.run_config.stage = load("res://data/stages/hansan_1592.tres")
	m.run_config.difficulty_level = 0
	assert_int(RunPick.map_step(m)).is_equal(0)
	assert_bool(RunPick.is_expedition(m)).is_false()
	assert_int(SmartsLadder.level_of(m)).is_equal(0)
	assert_int(SmartsLadder.tier_of(m)).is_equal(0)
	m.player.hero = m.heroes[1]  # 광개토가 한산으로 원정
	assert_bool(RunPick.is_expedition(m)).is_true()
	var e := SmartsLadder.get_default().expedition_tier
	assert_int(SmartsLadder.level_of(m)).is_equal(0)  # 보통 원정도 0 (메인 12-08)
	assert_int(SmartsLadder.tier_of(m)).is_equal(e)
	m.run_config.difficulty_level = 1
	assert_int(SmartsLadder.level_of(m)).is_equal(2)
	assert_int(SmartsLadder.tier_of(m)).is_equal(e)  # 원정 수치 덤은 난이도와 상관없이
	var later := (m.run_config.stage as StageTheme).duplicate() as StageTheme
	later.id = &"noryang_1598"
	m.run_config.stage = later
	m.player.hero = m.heroes[0]
	assert_int(RunPick.map_step(m)).is_equal(2)
	assert_int(SmartsLadder.level_of(m)).is_equal(4)
	assert_int(SmartsLadder.tier_of(m)).is_equal(2)


## 지옥 전용 성질 (EnemyTraitData.min_mode 2): 똑똑함 단계가 높아도 고른 난이도가 지옥일 때만.
func test_hell_only_trait_needs_hell() -> void:
	var t := EnemyTraitData.new()
	t.min_mode = DifficultyGate.HELL  # 예전 hell_only (12-20 합침)
	var d := EnemyData.new()
	d.traits = [t]
	assert_array(d.active_traits(5, 6, 1)).is_empty()
	assert_int(d.active_traits(3, 1, 2).size()).is_equal(1)


## 지옥 우두머리 단계 하나 더는 고른 난이도(mode)만 본다: 어려움 3칸(똑똑함 4)이라도 붙지 않는다.
func test_extra_phase_follows_mode_not_smarts() -> void:
	var boss := load("res://data/enemies/boss_general.tres") as EnemyData
	assert_object(boss.boss_feel.extra_phase).is_not_null()
	var n := boss.phases.size()
	assert_int(BossDraw.apply(boss, 4, -1, 4, 1).phases.size()).is_equal(n)
	assert_int(BossDraw.apply(boss, 4, -1, 3, 2).phases.size()).is_equal(n + 1)


## 물결의 똑똑함 대형 (WaveData.smarts_formations): 단계가 from 이상일 때만 차례 자리에 더해진다. 기본 대형 자리는 그대로.
func test_smarts_formation_joins_only_at_its_step() -> void:
	var soldier := load("res://data/enemies/waegun_soldier.tres") as EnemyData
	var f_base := FormationData.new()
	var f_smart := FormationData.new()
	var w := WaveData.new()
	w.swarm = false
	for i in 6:
		w.enemies.append(soldier)
	w.formations.append(f_base)
	w.formation_after = PackedInt32Array([4])
	w.smarts_formations.append(f_smart)
	w.smarts_formation_after = PackedInt32Array([2])
	w.smarts_formation_from = PackedInt32Array([1])
	assert_int(w.formations_at(0).size()).is_equal(1)
	assert_int(w.formations_at(1).size()).is_equal(2)
	var set := WaveSetData.new()
	set.waves.append(w)
	for s in [0, 1]:
		var r := WaveRunner.new(set)
		r.smarts = s
		r._start(0)
		var at_base: int = r._queue.find(f_base)
		var at_smart: int = r._queue.find(f_smart)
		if s == 0:
			assert_int(at_smart).is_equal(-1)
			assert_int(at_base).is_equal(4)
		else:
			assert_int(at_smart).is_equal(2)
			assert_int(at_base).is_equal(5)  # 기본 대형은 적 4마리 뒤 그대로 (앞에 대형 하나가 끼어 자리 +1)


## 생성기의 단계가 물결 진행에도 간다 (set_waves 앞·뒤 어느 쪽에 정해도).
func test_spawner_passes_smarts_to_waves() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.difficulty_level = 2
	sp.set_waves(WaveSetData.new())
	assert_int(sp.waves.smarts).is_equal(2)
	sp.difficulty_level = 1
	assert_int(sp.waves.smarts).is_equal(1)


class _Main:
	extends RefCounted
	var heroes: Array = []
	var run_config: RunConfig
	var player: _P


class _P:
	extends RefCounted
	var hero: HeroData
