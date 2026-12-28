extends GdUnitTestSuite
## 상황 반응형 단일 스킬 버튼 (이순신 기술 데이터 사용): 입력 상태 머신, 해룡참(tap)·파도격(dash)·해일검기(charge), 버튼 라우팅.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
## 예전 해일 물결 (12-08 칼바람 뒤로는 원정 도움 순신만). 물결 규칙 시험은 이것으로, 칼바람은 test_blade_storm.
const WAVE := preload("res://data/heroes/yi_sun_sin_haeil_wave.tres")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var enemies: Array = []


func before_test() -> void:
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.global_position = Vector2.ZERO
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = _old_rule_kit(HERO.kit)  # 예전 "내닫고 떼기" 규칙 (dash_auto 끔). 새 규칙은 test_dash_auto_skill
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.enemy_source = func() -> Array: return enemies
	add_child(caster)
	caster.set_physics_process(false)


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


# --- SkillInput ---

func test_input_tap() -> void:
	var si := SkillInput.new()
	si.press(3, 0.0)
	assert_dict(si.release(3, 0.1)).is_equal({"kind": "tap", "charge": 0.0})
	assert_bool(si.is_down()).is_false()


func test_input_hold_becomes_charge_with_ratio() -> void:
	var si := SkillInput.new()
	si.press(1, 0.0)
	assert_bool(si.update(si.hold_threshold + 0.01)).is_true()
	assert_float(si.charge_ratio(si.hold_threshold + si.full_charge_time * 0.5)).is_equal_approx(0.5, 0.001)
	var r := si.release(1, si.hold_threshold + si.full_charge_time * 3)
	assert_str(r["kind"]).is_equal("charge")
	assert_float(r["charge"]).is_equal(1.0)


func test_input_other_finger_release_ignored() -> void:
	var si := SkillInput.new()
	si.press(1, 0.0)
	assert_str(si.release(2, 0.1)["kind"]).is_equal("none")
	assert_bool(si.is_down()).is_true()
	assert_bool(si.press(2, 0.1)).is_false()


func test_input_consumed_press_releases_nothing() -> void:
	var si := SkillInput.new()
	si.press(0, 0.0)
	si.consume()
	assert_str(si.release(0, 1.0)["kind"]).is_equal("none")


# --- 해룡참 ---

func test_tap_casts_haeryong_damage_and_knockback_in_radius() -> void:
	var near := _enemy_at(Vector2(100, 0))
	var far := _enemy_at(Vector2(400, 0))
	caster.on_press(0, 0.0)
	assert_int(caster.on_release(0, 0.1)).is_equal(SkillCaster.Slot.TAP)
	caster.tick(0.3, 0.4)  # 해룡 붓이 한 바퀴 휘감는 동안 차례로 베인다 (SweepRun)
	assert_int(near.health.current).is_equal(near.health.max - caster.kit.tap.damage)
	assert_float(near.knockback.x + (near.launch._dir.x if near.launch.active() else 0.0)).is_greater(0.0)  # 바깥으로 (크게 날리기)
	assert_int(far.health.current).is_equal(far.health.max)


func test_haeryong_cooldown_4s() -> void:
	var e := _enemy_at(Vector2(50, 0))
	e.health.max = 1000
	e.health.current = 1000
	caster.on_press(0, 0.0)
	caster.on_release(0, 0.05)
	caster.on_press(0, 0.1)
	assert_int(caster.on_release(0, 0.15)).is_equal(SkillCaster.Slot.NONE)
	caster.tick(caster.kit.tap.cooldown, 4.5)
	caster.on_press(0, 4.5)
	assert_int(caster.on_release(0, 4.55)).is_equal(SkillCaster.Slot.TAP)
	caster.tick(0.3, 4.9)
	assert_int(e.health.current).is_equal(1000 - 2 * caster.kit.tap.damage)


# --- 파도격 ---

func test_press_during_dash_casts_pado_multi_hit_along_path() -> void:
	var on_path := _enemy_at(Vector2(200, 10))
	var off_path := _enemy_at(Vector2(0, 200))
	on_path.health.max = 1000
	on_path.health.current = 1000
	player.request_dash(Vector2.RIGHT)
	var casts: Array = []
	caster.skill_cast.connect(func(s: SkillCaster.Slot, hits: int) -> void: casts.append([s, hits]))
	caster.on_press(0, 0.0)
	for i in 30:
		caster.tick(DT, 0.0 + DT * i)
	assert_int(on_path.health.current).is_equal(1000 - caster.kit.dash.hit_count * caster.kit.dash.damage_per_hit)
	assert_int(off_path.health.current).is_equal(off_path.health.max)
	assert_array(casts).is_equal([[SkillCaster.Slot.DASH, caster.kit.dash.hit_count]])
	# 같은 누름은 손을 떼도 해룡참을 추가로 쓰지 않는다
	assert_int(caster.on_release(0, 0.6)).is_equal(SkillCaster.Slot.NONE)


func test_press_right_after_dash_still_pado() -> void:
	player.request_dash(Vector2.UP)
	for i in 12:  # 대시(0.16초) 종료 후 약 0.04초
		player.compute_velocity(DT)
	assert_bool(player.is_dashing()).is_false()
	assert_int(caster.preview_slot()).is_equal(SkillCaster.Slot.DASH)
	for i in 20:  # 대시 종료 후 약 0.37초: 아직 연계 시간(0.45초) 안
		player.compute_velocity(DT)
	assert_int(caster.preview_slot()).is_equal(SkillCaster.Slot.DASH)
	for i in 10:  # 약 0.54초: 연계 시간 지나면 해룡참
		player.compute_velocity(DT)
	assert_int(caster.preview_slot()).is_equal(SkillCaster.Slot.TAP)


func test_button_first_then_dash_before_release_is_pado() -> void:
	# 버튼을 먼저 누르고(탭 판정 전) 플릭 대시 → 다음 틱에 파도격
	var e := _enemy_at(Vector2(150, 0))
	caster.on_press(0, 0.0)
	caster.tick(DT, DT)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_true()
	player.request_dash(Vector2.RIGHT)
	caster.tick(DT, DT * 2)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_false()
	assert_int(e.health.current).is_less(e.health.max)
	assert_int(caster.on_release(0, 0.1)).is_equal(SkillCaster.Slot.NONE)
	assert_bool(caster.is_ready(SkillCaster.Slot.TAP)).is_true()


func test_tap_released_after_dash_started_is_pado() -> void:
	# 같은 프레임 안에 누름 → 대시 → 뗌 (틱 없이)
	caster.on_press(0, 0.0)
	player.request_dash(Vector2.RIGHT)
	assert_int(caster.on_release(0, 0.05)).is_equal(SkillCaster.Slot.DASH)
	assert_bool(caster.is_ready(SkillCaster.Slot.TAP)).is_true()


func test_holding_into_charge_then_dash_stays_charge() -> void:
	# 충전 의도(임계 이후)였다면 대시해도 파도격으로 바꾸지 않는다
	caster.on_press(0, 0.0)
	caster.tick(0.3, 0.3)
	assert_int(caster.input.state).is_equal(SkillInput.State.CHARGING)
	player.request_dash(Vector2.RIGHT)
	caster.tick(DT, 0.3 + DT)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_true()
	assert_int(caster.input.state).is_equal(SkillInput.State.CHARGING)
	caster.cancel_input()


func test_pado_on_cooldown_falls_back_to_normal_press() -> void:
	player.request_dash(Vector2.RIGHT)
	caster.on_press(0, 0.0)
	caster.on_release(0, 0.05)
	player.compute_velocity(DT)
	assert_int(caster.preview_slot()).is_equal(SkillCaster.Slot.TAP)
	caster.on_press(1, 0.1)
	assert_int(caster.on_release(1, 0.15)).is_equal(SkillCaster.Slot.TAP)


# --- 해일검기 ---

## 칼바람 (12-08): 꾹 눌러 다 모았다 떼면 부채 안 적이 칼질 끝에 다 모은 피해 (칸·단계 피해 배율 포함, SkillFlow 경로).
func test_hold_release_fires_blade_storm() -> void:
	_blade_storm_full(false)


## 대장급은 졸병 몫(crowd_k)을 받지 않는다: 다 모은 피해 그대로.
func test_blade_storm_full_charge_on_a_commander() -> void:
	_blade_storm_full(true)


func _blade_storm_full(commander: bool) -> void:
	var e := _enemy_at(Vector2(0, -150))
	if commander:
		e.data = e.data.duplicate()
		e.data.is_boss = true
	e.health.max = 99999
	e.health.current = 99999
	player.facing = Vector2.UP
	caster.on_press(0, 0.0)
	var t := caster.input.hold_threshold + caster.input.full_charge_time
	caster.tick(t, t)
	assert_int(caster.on_release(0, t)).is_equal(SkillCaster.Slot.CHARGE)
	var ch: SkillDef = caster.kit.charge
	assert_object(ch as BladeStormSkill).is_not_null()
	for i in 90:
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(1.0 / 60.0)
	var dm := ch.charge_scaling.damage_mult(1.0, ch.vfx_level)
	var want := ch.charge_scaling.damage_at(maxi(roundi(ch.get("min_damage") * dm), 1), maxi(roundi(ch.get("max_damage") * dm), 1), 1.0)
	if not commander:  # 0장의 졸병 몫 (12-28 메인 승인): 맞는 수가 준 만큼 졸병에게 세다
		want = maxi(roundi(want * GrowthStep.k(ch.get("stage_crowd_k"), ch.vfx_level, 1.0)), 1) + 10  # 초승달이 첫 휘두름에 닿아 잔 칼 한 번 더 (test_storm_shadow의 TAKEN_150)
	var got := e.health.max - e.health.current
	if commander:  # 타마다 반올림 (8×14 + 82 = 194, 12-28)
		assert_float(float(got)).is_between(want * 0.97, want * 1.03)
	else:
		assert_int(got).is_equal(want)


func test_hold_release_fires_haeil_scaled_by_charge() -> void:
	caster.kit.charge = WAVE
	caster.on_press(0, 0.0)
	var t := caster.input.hold_threshold + caster.input.full_charge_time  # 최대 충전
	caster.tick(t, t)
	assert_int(caster.preview_slot()).is_equal(SkillCaster.Slot.CHARGE)
	var fired: Array = []
	caster.skill_cast.connect(func(s: SkillCaster.Slot, _h: int) -> void: fired.append(s))
	assert_int(caster.on_release(0, t)).is_equal(SkillCaster.Slot.CHARGE)
	var proj: Projectile = null
	for c in get_children():
		if c is Projectile:
			proj = c
	assert_object(proj).is_not_null()
	assert_bool(proj.pierce).is_true()
	var rake: WaveRake = null  # 긁기: 물결 첫 타 + 나머지 타 = 다 모은 피해
	for c in get_children():
		if c is WaveRake:
			rake = c
	assert_object(rake).is_not_null()
	var sum := 0
	for v in rake.damages:
		sum += v
	assert_int(proj.damage).is_equal(rake.damages[0])
	var ch: SkillDef = caster.kit.charge  # 다 모은 피해 = 최대 피해 × 다 모음 보너스 (ChargeScaling.damage_at, 0.4.5 C1 full_bonus)
	var dm := ch.charge_scaling.damage_mult(1.0, ch.vfx_level) if ch.charge_scaling else 1.0  # 칸·단계 피해 (12-08, SkillFlow가 scaled_def로)
	var lo := maxi(roundi(ch.get("min_damage") * dm), 1)
	var hi := maxi(roundi(ch.get("max_damage") * dm), 1)
	assert_int(sum).is_equal(ch.charge_scaling.damage_at(lo, hi, 1.0) if ch.charge_scaling else hi)
	rake.queue_free()
	var g := SkillGrowthData.get_default()  # 성장 단계: 판정(물결 크기)도 단계 배율
	var k := g.size_at(caster.kit.charge.vfx_level) if SkillGrowthData.applies(caster.kit.charge) else 1.0
	assert_float(proj.size_scale).is_equal_approx(caster.kit.charge.max_scale * k, 0.001)
	proj.queue_free()


func test_haeil_min_charge_damage() -> void:
	caster.kit.charge = WAVE
	caster.on_press(0, 0.0)
	var t := caster.input.hold_threshold + 0.001
	var p := (caster.cast(SkillCaster.Slot.CHARGE, 0.0).get_meta(&"projectile") as Projectile)
	var rake := WaveRake.of(p)  # 긁기: 타마다 나눈 피해의 합 = 바로 놓은 피해
	assert_int(rake.total_damage()).is_equal(caster.kit.charge.min_damage)
	rake.queue_free()
	p.queue_free()
	caster.cancel_input()


func test_charging_while_moving() -> void:
	player.set_move_input(Vector2.LEFT)
	caster.on_press(0, 0.0)
	caster.tick(0.5, 0.5)
	var moved := Vector2.ZERO
	for i in 30:
		moved += player.compute_velocity(DT) * DT
	# 틱 한 번은 아직 누름(PRESSED) 몫이라 반 걸음 (4번 C안, 사용자 12-10). 다음 틱부터는 모으기라 멈춤 (ChargePlant).
	assert_float(moved.x).is_less(-100.0 * caster.kit.charge.charge_scaling.press_walk if caster.kit.charge.charge_scaling else -100.0)
	assert_int(caster.input.state).is_equal(SkillInput.State.CHARGING)


func test_haeil_pierces_multiple_enemies() -> void:
	caster.kit.charge = WAVE
	var a := _enemy_at(Vector2(120, 0))
	var b := _enemy_at(Vector2(220, 0))
	var c := _enemy_at(Vector2(320, 0))
	player.facing = Vector2.RIGHT
	var p := (caster.cast(SkillCaster.Slot.CHARGE, 1.0).get_meta(&"projectile") as Projectile)
	for i in 40:
		await get_tree().physics_frame
	for e in [a, b, c]:
		assert_bool(not is_instance_valid(e) or (e as Enemy).health.current < (e as Enemy).health.max).is_true()
	if is_instance_valid(p):
		assert_int(p.hits).is_equal(3)
		p.queue_free()


# --- 버튼 라우팅 (TouchController) ---

func _controller() -> TouchController:
	var c: TouchController = auto_free(TouchController.new())
	c.player = player
	c.skill_caster = caster
	c.skill_button_enabled = true  # 버튼 모드 테스트 (기본은 꺼짐)
	return c


func _touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return e


func test_touch_on_button_is_skill_not_move() -> void:
	var c := _controller()
	var btn := c.skill_button_center()
	c.handle_event(_touch(0, btn, true), 0.0)
	assert_bool(c.touch_input.is_active()).is_false()
	assert_bool(caster.input.is_down()).is_true()
	c.handle_event(_touch(0, btn, false), 0.05)
	assert_bool(caster.is_ready(SkillCaster.Slot.TAP)).is_false()


func test_move_finger_and_skill_finger_together() -> void:
	var c := _controller()
	c.handle_event(_touch(0, Vector2(200, 900), true), 0.0)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(200, 990)
	c.touch_input.rest_min_distance = INF
	c.touch_input.move_min_distance = INF
	c.handle_event(drag, 0.5)
	c.handle_event(_touch(1, c.skill_button_center(), true), 0.6)
	c._physics_process(DT)
	assert_float(player.move_input.y).is_greater(0.9)
	assert_bool(caster.input.is_down()).is_true()
	# 스킬 손가락을 떼도 이동은 유지
	c.handle_event(_touch(1, c.skill_button_center(), false), 0.65)
	c._physics_process(DT)
	assert_float(player.move_input.y).is_greater(0.9)


func test_flick_dash_then_button_press_is_pado() -> void:
	var c := _controller()
	var e := _enemy_at(Vector2(150, 0))
	c.handle_event(_touch(0, Vector2(200, 900), true), 0.0)
	c.handle_event(_touch(0, Vector2(330, 900), false), 0.05)  # 오른쪽 플릭
	assert_bool(player.is_dashing()).is_true()
	c.handle_event(_touch(1, c.skill_button_center(), true), 0.08)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_false()
	assert_int(e.health.current).is_less(e.health.max)


func test_haeryong_announces_once_at_press_then_sweeps() -> void:
	var got: Array = []
	caster.skill_cast.connect(func(s: SkillCaster.Slot, h: int) -> void: got.append([s, h]))
	_enemy_at(Vector2(-100, 0))  # 붓이 나중에 지나는 자리
	caster.on_press(0, 0.0)
	caster.on_release(0, 0.1)
	assert_int(got.size()).is_equal(1)  # 소리·흔들림은 누르는 순간
	assert_int(got[0][1]).is_equal(1)
	caster.tick(0.5, 0.6)
	assert_int(got.size()).is_equal(1)  # 끝날 때 다시 울리지 않는다


## 내닫아 치기(kit.dash_auto)를 끈 사본: 내닫는 중·직후 손 떼기·탭·단추 = 둘째 기술 (영웅별로 되돌릴 때의 길).
static func _old_rule_kit(k: SkillKit) -> SkillKit:
	var c := k.duplicate() as SkillKit
	c.dash_auto = false
	return c
