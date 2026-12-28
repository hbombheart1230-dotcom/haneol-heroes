extends GdUnitTestSuite
## 적장 사냥 바닥 (메인 12-27): 어려움·지옥의 첫 싸움에서 그 대장의 전장 바닥이 번져 나온다. 막는 것·걷는 땅은 벌판 그대로.

const FIELD := "res://data/stages/survival_field.tres"
const SAME: Array[StringName] = [&"floor_value", &"floor_saturation", &"floor_base", &"floor_stain", &"floor_kind", &"vignette", &"vignette_bleed",
	&"vignette_reach", &"telegraph_fill_mult", &"telegraph_line_mult"]


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLook.clarity = null
	StageLook.now = null


func _arena() -> Array:
	var root: Node2D = auto_free(FloorHost.new())
	var a := Arena.new()
	a.name = "Arena"
	a.theme = load(FIELD)
	root.add_child(a)
	add_child(root)
	return [root, a]


func _rung(opens: bool, stage: StringName) -> Dictionary:
	return {"host": stage, "bosses": [stage], "mids": [], "level": 1, "opens": opens}


## 열두 전장 모두 바닥이 있고, 옮겨 적은 값이 전장 것과 같다 (다르면 tools/art/hunt_floors.py를 다시).
func test_every_stage_has_its_own_floor() -> void:
	var seen := {}
	for id: String in FoeHuntIndex.get_default().stages.keys():
		var f := HuntFloorData.of(StringName(id))
		assert_object(f).override_failure_message(id).is_not_null()
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		for k in SAME:
			assert_that(f.get(k)).override_failure_message("%s %s" % [id, k]).is_equal(st.get(k))
		assert_str(f.look).is_equal(st.look.resource_path if st.look else "")
		assert_str(f.clarity).is_equal(st.enemy_clarity.resource_path if st.enemy_clarity else "")
		assert_str(f.step_fx).is_equal(st.step_fx.resource_path if st.step_fx else "")
		for p in HuntFloorData.files(StringName(id)):
			assert_bool(ResourceLoader.exists(p)).override_failure_message(p).is_true()
		var tex := load(f.tile) as Texture2D
		assert_float(f.px).override_failure_message(id).is_equal_approx(tex.get_width() * st.background_rect.size.x / 2048.0, 0.1)
		seen[f.tile] = true
	assert_int(seen.size()).is_equal(12)


## 바닥에 딸린 것만 바뀐다: 막는 것·걷는 땅·소품·넓이는 벌판 것 그대로, 전장 지도에 맞춘 겹침 그림은 없다.
func test_only_the_ground_changes() -> void:
	var field := load(FIELD) as StageTheme
	var t := HuntFloorData.of(&"hansan_1592").theme(field, FoeHunt.data().floor_pool_cell)
	for k: StringName in [&"map_blockers", &"walk_area", &"background_rect", &"solid_props", &"prop_textures", &"seed", &"camera_zoom", &"hazards"]:
		assert_that(t.get(k)).override_failure_message(String(k)).is_equal(field.get(k))
	assert_object(t.look.overlay_texture).is_null()
	assert_object((load("res://data/stages/looks/hansan_1592.tres") as StageLook).overlay_texture).is_not_null()  # 원본은 그대로
	assert_float(field.grass_per_mpx).is_greater(0.0)


## 빛 웅덩이는 드문드문 고르게: 어느 화면만 한 자리에도 셋을 넘지 않고, 거의 모든 자리에 하나는 있다.
func test_light_pools_are_spread_about_one_a_screen() -> void:
	var field := load(FIELD) as StageTheme
	for id: StringName in [&"hansan_1592", &"manchuria_395", &"gyeongbokgung_1433"]:
		var t := HuntFloorData.of(id).theme(field, FoeHunt.data().floor_pool_cell)
		var pools := LightPools.place(t.look, t.background_rect, [], [] as Array[Texture2D], t.seed)
		var bare := 0
		var spots := 0
		var view := Vector2(720, 1280) / t.camera_zoom
		for x in range(-1600, 1601, 200):
			for y in range(-1600, 1601, 200):
				var r := Rect2(Vector2(x, y) - view * 0.5, view)
				var n := pools.filter(func(p: Array) -> bool: return r.has_point(p[0])).size()
				spots += 1
				bare += int(n == 0)
				assert_int(n).override_failure_message("%s %s" % [id, r]).is_less_equal(4)
		assert_float(float(bare) / spots).override_failure_message("%s 빈 자리 %d/%d" % [id, bare, spots]).is_less(0.3)


## 난이도가 오르는 싸움에서만, 예고가 없을 때 번지기 시작하고, 다 번지면 굳는다.
func test_the_floor_turns_only_when_the_level_opens() -> void:
	var it := _arena()
	var m: Node2D = it[0]
	var a: Arena = it[1]
	var was := a.map.texture
	var walls := a.obstacles.get_child_count()
	var pics := a.props.items.filter(func(p: Array) -> bool: return p[1] == 2)
	assert_bool(FoeHuntFloor.spread(m, _rung(false, &"hansan_1592"))).is_true()
	assert_object(a.get_node_or_null(^"FloorSpread")).is_null()
	EnemyAttack.active_windups = 1
	assert_bool(FoeHuntFloor.spread(m, _rung(true, &"hansan_1592"))).is_false()  # 예고가 떠 있다
	assert_object(a.get_node_or_null(^"FloorSpread")).is_null()
	EnemyAttack.active_windups = 0
	assert_bool(FoeHuntFloor.spread(m, _rung(true, &"hansan_1592"))).is_true()
	var s := a.get_node(^"FloorSpread") as FloorSpread
	assert_float(s.secs).is_equal_approx(0.6, 0.001)
	assert_object(a.map.texture).is_same(was)  # 번지는 동안 밑은 옛 바닥
	var made := Arena.MapLayer.new()  # 번짐 재질이 다 번진 뒤 바닥과 같은 색 보정을 쓴다 (끝에 색이 안 튀게)
	a.dress(made, s.theme)
	var graded := made.material as ShaderMaterial
	assert_bool(s._mat.get_shader_parameter("graded")).is_true()
	for u: Dictionary in graded.shader.get_shader_uniform_list():
		assert_that(s._mat.get_shader_parameter(u.name)).override_failure_message(String(u.name)).is_equal(graded.get_shader_parameter(u.name))
	made.free()
	assert_int(s.get_index()).is_greater(a.map.get_index())
	assert_int(s.get_index()).is_less(a.lights.get_index())
	s._process(0.35)
	assert_int(a.props.items.size()).is_equal(pics.size())
	s._process(0.3)
	assert_str(a.map.texture.resource_path).is_equal("res://assets/textures/floor/hansan.png")
	assert_float(a.lights.modulate.a).is_equal(1.0)
	assert_int(a.lights.pools.size()).is_greater(10)
	assert_int(a.obstacles.get_child_count()).is_equal(walls)
	assert_float(TelegraphStyleData.floor_luma).is_equal_approx(a.theme.floor_base.get_luminance(), 0.001)
	assert_bool(s.is_queued_for_deletion()).is_true()
	# 다음 난이도도 이어서, 색 보정이 없는 전장으로도
	assert_bool(FoeHuntFloor.spread(m, _rung(true, &"myeongnyang_1597"))).is_true()
	(a.get_node(^"FloorSpread") as FloorSpread)._process(1.0)
	assert_str(a.map.texture.resource_path).is_equal("res://assets/textures/floor/myeongnyang.png")
	assert_object(a.map.material).is_null()
	assert_object(EnemyLook.clarity).is_not_null()


## 미리 그려 두기는 옛 바닥을 안 건드린다.
func test_warming_leaves_the_old_floor() -> void:
	var a: Arena = _arena()[1]
	var was := [a.map.texture, a.map.material, a.theme, a.props.items.size(), StageLook.now]
	FloorSpread.warm(a, HuntFloorData.of(&"manchuria_395").theme(a.theme, FoeHunt.data().floor_pool_cell))
	assert_object(a.get_node_or_null(^"FloorSpread")).is_null()
	assert_array([a.map.texture, a.map.material, a.theme, a.props.items.size(), StageLook.now]).is_equal(was)
	await get_tree().create_timer(0.4).timeout
	assert_array(a.get_children().filter(func(c: Node) -> bool: return c is FloorSpread)).is_empty()


## 빛은 영웅을 따라다니지 않고 땅에: 본편에 빛이 있는 전장은 웅덩이가 있고, 없는 낮 전장은 없는 그대로.
func test_light_lies_on_the_ground_not_on_the_hero() -> void:
	var field := load(FIELD) as StageTheme
	for f in DirAccess.get_files_at("res://data/runs/hunt_floors"):
		var h := load("res://data/runs/hunt_floors/" + f.trim_suffix(".remap")) as HuntFloorData
		if h.look == "":
			continue
		var from := load(h.look) as StageLook
		var l := h.theme(field, FoeHunt.data().floor_pool_cell).look
		assert_float(l.hero_light_color.a).override_failure_message(f).is_equal(0.0)
		assert_bool(l.pools_per_mpx > 0.0).override_failure_message(f).is_equal(from.pools_per_mpx > 0.0 or from.hero_light_color.a > 0.0)
	assert_float((load("res://data/stages/looks/hansan_1592.tres") as StageLook).hero_light_color.a).is_greater(0.0)  # 원본은 그대로


## 싸우는 중에 새로 그리는 그림이 없다: 가장자리 먹은 패를 고르는 동안 미리, 큰 그림은 뒤에서 미리 읽는다.
func test_nothing_is_painted_during_the_fight() -> void:
	var it := _arena()
	var rung := _rung(true, &"mukpodo_garden")
	assert_array(Array(FoeHuntFloor.files(rung))).contains([HuntFloorData.of(&"mukpodo_garden").tile])
	InkBleedTex._cache.clear()
	FoeHuntFloor.warm(it[0], rung)
	var n := InkBleedTex._cache.size()
	assert_int(n).is_greater(0)
	EnemyAttack.active_windups = 0
	assert_bool(FoeHuntFloor.spread(it[0], rung)).is_true()
	((it[1] as Arena).get_node(^"FloorSpread") as FloorSpread)._process(1.0)
	assert_int(InkBleedTex._cache.size()).is_equal(n)


## 사냥 판 흉내 (FoeHuntFloor가 읽는 것만).
class FloorHost extends Node2D:
	var player: Node2D
