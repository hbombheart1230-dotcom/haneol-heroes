extends GdUnitTestSuite
## 깨는 물건·탕약은 걸을 수 있는 곳에만 (시험판 13 사용자 "2구역 왼쪽 위 꽃 아래에 탕약이 나왔는데 못 먹더라고"):
## 물건은 영웅의 walk_area 안에 놓고, 탕약은 안으로 당기고, 구역을 넘으면 밖에 남은 물건을 다시 놓는다.
## 네 무대 모든 구역에서 탕약이 영웅이 닿는 자리(걸을 수 있는 곳에서 줍는 거리 안)에만 생기는지도 본다.

const STAGES := ["res://data/stages/hansan_1592.tres", "res://data/stages/manchuria_395.tres",
	"res://data/stages/gyeongbokgung_1433.tres", "res://data/stages/chochungdo.tres"]

var player: Player
var field: BreakableField


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	field = auto_free(BreakableField.new())
	field.player = player
	add_child(field)
	field.set_physics_process(false)


func _data() -> BreakableData:
	var d := BreakableData.new()
	d.drop_chance = 1.0
	return d


## 걸을 수 있는 곳에서 이 자리까지 가장 가까운 거리 (안이면 0).
func _gap(poly: PackedVector2Array, p: Vector2) -> float:
	return 0.0 if WalkArea.contains(poly, p) else WalkArea.clamp_point(poly, p).distance_to(p)


func test_jars_and_potions_stay_walkable() -> void:
	player.walk_area = PackedVector2Array([Vector2(-300, -300), Vector2(300, -300), Vector2(300, 300), Vector2(-300, 300)])
	field.setup(_data(), Rect2(-900, -900, 1800, 1800), 5)
	for p in field.jars:
		assert_bool(WalkArea.contains(player.walk_area, p)).override_failure_message(str(p)).is_true()
	field.jars.append(Vector2(-700, -700))  # 가장자리 밖에 걸친 물건 (옛 판, 다른 구역에서 남은 것)
	field.break_at(field.jars.size() - 1)
	var pos: Vector2 = field.potions[-1].pos
	assert_float(_gap(player.walk_area, pos)).is_less(field.data.pickup_radius)


func test_refit_after_zone_change() -> void:
	player.walk_area = PackedVector2Array([Vector2(-900, -900), Vector2(900, -900), Vector2(900, 900), Vector2(-900, 900)])
	field.setup(_data(), Rect2(-900, -900, 1800, 1800), 9)
	field.potions.append({"pos": Vector2(800, 800), "age": 0.0})
	player.walk_area = PackedVector2Array([Vector2(-200, -200), Vector2(200, -200), Vector2(200, 200), Vector2(-200, 200)])
	var n := field.jars.size()
	field.refit()
	assert_int(field.jars.size()).is_equal(n)
	for p in field.jars:
		assert_bool(WalkArea.contains(player.walk_area, p)).override_failure_message(str(p)).is_true()
	assert_float(_gap(player.walk_area, field.potions[0].pos)).is_less(field.data.pickup_radius)


## 실제 무대 데이터: 구역마다 (구역 walk_area, 없으면 무대 것) 물건을 놓고 모두 깨도 탕약은 줍는 거리 안.
func test_all_stage_zones_drop_reachable() -> void:
	for path in STAGES:
		var st := load(path) as StageTheme
		if st.breakable == null:
			continue
		var d := st.breakable.duplicate() as BreakableData
		d.drop_chance = 1.0
		player.walk_area = st.walk_area
		field.setup(d, st.background_rect.grow(-maxf(st.prop_inset, 160.0)), st.seed)
		var zones: Array = st.zones if not st.zones.is_empty() else [null]
		for zi in zones.size():
			var z: ZoneData = zones[zi]
			player.walk_area = z.walk_area if z and z.walk_area.size() >= 3 else st.walk_area
			field.refit()
			for i in 3:  # 다시 생기는 물건도 (같은 놓기 규칙)
				field.respawns.append(0.0)
			field.tick(0.01)
			while not field.jars.is_empty():
				field.break_at(0)
			for pt in field.potions:
				assert_float(_gap(player.walk_area, pt.pos)).override_failure_message("%s 구역 %d 탕약 %s" % [path, zi, pt.pos]) \
					.is_less(d.pickup_radius)
			field.potions.clear()
			field.setup(d, st.background_rect.grow(-maxf(st.prop_inset, 160.0)), st.seed + zi + 1)


## 막는 것(Obstacles 원) 안의 물건: 구역을 넘으면 다시 놓고, 거기서 떨어진 탕약은 원 밖으로.
func test_obstacles_push_out() -> void:
	var ob: Obstacles = auto_free(Obstacles.new())
	add_child(ob)
	ob.build(PackedVector3Array([Vector3(0, 0, 150)]))
	field.obstacles = ob
	player.walk_area = PackedVector2Array([Vector2(-600, -600), Vector2(600, -600), Vector2(600, 600), Vector2(-600, 600)])
	field.setup(_data(), Rect2(-600, -600, 1200, 1200), 4)
	field.jars.append(Vector2(30, 40))  # 원 안 (새 구역에서 막는 것이 된 자리)
	field.break_at(field.jars.size() - 1)
	assert_bool(ob.blocks(field.potions[-1].pos)).is_false()
	field.jars.append(Vector2(-20, 10))
	field.refit()
	for p in field.jars:
		assert_bool(ob.blocks(p, field.data.radius)).override_failure_message(str(p)).is_false()
