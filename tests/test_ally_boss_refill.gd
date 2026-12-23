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


func test_button_on_boss_waits_for_the_banner() -> void:
	var b: AllyCallButton = auto_free(AllyCallButton.new())
	b.on_boss()  # 안 썼음: 아무 일 없음
	assert_float(b._refill_wait).is_less(0.0)
	b.rules.use()
	b.rules.boss_given = false
	b.on_boss()
	assert_float(b._refill_wait).is_equal(b.data.refill_delay)
	assert_bool(b.rules.ready()).is_true()
