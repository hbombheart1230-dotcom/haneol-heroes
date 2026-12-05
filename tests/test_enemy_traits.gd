extends GdUnitTestSuite
## 적 성질 (EnemyTraits): 순수 움직임 + 데이터 + 보통(비어 있음)은 지금 그대로.

const SCATTER := preload("res://data/enemies/traits/hansan_scatter.tres")
const SHIELD := preload("res://data/enemies/traits/hansan_shield.tres")


func test_scatter_retreats_only_with_cue_and_in_range() -> void:
	var dir := Vector2.RIGHT * 100.0
	var to := Vector2.RIGHT
	assert_vector(EnemyTraits.scatter_dir(dir, to, 100.0, false, SCATTER, 1.0)).is_equal(dir)  # 고리 없음
	assert_vector(EnemyTraits.scatter_dir(dir, to, 400.0, true, SCATTER, 1.0)).is_equal(dir)  # 멀다
	var out := EnemyTraits.scatter_dir(dir, to, 100.0, true, SCATTER, 1.0)
	assert_float(out.dot(to)).is_less(dir.dot(to))  # 쫓는 힘이 줄었다
	assert_float(out.dot(to)).is_less(0.0)  # 80% 물러남 = 뒤로


func test_scatter_splits_by_side() -> void:
	var a := EnemyTraits.scatter_dir(Vector2.RIGHT * 100.0, Vector2.RIGHT, 100.0, true, SCATTER, 1.0)
	var b := EnemyTraits.scatter_dir(Vector2.RIGHT * 100.0, Vector2.RIGHT, 100.0, true, SCATTER, -1.0)
	assert_float(a.y * b.y).is_less(0.0)  # 서로 반대쪽


func test_shield_goal_is_in_front_of_ally_toward_hero() -> void:
	var g := EnemyTraits.shield_goal(Vector2(0, 0), Vector2(500, 0), 90.0)
	assert_vector(g).is_equal(Vector2(90, 0))
	assert_vector(EnemyTraits.shield_goal(Vector2(5, 5), Vector2(5, 5), 90.0)).is_equal(Vector2(5, 5))  # 겹치면 제자리


func test_shield_velocity_holds_at_goal() -> void:
	assert_vector(EnemyTraits.shield_velocity(Vector2(90, 0), Vector2(90, 10), 120.0, 24.0)).is_equal(Vector2.ZERO)
	var v := EnemyTraits.shield_velocity(Vector2(0, 0), Vector2(200, 0), 120.0, 24.0)
	assert_vector(v).is_equal(Vector2(120, 0))


func test_empty_traits_is_noop() -> void:
	var d := EnemyData.new()
	assert_array(d.active_traits()).is_empty()
	d.traits = [SCATTER]
	assert_int(d.active_traits().size()).is_equal(0)  # 보통(0)은 달려 있어도 꺼짐
	assert_int(d.active_traits(1).size()).is_equal(1)


## 보통 후반 성질 (사용자 결정 2026-11-30): 전장마다 1개만 보통 물결 5부터. 그 전 물결·모르는 물결(0)은 지금 그대로.
const LATE := {
	"waegun_heavy": "hansan_shield", "chaser": "manchuria_drive",
	"jurchen_soldier": "gyeongbok_outer_ring", "cc_mouse": "chochungdo_burrow",
	"cc_beetle": "chochungdo_roll_shell",  # 초충도는 6물결부터 하나 더 (사용자 2026-12-01 안 초1: 서툰 봇이 다 깨서)
	# 영웅 성장 맞서기 (메인 2026-12-02, 사용자 '추천대로'): 쉬운 전장(만주·초충도)만 보통 물결 5부터 하나씩, 적 하나에 하나까지.
	"heavy": "growth_dash_end_normal", "cc_grasshopper": "growth_punish_charge_normal",
}


func test_shipped_enemies_run_no_traits_at_normal_before_late_waves() -> void:
	for path in DirAccess.get_files_at("res://data/enemies"):
		if path.ends_with(".tres"):
			var e := load("res://data/enemies/" + path) as EnemyData
			if e:
				for wave in [0, 1, 2, 3, 4]:
					assert_array(_no_lead(e.active_traits(0, wave))).override_failure_message("%s wave %d" % [path, wave]).is_empty()


func test_normal_late_waves_turn_on_exactly_one_trait_per_stage() -> void:
	var seen := {}
	for path in DirAccess.get_files_at("res://data/enemies"):
		if path.ends_with(".tres"):
			var e := load("res://data/enemies/" + path) as EnemyData
			if e:
				for wave in [5, 6]:
					for t in _no_lead(e.active_traits(0, wave)):
						seen[String(t.id)] = true
				assert_int(_no_lead(e.active_traits(0, 5)).size()).override_failure_message(path).is_less_equal(1)
	var want := {}
	for k in LATE:
		want[LATE[k]] = true
	assert_dict(seen).is_equal(want)


## 원거리 견제 성질(Kind 12번부터: 앞질러 쏘기·부채 화살)은 물결 규칙 밖 (메인 2026-12-03, 사용자 '광개토는 견제가 없다').
## 켜는 물결은 저마다 시험이 따로 본다 (test_lead_shot·test_bow_fan).
static func _no_lead(list: Array[EnemyTraitData]) -> Array[EnemyTraitData]:
	return list.filter(func(t: EnemyTraitData) -> bool: return int(t.kind) < 12)


func test_hard_and_hell_unchanged_by_late_field() -> void:
	var d := EnemyData.new()
	d.traits = [SCATTER]
	assert_int(d.active_traits(1, 0).size()).is_equal(1)
	assert_int(d.active_traits(2, 3).size()).is_equal(1)


## min_wave (메인 12-05 지옥 '함께 싸우기'): 이 물결부터만, 지옥 전용과 같이 — 3물결 정예 벽은 그대로.
func test_min_wave_gates_by_wave_and_keeps_hell_only() -> void:
	var t := SCATTER.duplicate() as EnemyTraitData
	t.min_level = 2
	t.hell_only = true
	t.min_wave = 4
	var list: Array[EnemyTraitData] = [t]
	assert_int(EnemyData.pick_traits(list, 2, 3, 2).size()).is_equal(0)  # 3물결: 아직
	assert_int(EnemyData.pick_traits(list, 2, 4, 2).size()).is_equal(1)  # 4물결 지옥
	assert_int(EnemyData.pick_traits(list, 2, 6, 1).size()).is_equal(0)  # 어려움은 지옥 전용이라 안 켬
	t.min_wave = 0
	assert_int(EnemyData.pick_traits(list, 2, 1, 2).size()).is_equal(1)  # 0 = 전 물결 (예전 그대로)


func test_trait_data_labels_are_korean() -> void:
	for t in [SCATTER, SHIELD]:
		assert_bool(t.label != "").is_true()
		assert_bool(t.label.unicode_at(0) >= 0xAC00).is_true()


func test_flank_bends_only_when_far() -> void:
	var t := load("res://data/enemies/traits/chochungdo_burrow.tres") as EnemyTraitData
	var dir := Vector2.RIGHT * 100.0
	assert_vector(EnemyTraits.flank_dir(dir, 100.0, t, 1.0)).is_equal(dir)  # 가깝다: 곧장
	var a := EnemyTraits.flank_dir(dir, 400.0, t, 1.0)
	var b := EnemyTraits.flank_dir(dir, 400.0, t, -1.0)
	assert_float(a.y * b.y).is_less(0.0)  # 마리마다 반대쪽으로 비낀다
	assert_float(a.length()).is_equal_approx(dir.length(), 0.01)


func test_stage_trait_sets_load_with_korean_labels() -> void:
	for f in DirAccess.get_files_at("res://data/enemies/traits"):
		if f.ends_with(".tres"):
			var t := load("res://data/enemies/traits/" + f) as EnemyTraitData
			if t == null:
				continue  # 같은 폴더의 중간 우두머리 성질 묶음(mid_boss_traits.tres) 등 다른 종류
			assert_object(t).is_not_null()
			assert_bool(t.label != "" and t.label.unicode_at(0) >= 0xAC00).is_true()
