extends GdUnitTestSuite
## 적 몸 비침 (사용자 12-08 "비침은 다 없게, 진짜 떠다니거나 연출이 필요한 애들만"): 모든 적 재질의 see_mult는
## BossInkData.see (기본 0 = 불투명), 적 자료 see_through ≥ 0이면 그 값. 구운 그림·3D 같은 값, 두 셰이더가 비침에만 곱한다.

const BOSS := "res://data/enemies/waegun_commander.tres"
const MID := "res://data/enemies/waegun_gunner_captain.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const SHADERS := ["res://shaders/enemy_rim.gdshader", "res://shaders/enemy_live_body.gdshaderinc"]


func after_test() -> void:
	EnemyLook._cache.clear()


func test_every_enemy_is_opaque_by_default() -> void:
	assert_float(BossInk.data().see).is_equal(0.0)
	EnemyLook._cache.clear()
	for path in [BOSS, MID, SOLDIER]:
		var d: EnemyData = load(path)
		assert_float(d.see_through).is_less(0.0)  # 늘 비치는 적은 지금 없다
		var m := EnemyLook.material_for(d)
		assert_float(float(m.get_shader_parameter("see_mult"))).override_failure_message(path).is_equal(0.0)
	var boss: EnemyData = load(BOSS)
	var live := EnemySprite3D.material_for(boss, EnemySprite3D.live_data(boss), null)
	assert_float(float(live.get_shader_parameter("see_mult"))).is_equal(0.0)


func test_no_enemy_data_keeps_see_through_without_reason() -> void:
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d:
			assert_float(d.see_through).override_failure_message(f).is_less(0.0)


func test_floating_ghost_keeps_its_own_see_through() -> void:
	var d := (load(SOLDIER) as EnemyData).duplicate() as EnemyData
	d.see_through = 0.7
	EnemyLook._cache.clear()
	assert_float(BossInk.see(d)).is_equal(0.7)


func test_both_shaders_scale_only_the_see_through() -> void:
	for path in SHADERS:
		var src := FileAccess.get_file_as_string(path)
		assert_bool(src.contains("uniform float see_mult = 0.0")).override_failure_message(path).is_true()  # 셰이더 기본도 불투명
		assert_bool(src.contains("foot * 0.5 * see_mult")).override_failure_message(path).is_true()
		assert_bool(src.contains("ghost_color.rgb * 1.2, foot * 0.6")).override_failure_message(path).is_true()  # 물듦은 그대로
