extends GdUnitTestSuite
## 연타 중 뜻하지 않은 4번 (사용자 12-08): 이동 손가락을 멈추고 연타하다 한 번 조금 길게 누르면 모으기로 들어가 약한 4번이 나갔다.
## 1) 제스처 모으기 시작 0.3 → 0.45 → 0.35초 (18.7 '둔하다', 기술 단추 0.2 그대로) 2) 직전 탭이 0.6초 안이면 이번 누름은 0.55초
## 3) 첫 마디 전에 떼면 아무것도 안 나가고 재사용 대기도 안 씀. 수치는 SkillKit.

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var casts: Array = []
var now: float = 0.0


func before_test() -> void:
	casts = []
	now = 10.0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = YI.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.enemy_source = func() -> Array: return []
	caster.hit_stop_enabled = false
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_cast.connect(func(s: SkillCaster.Slot, _h: int) -> void: casts.append(s))


func after_test() -> void:
	for c in get_children():
		if c is Projectile:
			c.queue_free()


func _wait(sec: float) -> void:
	for i in ceili(sec / DT - 0.001):
		now += DT
		caster.tick(DT, now)


## 제자리 누름 sec초 뒤 뗌. 반환: 나간 기술.
func _press(sec: float) -> SkillCaster.Slot:
	caster.gesture_down(0, Vector2(300, 900), now)
	_wait(sec)
	return caster.gesture_up(0, now)


func test_values_live_in_kit() -> void:
	var k := YI.kit
	assert_float(k.gesture_hold_threshold).is_equal_approx(0.35, 0.001)
	assert_float(k.hold_threshold).is_equal_approx(0.2, 0.001)  # 기술 단추 그대로
	assert_float(k.gesture_mash_window).is_equal_approx(0.6, 0.001)
	assert_float(k.gesture_mash_hold_threshold).is_equal_approx(0.55, 0.001)
	assert_float(k.gesture_hold_slop).is_greater(k.gesture_tap_slop)
	assert_int(k.gesture_min_stage).is_equal(1)


func test_035_press_while_mashing_is_a_tap() -> void:
	_press(DT)  # 탭
	_wait(0.15)
	var s := _press(0.45)  # 혼자면 모으기(0.35)지만 연타 중이면 0.55까지 탭
	assert_int(s).is_not_equal(SkillCaster.Slot.CHARGE)
	assert_bool(casts.has(SkillCaster.Slot.CHARGE)).is_false()
	assert_bool(caster.is_ready(SkillCaster.Slot.CHARGE)).is_true()


func test_mash_guard_holds_off_charge_until_055() -> void:
	_press(DT)
	_wait(0.3)
	caster.gesture_down(0, Vector2(300, 900), now)
	_wait(0.5)
	assert_bool(caster.is_gesture_charging()).is_false()  # 연타 중: 0.5초도 아직 탭
	_wait(0.1)
	assert_bool(caster.is_gesture_charging()).is_true()
	caster.gesture_cancel(0)


func test_lone_04_press_starts_charging() -> void:
	caster.gesture_down(0, Vector2(300, 900), now)
	_wait(0.4)
	assert_bool(caster.is_gesture_charging()).is_true()
	caster.gesture_cancel(0)


func test_release_before_first_mark_casts_nothing_and_keeps_cooldown() -> void:
	var s := _press(YI.kit.gesture_hold_threshold + SkillGesture.min_charge_time(caster) * 0.5)  # 모으기는 들어갔지만 첫 마디 전
	assert_int(s).is_equal(SkillCaster.Slot.NONE)
	assert_array(casts).is_empty()
	assert_bool(caster.is_ready(SkillCaster.Slot.CHARGE)).is_true()
	assert_bool(caster.is_gesture_charging()).is_false()


func test_release_after_first_mark_casts_charge() -> void:
	var need := YI.kit.gesture_hold_threshold + SkillGesture.min_charge_time(caster)
	var s := _press(need + 0.05)
	assert_int(s).is_equal(SkillCaster.Slot.CHARGE)
	assert_bool(caster.is_ready(SkillCaster.Slot.CHARGE)).is_false()


func test_guard_expires_after_window() -> void:
	_press(DT)
	_wait(0.7)  # 0.6초 넘게 쉼 → 보통 0.35
	caster.gesture_down(0, Vector2(300, 900), now)
	_wait(0.5)
	assert_bool(caster.is_gesture_charging()).is_true()
	caster.gesture_cancel(0)


## 18.7 "미끄러진다": 누른 직후 빠른 끌기(14px 넘음)는 바로 이동, 그 뒤 천천히 밀리는 손가락은 28px까지 제자리 누름으로 본다.
func test_fast_drag_is_still_a_move() -> void:
	caster.gesture_down(0, Vector2(300, 900), now)
	_wait(DT)
	caster.gesture_move(0, Vector2(320, 900), now)  # 0.02초에 20px
	assert_bool(caster.input.is_down()).is_false()


func test_slow_drift_keeps_the_hold_and_charges() -> void:
	caster.gesture_down(0, Vector2(300, 900), now)
	for i in 24:  # 0.4초 동안 천천히 22px 밀림
		_wait(DT)
		caster.gesture_move(0, Vector2(300 + 22.0 * (i + 1) / 24.0, 900), now)
	assert_bool(caster.is_gesture_charging()).is_true()
	caster.gesture_cancel(0)


func test_drift_past_hold_slop_becomes_a_move() -> void:
	caster.gesture_down(0, Vector2(300, 900), now)
	_wait(0.2)
	caster.gesture_move(0, Vector2(300 + YI.kit.gesture_hold_slop + 2.0, 900), now)
	assert_bool(caster.input.is_down()).is_false()


func test_pending_hold_blocks_walking_and_shows_faint_ring() -> void:
	caster.gesture_down(0, Vector2(300, 900), now)
	assert_bool(SkillGesture.pending(caster, 0)).is_true()
	assert_float(caster.input.pending_ratio(now, YI.kit.gesture_pre_ring_from)).is_equal(0.0)  # 누른 순간(연타 탭 길이)엔 안 보임
	_wait(0.25)
	var p := caster.input.pending_ratio(now, YI.kit.gesture_pre_ring_from)
	assert_float(p).is_greater(0.0)
	assert_float(p).is_less(1.0)
	_wait(0.15)  # 모으기 시작 → 판정 끝 (고리는 진짜 모으기 고리로)
	assert_bool(SkillGesture.pending(caster, 0)).is_false()
	assert_float(caster.input.pending_ratio(now, YI.kit.gesture_pre_ring_from)).is_equal(0.0)
	caster.gesture_cancel(0)
