extends GdUnitTestSuite
## 한 손 제스처 스킬 + 버튼 켜기/끄기 설정 + 버튼 판정 범위.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var enemies: Array = []
var casts: Array = []


func before_test() -> void:
	enemies = []
	casts = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = _old_rule_kit(HERO.kit)  # 예전 "내닫고 떼기" 규칙 (dash_auto 끔). 새 규칙은 test_dash_auto_skill
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.enemy_source = func() -> Array: return enemies
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))  # 나간 순간 (긴 칼바람은 skill_cast가 끝에 온다)
	ctrl = auto_free(TouchController.new())  # 트리에 넣지 않음 (설정 파일 미사용)
	ctrl.player = player
	ctrl.skill_caster = caster


func _down(i: int, p: Vector2, t: float) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = true
	ctrl.handle_event(e, t)


func _up(i: int, p: Vector2, t: float) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = false
	ctrl.handle_event(e, t)


func _drag(i: int, p: Vector2, t: float) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	ctrl.handle_event(e, t)


func _step(t: float) -> void:
	caster.tick(DT, t)
	ctrl._physics_process(DT)
	player.compute_velocity(DT)


func _cleanup_projectiles() -> void:
	for c in get_children():
		if c is Projectile:
			c.queue_free()


func test_tap_in_place_is_tap_skill() -> void:
	_down(0, Vector2(400, 900), 0.0)
	_up(0, Vector2(403, 902), 0.1)
	assert_array(casts).is_equal([SkillCaster.Slot.TAP])
	assert_bool(player.is_dashing()).is_false()


func test_drag_is_move_not_skill() -> void:
	_down(0, Vector2(400, 900), 0.0)
	var t := 0.0
	for i in 30:
		t += DT
		_drag(0, Vector2(400, 900 + i * 3), t)
		_step(t)
	assert_float(player.move_input.y).is_greater(0.5)
	_up(0, Vector2(400, 990), t + DT)
	assert_array(casts).is_empty()


func test_flick_release_fires_dash_and_dash_skill() -> void:
	_down(0, Vector2(300, 900), 0.0)
	_up(0, Vector2(420, 900), 0.06)  # 오른쪽으로 튕기며 손 떼기
	assert_bool(player.is_dashing()).is_true()
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_false()  # 파도격 즉시 발동
	for i in 20:  # 연타가 끝나면 발동 완료 신호
		caster.tick(DT, 0.06 + DT * i)
	assert_array(casts).is_equal([SkillCaster.Slot.DASH])


func test_release_within_link_after_mid_drag_flick_fires_dash_skill() -> void:
	_down(0, Vector2(300, 900), 0.0)
	var t := 0.0
	var x := 300.0
	for i in 5:  # 드래그 도중 플릭
		t += DT
		x += 30.0
		_drag(0, Vector2(x, 900), t)
	assert_bool(player.is_dashing()).is_true()
	for i in 15:  # 손을 댄 채 0.25초 (대시 0.16 + 연계 0.45 안)
		t += DT
		_step(t)
	_up(0, Vector2(x, 900), t)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_false()



## 검토 12-08: 모으기 시작(0.35)이 연계(0.45)보다 짧아져, 연계 안에 다시 눌러 0.4초 누르면 모으기 첫 마디 전이라 아무것도 안 나갔다
## → 첫 마디 전에 떼면 예전처럼 연계 기술 (모으기는 안 나가고 모으기 대기도 그대로).
func test_rehold_within_link_before_first_mark_fires_dash_skill() -> void:
	_down(0, Vector2(300, 900), 0.0)
	var t := 0.0
	var x := 300.0
	for i in 5:  # 드래그 도중 플릭 (손은 댄 채)
		t += DT
		x += 30.0
		_drag(0, Vector2(x, 900), t)
	assert_bool(player.is_dashing()).is_true()
	t += DT
	_up(0, Vector2(x, 900), t)  # 손 떼기에 파도격이 이미 나감 → 다시 쓸 수 있게 (예: 반격 시간이 열린 경우와 같은 길)
	caster.reset_cooldown(SkillCaster.Slot.DASH)
	t += DT
	_down(0, Vector2(x, 900), t)
	var t0 := t
	while t - t0 < 0.38:  # 모으기 시작(0.35)은 넘고 첫 마디 전, 연계 0.45 안
		t += DT
		_step(t)
	assert_bool(caster.is_gesture_charging()).is_true()
	_up(0, Vector2(x, 900), t)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_false()
	assert_bool(caster.is_ready(SkillCaster.Slot.CHARGE)).is_true()

func test_release_after_link_window_no_dash_skill() -> void:
	_down(0, Vector2(300, 900), 0.0)
	var t := 0.0
	var x := 300.0
	for i in 5:
		t += DT
		x += 30.0
		_drag(0, Vector2(x, 900), t)
	for i in 50:  # 약 0.83초 유지 후 떼기: 연계 시간 지남
		t += DT
		_step(t)
	_up(0, Vector2(x, 900), t)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_true()
	assert_array(casts).is_empty()


func test_dash_skill_on_cooldown_second_flick_just_dashes() -> void:
	_down(0, Vector2(300, 900), 0.0)
	_up(0, Vector2(420, 900), 0.06)
	var t := 0.06
	for i in 20:
		t += DT
		_step(t)
	_down(0, Vector2(420, 900), t)
	_up(0, Vector2(300, 900), t + 0.05)  # 두 번째 플릭 (대시 2회 충전)
	assert_bool(player.is_dashing()).is_true()
	assert_array(casts).is_equal([SkillCaster.Slot.DASH])  # 파도격은 쿨타임이라 한 번만


func test_tap_after_link_window_is_tap_skill() -> void:
	_down(0, Vector2(300, 900), 0.0)
	_up(0, Vector2(420, 900), 0.06)
	var t := 0.06
	for i in 50:  # 약 0.83초: 대시 0.16 + 연계 0.45 지남
		t += DT
		_step(t)
	_down(0, Vector2(430, 900), t)
	_up(0, Vector2(430, 900), t + 0.08)
	assert_array(casts).is_equal([SkillCaster.Slot.DASH, SkillCaster.Slot.TAP])


## 모으는 중 끌기 = 조준만 (걷지 않음, 이동 잠금은 tests/test_charge_move_lock.gd).
func test_hold_in_place_charges_then_drag_aims_and_release_fires_charge() -> void:
	_down(0, Vector2(400, 900), 0.0)
	var t := 0.0
	for i in 30:  # 0.5초 정지 → 충전 시작 (임계 0.45, 12-08)
		t += DT
		_step(t)
	assert_bool(caster.is_gesture_charging()).is_true()
	assert_vector(player.move_input).is_equal(Vector2.ZERO)
	for i in 20:  # 충전한 채 왼쪽으로 끌기 (천천히: 튕기기 아님)
		t += DT
		_drag(0, Vector2(400 - i * 6, 900), t)
		_step(t)
	assert_float(player.move_input.x).is_less(-0.5)
	assert_vector(player.walk_velocity()).is_equal(Vector2.ZERO)
	assert_bool(caster.is_gesture_charging()).is_true()
	_up(0, Vector2(280, 900), t + DT)
	assert_array(casts).is_equal([SkillCaster.Slot.CHARGE])
	assert_bool(player.is_dashing()).is_false()  # 놓을 때 플릭 대시 없음
	_cleanup_projectiles()


func test_fast_release_while_charging_does_not_dash() -> void:
	_down(0, Vector2(400, 900), 0.0)
	caster.tick(0.5, 0.5)
	assert_bool(caster.is_gesture_charging()).is_true()
	caster.tick(0.35, 0.85)  # 첫 마디(1/3)를 넘겨야 나간다 (12-08)
	_drag(0, Vector2(440, 900), 0.87)
	_up(0, Vector2(560, 900), 0.90)  # 플릭처럼 빠르게 놓기
	assert_bool(player.is_dashing()).is_false()
	assert_array(casts).is_equal([SkillCaster.Slot.CHARGE])
	_cleanup_projectiles()


func test_gestures_disabled_tap_does_nothing() -> void:
	ctrl.gestures_enabled = false
	_down(0, Vector2(400, 900), 0.0)
	_up(0, Vector2(400, 900), 0.1)
	assert_array(casts).is_empty()


# --- 버튼 설정 ---

func test_button_off_by_default_touch_there_moves() -> void:
	assert_bool(ctrl.skill_button_enabled).is_false()
	var btn := ctrl.skill_button_center()
	_down(0, btn, 0.0)
	assert_bool(ctrl.touch_input.is_active()).is_true()
	assert_bool(caster.input.is_from(SkillInput.Source.BUTTON)).is_false()


func test_button_hit_area_larger_than_visual() -> void:
	ctrl.skill_button_enabled = true
	var edge := ctrl.skill_button_center() + Vector2(ctrl.skill_button_radius * 1.2, 0)
	assert_bool(ctrl.is_on_skill_button(edge)).is_true()
	var outside := ctrl.skill_button_center() + Vector2(ctrl.skill_button_radius * 1.4, 0)
	assert_bool(ctrl.is_on_skill_button(outside)).is_false()


func test_button_press_overrides_pending_gesture() -> void:
	ctrl.skill_button_enabled = true
	_down(0, Vector2(200, 900), 0.0)  # 이동 손가락 (제스처 판정 전)
	_down(1, ctrl.skill_button_center(), 0.05)
	assert_bool(caster.input.is_from(SkillInput.Source.BUTTON)).is_true()
	_up(1, ctrl.skill_button_center(), 0.1)
	assert_array(casts).is_equal([SkillCaster.Slot.TAP])
	_up(0, Vector2(200, 900), 0.15)  # 이동 손가락을 떼도 추가 발동 없음
	assert_array(casts).is_equal([SkillCaster.Slot.TAP])


func test_settings_save_and_load() -> void:
	# user://는 샌드박스에서 쓰기 불가일 수 있어 프로젝트 캐시 폴더를 쓴다.
	var path := "res://.godot/hh_test_settings_%d.cfg" % Time.get_ticks_usec()
	GameSettings.skill_button_enabled = true
	assert_int(GameSettings.save_settings(path)).is_equal(OK)
	GameSettings.skill_button_enabled = false
	GameSettings.load_settings(path)
	assert_bool(GameSettings.skill_button_enabled).is_true()
	GameSettings.skill_button_enabled = false
	DirAccess.remove_absolute(path)


# --- Codex edeb579 회귀 ---

func test_dead_player_releasing_pending_gesture_never_casts() -> void:
	_down(0, Vector2(300, 900), 0.0)
	player.health.damage(player.health.max)
	assert_bool(player.is_dead()).is_true()
	_up(0, Vector2(300, 900), 0.1)
	assert_array(casts).is_empty()


func test_dead_player_charge_release_never_casts() -> void:
	_down(0, Vector2(300, 900), 0.0)
	caster.tick(0.9, 0.9)  # 0.45초 시작 + 첫 마디 (12-08)
	assert_bool(caster.is_gesture_charging()).is_true()
	player.health.damage(player.health.max)
	_up(0, Vector2(300, 900), 0.95)
	assert_array(casts).is_empty()
	assert_bool(caster.input.is_down()).is_false()


func test_button_held_then_release_flick_casts_only_dash_skill() -> void:
	# Codex dc73e07 회귀: 버튼을 누른 채 이동 손가락으로 튕겨 떼면 파도격만, 버튼을 떼도 해룡참 없음
	ctrl.skill_button_enabled = true
	_down(1, ctrl.skill_button_center(), 0.0)
	_down(0, Vector2(300, 900), 0.01)
	_up(0, Vector2(430, 900), 0.06)
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_false()
	_up(1, ctrl.skill_button_center(), 0.1)
	for i in 20:
		caster.tick(DT, 0.1 + DT * i)
	assert_array(casts).is_equal([SkillCaster.Slot.DASH])
	assert_bool(caster.is_ready(SkillCaster.Slot.TAP)).is_true()


## 내닫아 치기(kit.dash_auto)를 끈 사본: 내닫는 중·직후 손 떼기·탭·단추 = 둘째 기술 (영웅별로 되돌릴 때의 길).
static func _old_rule_kit(k: SkillKit) -> SkillKit:
	var c := k.duplicate() as SkillKit
	c.dash_auto = false
	return c
