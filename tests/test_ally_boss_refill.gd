extends GdUnitTestSuite
## 아군 장면 부르기: 대장이 나타날 때 이미 썼으면 다시 찬다 (판마다 한 번), 안 썼으면 하나만 — 쌓이지 않는다. 25% 덤과 섞여도 넘치지 않는다.


func _rules(uses: int = 1) -> AllyCallRules:
	var d := AllyCallData.new()
	d.charge_time = 0.0
	d.uses = uses
	d.recharge_time = 30.0
	return AllyCallRules.new(d)


func test_used_before_boss_comes_back_once() -> void:
	var r := _rules()
	assert_bool(r.use()).is_true()
	assert_bool(r.spent()).is_true()
	assert_bool(r.boss_refill()).is_true()
	assert_bool(r.ready()).is_true()
	assert_int(r.left()).is_equal(1)
	assert_bool(r.use()).is_true()
	assert_bool(r.boss_refill()).is_false()  # 판마다 한 번
	assert_bool(r.spent()).is_true()


func test_unused_stays_one_and_does_not_stack() -> void:
	var r := _rules()
	assert_bool(r.boss_refill()).is_false()
	assert_int(r.left()).is_equal(1)
	assert_bool(r.use()).is_true()
	assert_bool(r.use()).is_false()  # 둘이 쌓이지 않는다
	assert_bool(r.boss_refill()).is_false()  # 이미 지나간 등장


func test_boss_refill_then_low_hp_never_overflows() -> void:
	var r := _rules()
	r.use()
	assert_bool(r.boss_refill()).is_true()
	assert_bool(r.refill()).is_false()  # 아직 안 썼으니 덤은 그대로 (하나만)
	assert_int(r.left()).is_equal(1)
	r.use()
	assert_bool(r.refill()).is_true()  # 대장에게 쓴 뒤 25% 덤은 따로 한 번
	assert_int(r.left()).is_equal(1)
	assert_bool(r.refill()).is_false()


func test_low_hp_first_then_boss_does_not_stack() -> void:
	var r := _rules()
	r.use()
	assert_bool(r.refill()).is_true()
	assert_int(r.left()).is_equal(1)
	assert_bool(r.boss_refill()).is_false()  # 이미 찬 하나가 있다
	assert_int(r.left()).is_equal(1)


## 진짜 단추를 판 트리에 달고 대장 등장 신호(spawner.boss_spawned)로 확인: 기다림은 숨어 있는 동안에도 흐르고, 알림은 다시 보일 때 한 번, 다 쓴 흐린 단추는 누름을 먹지 않는다.
class FakeState:
	extends RefCounted

	func is_playing() -> bool:
		return true


class FakeMain:
	extends Node
	var spawner: EnemySpawner
	var hud := Control.new()
	var waiting_pick := false
	var state := FakeState.new()
	var tutorial_director: Variant = null


func _button(uses: int = 1) -> Array:
	var hz := StageHazards.new()
	add_child(hz)
	hz.setup([load("res://data/stages/setpieces/hansan_crane_wing.tres")] as Array[StageHazardData])
	var m: FakeMain = auto_free(FakeMain.new())
	m.spawner = auto_free(EnemySpawner.new())
	add_child(m)
	m.add_child(m.hud)
	var b := AllyCallButton.new()
	b.main = m
	b.data = _rules(uses).data
	b.rules = AllyCallRules.new(b.data)
	AllyCallButton.live += 1
	m.hud.add_child(b)
	return [b, m, hz]


func test_signal_refill_waits_while_hidden_and_announces_once_when_back() -> void:
	var r := _button()
	var b: AllyCallButton = r[0]
	var m: FakeMain = r[1]
	b.rules.use()
	m.spawner.boss_spawned.emit(null)  # 진짜 신호
	assert_bool(b.rules.ready()).is_true()
	assert_float(b._refill_wait).is_equal(b.data.refill_delay)
	m.waiting_pick = true  # 패 고르기로 숨어 있는 동안에도 기다림은 흐른다
	for i in int(b.data.refill_delay / 0.1) + 5:
		b._physics_process(0.1)
	assert_float(b._refill_wait).is_equal(0.0)
	assert_int(b.announces).is_equal(0)  # 안 보이니 알리지 않음
	m.waiting_pick = false
	b._physics_process(0.1)
	assert_int(b.announces).is_equal(1)
	assert_float(b._flash).is_greater(0.0)
	assert_bool(b._refill_line).is_true()
	b._physics_process(0.1)
	assert_int(b.announces).is_equal(1)  # 한 번만
	r[2].free()
	AllyCallButton.live -= 1


func test_used_again_before_the_line_shows_announces_nothing() -> void:
	var r := _button()
	var b: AllyCallButton = r[0]
	b.rules.use()
	b.on_boss()
	assert_bool(b.rules.use()).is_true()  # 줄이 뜨기 전에 또 썼다
	b._refill_wait = 0.0
	b._physics_process(0.1)
	assert_int(b.announces).is_equal(0)
	assert_float(b._refill_wait).is_less(0.0)  # 기다림도 정리됨
	r[2].free()
	AllyCallButton.live -= 1


func test_spent_dim_button_does_not_eat_the_press() -> void:
	var r := _button()
	var b: AllyCallButton = r[0]
	assert_bool(b.handle_touch(1, b.center(), true, 1.0)).is_true()  # 찬 단추는 누름을 받는다
	b.handle_touch(1, b.center(), false, 1.1)  # 쓴다
	assert_bool(b.rules.spent()).is_true()
	assert_bool(b.shown()).is_true()  # 사라지지 않고
	assert_bool(b.handle_touch(2, b.center(), true, 2.0)).is_false()  # 흐린 단추는 누름을 안 먹는다
	r[2].free()
	AllyCallButton.live -= 1
