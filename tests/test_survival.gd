extends GdUnitTestSuite
## 끝없는 싸움 재기 조각 (12-22): 가상 대기줄·가장자리 밖 등장·뒤처진 졸병 되돌리기·큰 지도 칸 크기, 그리고 지금 전장은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const GUNNER := preload("res://data/enemies/waegun_gunner.tres")
const FIELD := "res://data/stages/survival_field.tres"

var player: Player
var sp: EnemySpawner


func after_test() -> void:
	SurvivalSpawn.bench_cap = 0
	SurvivalSpawn.bench_recall = -1
	SurvivalSpawn.bench_god = false


func _rig(cap: int = 4) -> SurvivalData:
	player = auto_free(Player.new())
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	add_child(sp)
	sp.set_physics_process(false)
	sp.spawn_table = [SOLDIER, GUNNER]
	sp.spawn_weights = PackedFloat32Array([3, 1])
	var d := SurvivalData.new()
	d.cap = cap
	d.spawn_per_tick = 2
	d.pack_max = 0  # 이 묶음은 하나씩 나오는 옛 길 (무리는 test_survival_packs)
	SurvivalSpawn.setup(sp, d, 77)
	return d


func test_queue_same_seed_same_order() -> void:
	var a := SurvivalQueue.new(5)
	var b := SurvivalQueue.new(5)
	var table := [SOLDIER, GUNNER]
	var w := PackedFloat32Array([3, 1])
	for i in 40:
		assert_object(a.next(table, w)[0]).is_same(b.next(table, w)[0])
		assert_float(a.angle()).is_equal(b.angle())


func test_recalled_come_first_with_their_hp_and_are_not_kills() -> void:
	var q := SurvivalQueue.new(1)
	q.give_back(GUNNER, 7)
	assert_int(q.recalled).is_equal(1)
	assert_int(q.killed).is_equal(0)
	var item := q.next([SOLDIER], PackedFloat32Array([1]))
	assert_object(item[0]).is_same(GUNNER)
	assert_int(item[1]).is_equal(7)
	assert_int(q.next([SOLDIER], PackedFloat32Array([1]))[1]).is_equal(-1)  # 새로 = 가득
	q.on_killed()
	assert_int(q.killed).is_equal(1)


func test_ring_point_is_outside_the_view() -> void:
	var view := Rect2(-330, -587, 660, 1174)
	for k in 16:
		var p := SurvivalSpawn.ring_point(view, Vector2.from_angle(TAU * k / 16.0), 80.0)
		assert_bool(view.has_point(p)).is_false()
		assert_bool(view.grow(81.0).has_point(p)).is_true()


func test_too_far_is_beyond_one_screen() -> void:
	var view := Rect2(0, 0, 600, 1000)
	assert_bool(SurvivalSpawn.too_far(view, Vector2(1100, 500), 1.0)).is_false()
	assert_bool(SurvivalSpawn.too_far(view, Vector2(1300, 500), 1.0)).is_true()


func test_spawns_up_to_cap_and_counts_kills_from_the_queue() -> void:
	_rig(4)
	for i in 5:
		SurvivalSpawn.tick(sp, 1.0 / 60.0)
	assert_int(sp.alive_count()).is_equal(4)
	assert_int(sp.survival.spawned).is_equal(4)
	SurvivalSpawn.bench_cap = 6  # 측정 판 고정 상한
	SurvivalSpawn.tick(sp, 1.0 / 60.0)
	assert_int(sp.alive_count()).is_equal(6)
	var e: Enemy = null
	for c in sp.get_children():
		if c is Enemy:
			e = c
	e.health.kill()
	assert_int(sp.survival.killed).is_equal(1)


func test_far_grunt_goes_back_with_hp_not_as_kill() -> void:
	var d := _rig(1)
	SurvivalSpawn.tick(sp, 1.0 / 60.0)
	var e: Enemy = null
	for c in sp.get_children():
		if c is Enemy:
			e = c
	e.health.current = 3
	e.global_position = Vector2(5000, 0)
	SurvivalSpawn.recall_far(sp, sp.survival, Rect2(-330, -587, 660, 1174), d)
	assert_bool(e.is_queued_for_deletion()).is_true()
	assert_int(sp.survival.recalled).is_equal(1)
	assert_int(sp.survival.killed).is_equal(0)
	var item := sp.survival.next(sp.spawn_table, sp.spawn_weights)
	assert_int(item[1]).is_equal(3)


func test_setup_without_data_turns_it_off() -> void:
	_rig(4)
	SurvivalSpawn.setup(sp, null, 1)
	assert_object(sp.survival).is_null()
	assert_object(sp.survival_data).is_null()


func test_big_map_doubles_cells_small_maps_stay_16() -> void:
	assert_float(ReachField.cell_px(Rect2(0, 0, 2312, 2770))).is_equal(16.0)
	assert_float(ReachField.cell_px(Rect2(0, 0, 4600, 4600))).is_equal(32.0)


func test_every_current_stage_is_unchanged() -> void:
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres") or f == "survival_field.tres":
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st == null:
			continue
		assert_object(st.survival).override_failure_message(f).is_null()
		assert_object(st.floor_tile).override_failure_message(f).is_null()
		var poly := st.walk_area
		if poly.size() >= 3:
			var box := Rect2(poly[0], Vector2.ZERO)
			for v in poly:
				box = box.expand(v)
			assert_float(ReachField.cell_px(box)).override_failure_message(f).is_equal(16.0)


func test_survival_field_is_a_big_tiled_map() -> void:
	var st := load(FIELD) as StageTheme
	assert_object(st.survival).is_not_null()
	assert_object(st.floor_tile).is_not_null()
	assert_float(st.background_rect.size.x).is_equal(4800.0)
	assert_object(st.waves).is_null()
	assert_object(st.boss).is_null()
	assert_object(st.elite).is_null()
