extends GdUnitTestSuite
## 영웅 피가 처음 25% 아래로 떨어지면 도움이 한 번 더 찬다 (LowHpRefill, 12-21): 순수 규칙 + 신호(LowHpCue) 이어짐.
## 함께 싸우기: 쿨 중이면 바로 한 번, 이미 찼으면 그대로. 아군 지원: 이미 썼으면 그 판 한 번 더 (판마다 한 번), 아직이면 그대로.

const HEROES := ["res://data/heroes/yi_sun_sin.tres", "res://data/heroes/gwanggaeto.tres", "res://data/heroes/sejong.tres", "res://data/heroes/shin_saimdang.tres"]


func _summon() -> HomeSummonRules:
	var heroes: Array = []
	for p: String in HEROES:
		heroes.append(load(p))
	var r := HomeSummonRules.new()
	assert_bool(r.begin(heroes, heroes[0], &"manchuria_395")).is_true()  # 순신이 광개토 전장에 가면 광개토가 주인
	return r


func _ally(uses: int = 1) -> AllyCallRules:
	var d := AllyCallData.new()
	d.charge_time = 0.0
	d.uses = uses
	d.recharge_time = 30.0
	return AllyCallRules.new(d)


func test_summon_on_cooldown_is_filled_at_once() -> void:
	var s := _summon()
	while s.charges > 0:
		s.use()
	s.progress = 0.4
	assert_bool(s.can_use()).is_false()
	assert_bool(s.refill()).is_true()
	assert_bool(s.can_use()).is_true()
	assert_int(s.charges).is_equal(1)
	assert_float(s.progress).is_equal(0.0)


func test_summon_already_full_is_left_alone() -> void:
	var s := _summon()
	var before := s.charges
	assert_bool(s.refill()).is_false()
	assert_int(s.charges).is_equal(before)


func test_no_home_hero_no_refill() -> void:
	assert_bool(HomeSummonRules.new().refill()).is_false()


func test_ally_used_gets_one_more_once_per_run() -> void:
	var a := _ally()
	assert_bool(a.use()).is_true()
	assert_bool(a.ready()).is_false()
	assert_bool(a.refill()).is_true()
	assert_bool(a.ready()).is_true()  # 그 판 한 번 더
	assert_bool(a.use()).is_true()
	assert_bool(a.refill()).is_false()  # 덤은 판마다 한 번
	assert_bool(a.ready()).is_false()


func test_ally_unused_is_left_alone() -> void:
	var a := _ally()
	assert_bool(a.refill()).is_false()
	assert_bool(a.bonus_given).is_false()  # 덤은 아직 안 씀
	assert_bool(a.use()).is_true()
	assert_bool(a.refill()).is_true()  # 그 뒤 쓴 다음엔 받는다


func test_ally_with_recharge_uses_refills_the_spent_one() -> void:
	var a := _ally(2)
	assert_bool(a.use()).is_true()
	a.tick(30.0)  # 다시 참
	assert_bool(a.use()).is_true()
	assert_int(a.left()).is_equal(0)
	assert_bool(a.refill()).is_true()
	assert_int(a.left()).is_equal(1)
	assert_bool(a.ready()).is_true()


func test_apply_reports_what_changed_and_accepts_null() -> void:
	var s := _summon()
	while s.charges > 0:
		s.use()
	var a := _ally()
	a.use()
	var r := LowHpRefill.apply(s, a)
	assert_bool(r["summon"]).is_true()
	assert_bool(r["ally"]).is_true()
	var none := LowHpRefill.apply(null, null)
	assert_bool(none["summon"]).is_false()
	assert_bool(none["ally"]).is_false()


## 신호: LowHpCue가 판마다 처음 25% 아래에서만 한 번 → 덤도 한 번. 시뮬(Hud 없음)도 같은 LowHpCue로 같은 규칙.
func test_cue_signal_refills_once_per_run() -> void:
	var s := _summon()
	while s.charges > 0:
		s.use()
	var cue := LowHpCue.new()
	var n := [0]
	cue.low_hp_entered.connect(func() -> void:
		if LowHpRefill.apply(s, null)["summon"]:
			n[0] += 1)
	cue.tick(0.1, 0.9)
	assert_int(n[0]).is_equal(0)
	cue.tick(0.1, 0.2)  # 25% 아래로 처음
	assert_int(n[0]).is_equal(1)
	s.use()  # 다시 씀
	cue.tick(0.1, 0.9)
	cue.tick(0.1, 0.1)  # 또 떨어져도 신호는 판마다 한 번
	assert_int(n[0]).is_equal(1)
	assert_bool(s.can_use()).is_false()
