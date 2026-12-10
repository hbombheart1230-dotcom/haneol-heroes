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


## 만주 목책 문 · 경복궁 금빛 결계 · 초충도 거미줄 장막 (사용자 0.4.4 결정): 성한·부서진 그림이 같은 크기 (바꿀 때 발이 안 튐).
## 한산은 목책 부수기가 연출에 이미 있어 문 없음.
func test_three_stages_have_their_gate_pictures() -> void:
	for id: String in ["manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var g := (load("res://data/stages/%s.tres" % id) as StageTheme).zone_hop.gate
		assert_object(g).override_failure_message(id).is_not_null()
		assert_object(g.intact).override_failure_message(id).is_not_null()
		assert_object(g.broken).override_failure_message(id).is_not_null()
		assert_vector(Vector2(g.broken.get_size())).override_failure_message(id).is_equal(Vector2(g.intact.get_size()))
		assert_float(g.reach).is_greater(g.ahead)  # 넘는 자리에서 뛰면 그 문에 닿는다
	var hansan := (load("res://data/stages/hansan_1592.tres") as StageTheme).zone_hop
	assert_object(hansan.gate if hansan else null).is_null()


class _HopState extends RefCounted:
	func is_playing() -> bool:
		return true


class _HopMain extends Node:  # ZoneHop이 읽는 main 칸만 (test_charge_cancel_exits와 같은 틀)
	var player: Player
	var state := _HopState.new()
	var hud: Node = null
	var spawner: EnemySpawner = null
	var run_config: RunConfig = null

	func is_choosing() -> bool:
		return false


## Codex e0214537: 영웅이 이미 넘는 자리에 서 있으면 (도움닫기 0) 그 자리에서 뛴다 — 그때도 문이 부서져야 한다 (실제 ZoneHop._hop).
func test_hop_from_the_rail_spot_still_breaks_the_gate() -> void:
	var m: _HopMain = auto_free(_HopMain.new())
	add_child(m)
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/gwanggaeto.tres")
	m.add_child(p)
	p.set_physics_process(false)
	m.player = p
	var z := ZoneHop.new()
	z.main = m
	m.add_child(z)
	z.set_physics_process(false)
	var rail := Vector2(0, -900)
	p.global_position = rail  # 난간 자리에 서 있음 → run 0
	var zones: Array[ZoneData] = [_zone(PackedVector2Array([rail])), _zone(PackedVector2Array([Vector2(0, -900)]))]
	z.plan = ZonePlan.new(zones)
	var feel := (load("res://data/stages/zones/manchuria_hop_feel.tres") as ZoneHopFeel).duplicate() as ZoneHopFeel
	feel.gate = _data(true)
	z.feel = feel
	var root := auto_free(Node2D.new()) as Node2D
	add_child(root)
	z.gate = ZoneGate.layer(root)
	z.gate.show_for(z.plan.zone(), feel.gate, true)
	assert_object(z.gate.gates[0].texture).is_same(feel.gate.intact)
	z.state = ZoneHop.State.AWAIT
	z._hop()
	for i in 60:  # 뛰는 순간(도움닫기 0 → 첫 걸음)까지: 무거운 기계에선 첫 프레임 몇 개가 0초에 가깝다
		await get_tree().process_frame
		if z._tween == null or z._tween.get_total_elapsed_time() > 0.05:
			break
	var got := z.gate.gates[0].texture
	if z._tween:
		z._tween.kill()  # 구역 바꾸기 이후는 이 시험 밖 (단언 전에 멈춰 실패해도 남은 연출이 다음 시험에 새지 않게)
	z._freeze_input(false)
	assert_object(got).is_same(feel.gate.broken)



## 시험판 10 "지도 넘어가면 …": 넘는 동안 TouchController가 꺼져 손 떼기를 못 받는다 → 뛰기 전에 진행 중인 터치를 잊어야
## 착지 뒤 '눌린 손가락'이 남아 영웅이 혼자 걷지 않는다 (실제 ZoneHop._hop).
func test_hop_forgets_the_held_finger() -> void:
	var m: _HopMain = auto_free(_HopMain.new())
	add_child(m)
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	m.add_child(p)
	p.set_physics_process(false)
	m.player = p
	var tc := TouchController.new()
	tc.name = "TouchController"
	tc.player = p
	m.add_child(tc)
	var z := ZoneHop.new()
	z.main = m
	m.add_child(z)
	z.set_physics_process(false)
	var rail := Vector2(0, -900)
	p.global_position = rail
	var zones: Array[ZoneData] = [_zone(PackedVector2Array([rail])), _zone(PackedVector2Array([Vector2(0, -900)]))]
	z.plan = ZonePlan.new(zones)
	z.feel = (load("res://data/stages/zones/manchuria_hop_feel.tres") as ZoneHopFeel).duplicate() as ZoneHopFeel
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = Vector2(360, 900)
	down.pressed = true
	assert_bool(tc.handle_event(down, 1.0)).is_true()
	assert_int(tc.touch_input.get_move_index()).is_equal(0)  # 손가락이 눌린 채로 뛴다
	z.state = ZoneHop.State.AWAIT
	z._hop()
	var held := tc.touch_input.get_move_index()
	if z._tween:
		z._tween.kill()
	z._freeze_input(false)
	assert_int(held).override_failure_message("넘기 시작에 눌린 손가락을 잊어야 한다").is_equal(-1)
