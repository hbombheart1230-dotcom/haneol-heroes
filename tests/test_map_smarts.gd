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


## 덤: 차례 0은 그대로 (지금 판과 같음), 표의 값 이상이면 +1씩. 난이도와 더한다.
func test_ladder_adds_map_bonus_to_difficulty() -> void:
	var l := SmartsLadder.get_default()
	assert_object(l).is_not_null()
	assert_int(l.bonus(0)).is_equal(0)
	for i in l.map_steps.size():
		assert_int(l.bonus(l.map_steps[i])).is_equal(i + 1)
	assert_int(l.smarts(0, 0)).is_equal(0)
	assert_int(l.smarts(1, 0)).is_equal(1)
	assert_int(l.smarts(2, 0)).is_equal(2)
	assert_int(l.smarts(0, 2)).is_equal(l.bonus(2))
	assert_int(l.smarts(-1, 0)).is_equal(0)


## 판(main 모양)에서: 판 설정의 난이도 + 그 전장 차례. 무대 장치 박자는 난이도만 (StageApply._wire_hazards는 BossDraw.level_of).
func test_level_of_reads_run_stage_and_difficulty() -> void:
	var m := _Main.new()
	m.heroes = _heroes()
	m.run_config = RunConfig.new()
	m.run_config.stage = load("res://data/stages/hansan_1592.tres")
	m.run_config.difficulty_level = 1
	assert_int(RunPick.map_step(m)).is_equal(0)
	assert_int(SmartsLadder.level_of(m)).is_equal(1)
	var later := (m.run_config.stage as StageTheme).duplicate() as StageTheme
	later.id = &"noryang_1598"
	m.run_config.stage = later
	assert_int(RunPick.map_step(m)).is_equal(2)
	assert_int(SmartsLadder.level_of(m)).is_equal(1 + SmartsLadder.get_default().bonus(2))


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
