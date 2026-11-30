extends GdUnitTestSuite
## 구역 넘는 자리 문 (ZoneGate·ZoneGateData, 0.4.4 시험판 6 "만주 문 안 부수고 그냥 뛰어 넘어감"):
## 넘는 자리마다 성한 문, 뛰어오르는 순간 가까운 문만 부서진 그림, 그림·다음 구역이 없으면 아무것도 안 세움.


func _tex(w: int, h: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(w, h, false, Image.FORMAT_RGBA8))


func _zone(exits: PackedVector2Array) -> ZoneData:
	var z := ZoneData.new()
	z.exits = exits
	z.exit_dir = Vector2.UP
	return z


func _data(broken: bool) -> ZoneGateData:
	var d := ZoneGateData.new()
	d.intact = _tex(100, 200)
	d.broken = _tex(120, 100) if broken else null
	d.height = 220.0
	d.ahead = 60.0
	d.reach = 420.0
	return d


func _layer() -> ZoneGate:
	var root := auto_free(Node2D.new()) as Node2D
	add_child(root)
	return ZoneGate.layer(root)


func test_gates_stand_at_each_exit_and_only_the_near_one_breaks() -> void:
	var g := _layer()
	var d := _data(true)
	g.show_for(_zone(PackedVector2Array([Vector2(0, -1000), Vector2(800, -1000)])), d, true)
	assert_int(g.gates.size()).is_equal(2)
	assert_vector(g.gates[0].position).is_equal(Vector2(0, -1060))  # 넘는 자리에서 넘어갈 쪽으로 ahead
	assert_float(g.gates[0].scale.y * d.intact.get_height()).is_equal_approx(220.0, 0.01)  # 화면 높이
	assert_vector(g.gates[0].offset).is_equal(Vector2(-50, -200))  # 발이 아래 가운데
	var hit := g.smash(Vector2(10, -990), Vector2.UP)
	assert_object(hit).is_same(g.gates[0])
	assert_object(g.gates[0].texture).is_same(d.broken)
	assert_object(g.gates[1].texture).is_same(d.intact)  # 다른 넘는 자리 문은 그대로
	assert_object(g.smash(Vector2(10, -990), Vector2.UP)).is_null()  # 이미 부서짐
	assert_object(g.smash(Vector2(400, 2000), Vector2.UP)).is_null()  # reach 밖


func test_no_broken_picture_hides_the_gate() -> void:
	var g := _layer()
	g.show_for(_zone(PackedVector2Array([Vector2.ZERO])), _data(false), true)
	g.smash(Vector2.ZERO, Vector2.UP)
	assert_bool(g.gates[0].visible).is_false()


func test_nothing_stands_without_pictures_or_next_zone() -> void:
	var g := _layer()
	var z := _zone(PackedVector2Array([Vector2.ZERO]))
	g.show_for(z, _data(true), false)  # 마지막 구역 (다음 없음)
	assert_int(g.gates.size()).is_equal(0)
	g.show_for(z, null, true)
	assert_int(g.gates.size()).is_equal(0)
	g.show_for(z, ZoneGateData.new(), true)  # 그림 받기 전 (만주 지금)
	assert_int(g.gates.size()).is_equal(0)
	assert_object(g.smash(Vector2.ZERO, Vector2.UP)).is_null()
	assert_object(ZoneGate.layer(g.get_parent())).is_same(g)  # 층은 하나


func test_manchuria_has_the_gate_slot() -> void:
	var feel := (load("res://data/stages/manchuria_395.tres") as StageTheme).zone_hop
	assert_object(feel.gate).is_not_null()
	assert_float(feel.gate.reach).is_greater(feel.gate.ahead)  # 넘는 자리에서 뛰면 그 문에 닿는다
	for id: String in ["hansan_1592", "gyeongbokgung_1433", "chochungdo"]:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_object(st.zone_hop.gate if st.zone_hop else null).override_failure_message(id).is_null()  # 다른 전장 그대로
