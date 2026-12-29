extends GdUnitTestSuite
## 우두머리 주기 소환 (BossFeelData.summon_every·summon_first, BossStaging): 꺼져 있으면 단계 전환 때만 부르고,
## 켜면 첫 시각 뒤 외침 한 박자 → 먹 번짐 예고 → 부하. max_minions를 넘지 않는다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const COMMANDER := "res://data/enemies/jurchen_chieftain.tres"  # 단계마다 부하를 부르는 우두머리 (와키자카는 보스 틀: 부르기는 광폭 때만, 12-09)
const BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog"]
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _boss(every: float, first: float) -> EnemyData:
	var d := ResourceLoader.load(COMMANDER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	d.boss_feel = d.boss_feel.duplicate() as BossFeelData
	d.boss_feel.summon_every = every
	d.boss_feel.summon_first = first
	d.boss_feel.intro_hold = 0.0
	return d


func _step(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		t += DT
		for c in sp.get_children():
			if c.is_queued_for_deletion():
				continue
			if c is SpawnWarning or c is BossStaging:
				c._physics_process(DT)


func _minions() -> int:
	return sp.alive_count() + sp._warnings - 1


func test_rhythm_list_follows_phase() -> void:
	var d := _boss(10.0, 5.0)
	var e := sp.spawn_elite(Vector2(0, -200), d)
	assert_array(BossStaging.rhythm_list(e)).is_equal(d.phases[0].summon)  # 1단계: 첫 전환의 부하
	e.phase_index = 2
	assert_array(BossStaging.rhythm_list(e)).is_equal(d.phases[1].summon)


func test_off_by_default_summons_nothing_before_phase() -> void:
	var e := sp.spawn_elite(Vector2(0, -200), _boss(0.0, -1.0))
	assert_object(e).is_not_null()
	_step(20.0)
	assert_int(_minions()).is_equal(0)


func test_first_summon_after_first_seconds_and_capped() -> void:
	var d := _boss(6.0, 3.0)
	var e := sp.spawn_elite(Vector2(0, -200), d)
	assert_object(e).is_not_null()
	_step(2.5)
	assert_int(_minions()).is_equal(0)
	_step(1.5)
	assert_int(_minions()).is_greater(0)
	_step(30.0)
	assert_int(_minions()).is_less_equal(d.boss_feel.max_minions)


func test_group_members_count_toward_cap_unless_turned_off() -> void:
	var d := ResourceLoader.load("res://data/enemies/waegun_elite.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	d.boss_feel = d.boss_feel.duplicate() as BossFeelData
	d.boss_feel.cap_counts_group = true
	var a := sp.spawn_elite(Vector2(0, -200), d)
	sp.spawn_elite(Vector2(200, -200), d)
	var stg := BossStaging.of(a)
	assert_int(stg.minion_count()).is_equal(1)  # 지금: 무리 한 명도 부하로 센다
	d.boss_feel.cap_counts_group = false
	assert_int(stg.minion_count()).is_equal(0)  # 끄면 부른 부하만


## 사용자 요청 "우두머리가 잡몹을 더 빨리 소환" (L1안): 네 최종 우두머리와 셋 12종 모두 첫 8초, 15초마다, 셋끼리는 상한에서 뺌.
func test_bosses_and_trios_use_plan_l1() -> void:
	var ids := BOSSES.duplicate()
	for st_id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var st := load("res://data/stages/%s.tres" % st_id) as StageTheme
		for e: EnemyData in (st.waves.waves[FoeHuntPlan.mid_wave(st.waves)] as WaveData).elite_group:
			var eid := String(e.resource_path.get_file().get_basename())
			if not ids.has(eid):  # 같은 정예가 둘이어도 (경복궁 3물결 여진 정예) 한 종으로
				ids.append(eid)
	assert_int(ids.size()).is_equal(16)  # 우두머리 넷 + 셋 무리 12종
	for id in ids:
		var f := (load("res://data/enemies/%s.tres" % id) as EnemyData).boss_feel
		assert_float(f.summon_every).override_failure_message(id).is_equal(15.0)
		assert_float(f.summon_first).override_failure_message(id).is_equal(8.0)
		assert_bool(f.cap_counts_group).override_failure_message(id).is_false()
