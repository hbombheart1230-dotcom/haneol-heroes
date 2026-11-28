extends GdUnitTestSuite
## 난간에서 이어 내닫기 (Codex 0.4.3 지적, zone_hop.gd): 첫 내닫기가 끊기며 내는 dash_ended에서 뛰지 않고,
## 둘째 내닫기가 진짜 끝날 때 뛴다 (내닫는 중에 뛰면 착지 뒤 남은 내닫기가 새 배에서 이어진다).

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0


class FakeMain extends Node:
	var player: Player


func after_test() -> void:
	BossSim.reset_globals()


func _rig() -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	add_child(p)
	p.set_physics_process(false)
	var m: FakeMain = auto_free(FakeMain.new())
	m.player = p
	var z: ZoneHop = auto_free(ZoneHop.new())  # 트리 밖: _ready·물리 없이 신호만 잇는다
	z.main = m
	z.state = ZoneHop.State.AWAIT
	p.dash_ended.connect(z._on_dash_ended)
	return [p, z]


func test_chained_dash_holds_the_hop_until_the_last_dash_ends() -> void:
	var r := _rig()
	var p: Player = r[0]
	var z: ZoneHop = r[1]
	assert_bool(p.request_dash(Vector2.UP)).is_true()
	z._wants_hop = true  # 난간 쪽 내닫기 (is_hop_dash는 ZonePlan 시험 몫)
	assert_bool(p.request_dash(Vector2.UP)).is_true()  # 내닫는 중 다시 = 이어 내닫기: 첫 내닫기의 dash_ended
	await get_tree().process_frame
	assert_bool(p.is_dashing()).is_true()
	assert_bool(z._wants_hop).is_true()  # 아직 들고 있다
	for i in 30:
		p.compute_velocity(DT)
		if not p.is_dashing():
			break
	assert_bool(p.is_dashing()).is_false()
	await get_tree().process_frame
	assert_bool(z._wants_hop).is_false()  # 마지막 dash_ended 뒤 뛰기로 넘어감 (빈 계획이라 _hop은 그냥 돌아온다)


func test_single_dash_hops_after_it_ends() -> void:
	var r := _rig()
	var p: Player = r[0]
	var z: ZoneHop = r[1]
	p.request_dash(Vector2.UP)
	z._wants_hop = true
	for i in 30:
		p.compute_velocity(DT)
		if not p.is_dashing():
			break
	await get_tree().process_frame
	assert_bool(z._wants_hop).is_false()
