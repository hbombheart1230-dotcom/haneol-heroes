extends GdUnitTestSuite
## 우두머리 단계 바닥 색 입힘 바꾸기 (PhaseLook, 노량 지옥 "동틀 녘"): 셰이더 값만 바뀌고 지도 노드·재질은 그대로.

const DAWN := "res://data/stages/looks/noryang_dawn.tres"
const NIGHT := "res://data/stages/looks/noryang_night.tres"


func _rig() -> Array:
	var main: Node = auto_free(Node.new())
	add_child(main)
	var arena := Arena.new()
	arena.name = "Arena"
	main.add_child(arena)
	if arena.map == null:
		arena.map = Arena.MapLayer.new()
		arena.add_child(arena.map)
	arena.map.grade(1.0, 1.0, load(NIGHT) as StageLook)
	var sp := Node.new()
	main.add_child(sp)
	return [arena, sp]


func test_dawn_changes_only_shader_values() -> void:
	var r := _rig()
	PhaseLook.apply(r[1], load(DAWN) as StageLook, 0.0)
	var cur := PhaseLook.current(r[1])
	var dawn := load(DAWN) as StageLook
	assert_float(float(cur["value_mult"])).is_equal_approx(dawn.value_mult, 0.001)
	assert_float(float(cur["tint_mix"])).is_equal_approx(dawn.tint_mix, 0.001)


func test_fade_moves_values_over_time_on_the_same_material() -> void:
	var r := _rig()
	var arena: Arena = r[0]
	var mat := arena.map.material
	var night := load(NIGHT) as StageLook
	var dawn := load(DAWN) as StageLook
	PhaseLook.apply(r[1], dawn, 0.2)
	assert_object(arena.map.material).is_same(mat)  # 새 재질·노드 없음 (그리기 호출 그대로)
	await await_millis(400)
	assert_float(float(PhaseLook.current(r[1])["value_mult"])).is_equal_approx(dawn.value_mult, 0.01)
	assert_bool(dawn.value_mult > night.value_mult).is_true()  # 밝아진다


func test_dawn_is_not_red() -> void:
	var dawn := load(DAWN) as StageLook
	assert_bool(dawn.light_tint.g >= 0.85 and dawn.light_tint.b >= 0.7).is_true()  # 금빛·분홍 기운만 (붉은 예고 보호)


func test_noryang_hell_phase_brings_the_dawn() -> void:
	var d := load("res://data/enemies/noryang_shimazu.tres") as EnemyData
	assert_object(d.boss_feel.extra_phase.look).is_equal(load(DAWN))
	for ph in d.phases:
		assert_object(ph.look).is_null()  # 보통·어려움 단계는 밤 그대로
