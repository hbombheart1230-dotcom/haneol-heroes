extends GdUnitTestSuite
## 고른 난이도 → 우두머리 뽑기·지옥 단계(BossDraw), 적 성질(EnemyData.active_traits), 중간 우두머리 성질(MidBossTraits) 연결.
## 보통(0)은 지금과 똑같다: 성질 없음, 중간 성질 없음, 우두머리 단계·기술 그대로.

const STAGE_ENEMIES := {
	"waegun_soldier": "hansan_scatter", "waegun_heavy": "hansan_shield",
	"heavy": "manchuria_crescent_guard", "chaser": "manchuria_drive",
	"jurchen_heavy": "gyeongbok_gate_guard", "jurchen_soldier": "gyeongbok_outer_ring",
	"cc_beetle": "chochungdo_roll_shell", "cc_mouse": "chochungdo_burrow",
}

var _old_id: StringName
var _old_hero: StringName
var _old_path: String
var _old_cleared: Dictionary
## 이 시험이 띄운 main (판 시작 흐름이 고르기를 기다리며 트리를 멈춘다 — after_test에서 풀고 지운다).
var _mains: Array[Node] = []


func before_test() -> void:
	_old_id = GameSettings.difficulty_id
	_old_hero = GameSettings.hero_id
	_old_path = GameSettings.settings_path
	_old_cleared = GameSettings.level_cleared
	GameSettings.settings_path = GameSettings.test_path()
	SafeConfig.remove_all(GameSettings.settings_path)  # 앞 스위트가 남긴 시험 저장(같은 경로)을 main이 읽어 영웅·진행이 바뀌던 것 (순서 오염)


func after_test() -> void:
	# main.tscn은 새 설정에서 첫 화면·고르기를 기다리며 트리를 멈춘다 (StartFlow._hold). 안 풀면 시험 도구까지 멈춰
	# 스위트가 끝나지 않는다 (클라우드·PC 모두 25분+ 멈춤, 다른 main.tscn 시험처럼 풀어 준다).
	get_tree().paused = false
	for m in _mains:
		if is_instance_valid(m):
			m.free()
	_mains.clear()
	GameSettings.difficulty_id = _old_id
	GameSettings.hero_id = _old_hero
	GameSettings.settings_path = _old_path
	GameSettings.level_cleared = _old_cleared
	SafeConfig.remove_all(GameSettings.test_path())  # 백업·임시 파일까지


func _main(id: StringName) -> Node:
	GameSettings.difficulty_id = id
	GameSettings.hero_id = &"gwanggaeto"  # 기본 판(default_run) 전장 만주의 주인: 다른 영웅이면 원정(사다리 덤 +1)이 된다
	GameSettings.stage_picked = false  # 앞 시험이 강제 전장(stage_picked)을 남기면 원정으로 잡혀 단계가 +1 된다 (조각 순서에 따라 실패하던 것)
	# 어려움·지옥은 전장의 보통·어려움 칸을 다 깨야 열린다 (DifficultyUnlock): 광개토 캠페인을 두 단계 다 깬 것으로
	GameSettings.level_cleared = {}
	var gw: HeroData = load("res://data/heroes/gwanggaeto.tres")
	for lv in [0, 1]:
		for sid in gw.campaign.ids():
			DifficultyUnlock.mark(gw.id, lv, sid)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	_mains.append(m)
	return m


func test_traits_are_off_at_normal_and_on_from_hard() -> void:
	for id in STAGE_ENEMIES:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_array(e.active_traits(0)).override_failure_message(id).is_empty()
		var one := e.active_traits(1)
		assert_int(one.size()).override_failure_message(id).is_equal(1)
		assert_str(String(one[0].id)).is_equal(STAGE_ENEMIES[id])
		var ids := e.active_traits(2).map(func(t: EnemyTraitData) -> String: return String(t.id))
		assert_bool(ids.has(STAGE_ENEMIES[id])).override_failure_message(id).is_true()  # 어려움(2)부터는 영웅 성장 맞서기가 하나 더 (test_growth_counters)
		assert_int(ids.size()).override_failure_message(id).is_less_equal(2)


func test_mid_boss_trait_count_follows_level() -> void:
	var pool := MidBossTraitPool.get_default()
	assert_int(pool.count_for(0)).is_equal(0)
	assert_int(pool.count_for(1)).is_equal(1)
	assert_int(pool.count_for(2)).is_equal(2)  # 똑똑함 단계 (SmartsLadder): 2 = 어려움 1칸 (사다리 '가': 둘)
	assert_int(pool.count_for(3)).is_equal(3)  # 3 = 지옥 1칸 (사다리 '다': 지옥 떼어 놓기)
	assert_int(pool.count_for(9)).is_equal(3)  # 넘치면 마지막 단계


func test_normal_run_is_unchanged() -> void:
	var m := _main(&"normal")
	var sp: EnemySpawner = m.spawner
	assert_int(sp.difficulty_level).is_equal(0)
	assert_object(sp.mid_traits).is_null()
	var st: StageTheme = m.run_config.stage
	assert_int(sp.boss_data.phases.size()).is_equal(st.boss.phases.size())  # 지옥 단계 안 붙음
	var e := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2.ZERO)
	assert_int(e.difficulty_level).is_equal(0)
	assert_array(e.data.active_traits(e.difficulty_level)).is_empty()


func test_hell_run_turns_everything_on() -> void:
	var m := _main(&"hell")
	var sp: EnemySpawner = m.spawner
	var s := SmartsLadder.get_default().smarts(2, 0)  # 지옥 1칸 = 똑똑함 3 (사다리 2026-12-01)
	assert_int(sp.difficulty_level).is_equal(s)
	assert_int(sp.difficulty_mode).is_equal(2)
	assert_object(sp.mid_traits).is_not_null()
	assert_int(sp.mid_traits.count).is_equal(3)  # 지옥 1칸 = 똑똑함 3 (사다리 '다': 지옥 떼어 놓기)
	var st: StageTheme = m.run_config.stage
	assert_int(sp.boss_data.phases.size()).is_equal(st.boss.phases.size() + 1)  # 지옥 단계 하나 더
	var e := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2.ZERO)
	assert_int(e.difficulty_level).is_equal(s)
	assert_int(e.difficulty_mode).is_equal(2)
	assert_int(e.data.active_traits(e.difficulty_level).size()).is_equal(2)  # 흩어짐 + 잔매 (영웅 성장 맞서기)
	var t := sp.spawn_one()  # 때맞춰 나오는 졸병 길에도 단계가 간다
	assert_object(t).is_not_null()
	assert_int(t.difficulty_level).is_equal(s)
	assert_int(t.difficulty_mode).is_equal(2)


func test_hard_run_gives_one_mid_trait_and_no_hell_phase() -> void:
	var m := _main(&"hard")
	var sp: EnemySpawner = m.spawner
	assert_int(sp.mid_traits.count).is_equal(2)  # 똑똑함 2 (사다리 '가')
	assert_int(sp.boss_data.phases.size()).is_equal(m.run_config.stage.boss.phases.size())


func test_chochungdo_boss_has_its_draw_pool() -> void:
	var frog := load("res://data/enemies/cc_frog.tres") as EnemyData
	assert_object(frog.boss_feel.draw_pool).is_not_null()
	assert_int(BossDraw.draws_for(frog.boss_feel.draw_pool, 0)).is_equal(0)
	assert_int(BossDraw.draws_for(frog.boss_feel.draw_pool, 1)).is_greater(0)
