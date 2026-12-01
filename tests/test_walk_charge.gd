extends GdUnitTestSuite
## 걸음 기운 (W1, WalkCharge·WalkChargeData·WalkChargeTail): 걸으면 차고, 서면 빠지고, 내닫는 동안은 그대로, 가득 찬 채 쓰면 센 한 방.

const DT := 1.0 / 60.0


func _data() -> WalkChargeData:
	var d := WalkChargeData.new()
	d.fill_time = 1.0
	d.stand_drain = 0.5
	return d


func _run(w: WalkCharge, secs: float, vel: Vector2, dashing := false) -> void:
	for i in roundi(secs / DT):
		w.tick(DT, vel, 380.0, dashing)


func test_default_data_is_on_and_user_values() -> void:
	var d := WalkChargeData.get_default()
	assert_bool(d.enabled).is_true()
	assert_float(d.fill_time).is_equal_approx(0.7, 0.001)  # 사용자 결정 2026-12-01 (1.0 → 0.7, 더 자주 씀)
	assert_float(d.damage_mult).is_equal_approx(2.0, 0.001)
	assert_float(d.cone_add_deg).is_equal_approx(80.0, 0.001)  # 사용자 결정 (+40 → +80, 둘레 적도 맞게)
	assert_float(d.stagger_time).is_equal_approx(0.4, 0.001)
	assert_bool(d.glow.r > 0.8 and d.glow.g < 0.35 and d.glow.b < 0.35).is_false()  # 붉은색 아님 (적 위험 전용)
	assert_bool(d.show_tail).is_false()  # 사용자 결정 2026-12-01 시험판 10 "그 원 지워, 방해돼" (바닥 표시 없음, 기운 셈은 그대로)


func test_walking_fills_in_fill_time_and_standing_drains() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 0.5, Vector2(380, 0))
	assert_float(w.k).is_equal_approx(0.5, 0.03)
	assert_bool(w.full()).is_false()
	_run(w, 0.6, Vector2(380, 0))
	assert_bool(w.full()).is_true()
	_run(w, 1.0, Vector2.ZERO)  # 서 있으면 초당 0.5 빠짐
	assert_float(w.k).is_equal_approx(0.5, 0.03)


func test_dashing_keeps_the_charge_and_spend_resets_it() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 1.2, Vector2(380, 0))
	_run(w, 0.3, Vector2.ZERO, true)  # 내닫는 동안 그대로
	assert_bool(w.full()).is_true()
	assert_float(w.spend()).is_equal_approx(2.0, 0.001)
	assert_float(w.k).is_equal(0.0)
	assert_float(w.spend()).is_equal(1.0)  # 안 찼으면 보통


func test_slow_drift_does_not_count_as_walking() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 2.0, Vector2(20, 0))  # 최고 속도의 10% 아래
	assert_float(w.k).is_equal(0.0)


func test_disabled_means_nothing() -> void:
	var d := _data()
	d.enabled = false
	var w := WalkCharge.new(d)
	_run(w, 2.0, Vector2(380, 0))
	assert_bool(w.full()).is_false()
	assert_float(w.spend()).is_equal(1.0)


func test_dash_auto_skill_owns_a_walk_charge_and_ground_fx_draws_the_tail() -> void:
	assert_object(DashAutoSkill.new().walk).is_not_null()
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	var fx := PlayerGroundFx.attach(self, p, null)
	var tails := fx.get_children().filter(func(n: Node) -> bool: return n is WalkChargeTail)
	assert_int(tails.size()).is_equal(1)
	fx.queue_free()


## 가득 찬 한 방의 휘청은 잡몹만 (우두머리는 자세·면역 규칙 그대로: Enemy.stun을 바로 부르지 않는다).
func test_charged_strike_staggers_trash_but_not_bosses() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/skills/dash_auto_skill.gd")
	assert_bool(src.contains("hit.stun(")).is_false()
	assert_bool(src.contains("EnemyHits.is_armored(e)")).is_true()  # 고른 적이 실제로 맞았을 때 그 적이 잡몹인지


## 처음 알려 주기 신호: 가득 찬 순간 한 번(다시 차면 또), 가득 찬 채 쓴 순간.
func test_signals_for_first_time_tip() -> void:
	var w := WalkCharge.new(_data())
	var got := {"filled": 0, "spent": 0}
	w.filled.connect(func() -> void: got["filled"] += 1)
	w.spent_full.connect(func() -> void: got["spent"] += 1)
	_run(w, 2.0, Vector2(380, 0))
	assert_int(got["filled"]).is_equal(1)  # 가득 찬 채 더 걸어도 한 번
	w.spend()
	assert_int(got["spent"]).is_equal(1)
	w.spend()  # 안 찼으면 신호 없음
	assert_int(got["spent"]).is_equal(1)
	_run(w, 1.1, Vector2(380, 0))
	assert_int(got["filled"]).is_equal(2)


func _soldier(at: Vector2) -> Enemy:
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(e)
	e.global_position = at
	return e


## 기운은 실제로 맞혔다는 알림 뒤에 쓴다 (Codex 10c0b185): 맞힌 수 0이면 그대로, 1 이상이면 비움.
## 휘청은 고른 적이 실제로 피해를 입었을 때만.
func test_charge_spent_only_after_confirmed_hits() -> void:
	var s := DashAutoSkill.new()
	s.walk = WalkCharge.new(_data())
	_run(s.walk, 1.2, Vector2(380, 0))
	var e := _soldier(Vector2(60, 0))
	s._charged = {"on": true, "target": e, "hp": e.health.current}
	s._on_cast(SkillCaster.Slot.DASH, 0)  # 못 맞힘 (면역 등)
	assert_bool(s.walk.full()).is_true()
	s._charged = {"on": true, "target": e, "hp": e.health.current}
	s._on_cast(SkillCaster.Slot.DASH, 3)  # 맞힌 수는 셌지만 고른 적 체력은 그대로 (무적·면역) → 쓰지 않음, 휘청 없음
	assert_bool(s.walk.full()).is_true()
	assert_bool(e.reaction.is_staggered()).is_false()
	s._charged = {"on": true, "target": e, "hp": e.health.current + 10}  # 고른 적이 실제로 피해를 입음
	s._on_cast(SkillCaster.Slot.DASH, 1)
	assert_float(s.walk.k).is_equal(0.0)  # 실제로 체력을 잃었으니 씀
	assert_bool(e.reaction.is_staggered()).is_true()
	s._charged = {"on": true, "target": e, "hp": 999}
	s._on_cast(SkillCaster.Slot.TAP, 3)  # 다른 기술 알림은 무시
	assert_bool(s._charged.is_empty()).is_false()


## 쓰러짐·구역 넘기에서 비운다 (꼬리도 사라짐).
func test_reset_on_death_and_zone_hop() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 1.2, Vector2(380, 0))
	w.reset()
	assert_float(w.k).is_equal(0.0)
	var src := FileAccess.get_file_as_string("res://scripts/world/zone_hop.gd")
	assert_bool(src.contains("caster.dash_auto.walk.reset()")).is_true()
	var dash := FileAccess.get_file_as_string("res://scripts/skills/dash_auto_skill.gd")
	assert_bool(dash.contains("walk.reset()")).is_true()
