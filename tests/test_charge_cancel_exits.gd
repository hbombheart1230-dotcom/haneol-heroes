extends GdUnitTestSuite
## 터치 취소 기다림(사용자 결정 11-30)이 판 흐름에서 버려지는 곳: 구역 넘기(ZoneHop._hop)·경지 오름 고르기(SealChoice.open).
## 틀은 charge_cancel_rig.gd (test_charge_aim_cancel.gd에서 나눔).

const Rig := preload("res://tests/charge_cancel_rig.gd")
const HEROES := Rig.HEROES
const DT := Rig.DT
const AT := Rig.AT

var r: Rig


func before_test() -> void:
	r = Rig.new()
	add_child(r)


func after_test() -> void:
	if is_instance_valid(r):
		r.free()


func _hold_to_charge() -> void:
	assert_bool(r.hold_to_charge()).is_true()


class _HopState extends RefCounted:
	func is_playing() -> bool:
		return true


class _HopMain extends Node:  # ZoneHop이 읽는 main 칸만 (Codex 9707a5d5: _hop·노드 찾기·멈춤 순서를 실제로 거치게)
	var player: Player
	var state := _HopState.new()
	var hud: Node = null
	var spawner: EnemySpawner = null
	var run_config: RunConfig = null

	func is_choosing() -> bool:
		return false


## 구역 넘기(ZoneHop._hop)는 main의 TouchController를 찾아 기다리던 발동을 버린 뒤 조작을 멈춘다: 녹은 뒤 새 구역에서 나가지 않는다.
func test_zone_hop_drops_the_pending_release() -> void:
	for id in HEROES:
		r.setup(id)
		var m: _HopMain = auto_free(_HopMain.new())
		m.player = r.player
		add_child(m)
		r.ctrl.name = "TouchController"
		m.add_child(r.ctrl)
		var z := ZoneHop.new()
		z.main = m
		m.add_child(z)  # _ready: 안내 그림(view)
		z.set_physics_process(false)
		var zones: Array[ZoneData] = [ZoneData.new(), ZoneData.new()]
		z.plan = ZonePlan.new(zones)
		z.state = ZoneHop.State.AWAIT
		_hold_to_charge()
		r.cancel_touch(AT)
		assert_float(r.ctrl._cancel_wait).is_greater(0.0)  # 기다리는 중
		z._hop()
		assert_int(z.state).is_equal(ZoneHop.State.HOP)
		assert_int(r.ctrl.process_mode).is_equal(Node.PROCESS_MODE_DISABLED)  # 멈춤까지 갔다
		if z._tween:
			z._tween.kill()  # 뛰기 연출(구역 바꾸기)은 이 시험 밖
		r.ctrl.process_mode = Node.PROCESS_MODE_INHERIT  # 녹은 뒤처럼
		for i in 20:
			r.frame(null)
		assert_array(r.casts).override_failure_message(id).is_empty()
		assert_bool(r.caster.is_gesture_charging()).is_false()
		r.player.set_physics_process(false)
		m.remove_child(r.ctrl)
		m.remove_child(z)
		z.free()


## 경지 오름 고르기가 열리면 기다리던 발동을 버린다: 고른 뒤 늦게 나가지 않는다.
## SealChoice.open()을 실제로 불러: 장면의 TouchController를 찾아 기다림을 버린 뒤 멈춘다. 닫고 나서도 나가지 않는다.
func test_seal_choice_open_drops_the_pending_release() -> void:
	for id in HEROES:
		r.setup(id)
		_hold_to_charge()
		r.cancel_touch(AT)
		assert_float(r.ctrl._cancel_wait).is_greater(0.0)  # 기다리는 중
		add_child(r.ctrl)  # 장면 안 (TouchController.GROUP)
		var sc: SealChoice = auto_free(SealChoice.new())
		add_child(sc)
		var u := UpgradeDef.new()
		u.id = &"a"
		var ups: Array[UpgradeDef] = [u]
		sc.open(ups, Vector2.ZERO, false, {})
		assert_bool(get_tree().paused).is_true()
		assert_float(r.ctrl._cancel_wait).is_less(0.0)
		sc.close()
		assert_bool(get_tree().paused).is_false()
		for i in 20:
			r.frame(null)
		assert_array(r.casts).override_failure_message(id).is_empty()
		assert_bool(r.caster.is_gesture_charging()).is_false()
		remove_child(r.ctrl)
		remove_child(sc)


## 컨트롤러가 둘이어도 (장면 바뀜·다시 읽기 겹침) 기다리던 쪽이 어느 것이든 open()이 모두 비운다.
func test_seal_choice_open_drops_every_controller() -> void:
	r.setup("gwanggaeto")
	var old: TouchController = auto_free(TouchController.new())  # 먼저 들어온 낡은 쪽 (기다림 없음)
	add_child(old)
	_hold_to_charge()
	r.cancel_touch(AT)
	add_child(r.ctrl)  # 살아 있는 쪽이 나중 = get_first_node_in_group이면 놓친다
	var sc: SealChoice = auto_free(SealChoice.new())
	add_child(sc)
	var u := UpgradeDef.new()
	u.id = &"a"
	var ups: Array[UpgradeDef] = [u]
	sc.open(ups, Vector2.ZERO, false, {})
	assert_float(r.ctrl._cancel_wait).is_less(0.0)
	sc.close()
	for i in 20:
		r.frame(null)
	assert_array(r.casts).is_empty()
	remove_child(old)
	remove_child(r.ctrl)
	remove_child(sc)
