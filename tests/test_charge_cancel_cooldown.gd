extends GdUnitTestSuite
## 다 모은 기 모으기가 풀리면 쿨타임을 쓰지 않는다 (사용자 18.2 보고 2026-12-07: "4번 스킬이 다 모으고 캔슬되는 경우가 있고,
## 캔슬되면 다시 모을 때 이미 쓴 걸로 친다"). 원칙: 기술이 실제로 나갔을 때만 쿨타임. 네 영웅 모두.
## 원인: 판이 멈춘 동안(강화 인장 고르기·배움 묻기) 뗀 손가락은 멈춘 TouchController에 오지 않는다 → 모으기가 '다 모은 채'
## 남아 이동이 잠기고, 다음 터치를 떼는 순간 그 옛 모으기가 나가 쿨타임을 쓴다. 구역 넘기가 아직 안 친 기술을 끊어도 쿨타임은 남았다.

const Rig := preload("res://tests/charge_cancel_rig.gd")
const HEROES := Rig.HEROES
const AT := Rig.AT

var r: Rig


func before_test() -> void:
	r = Rig.new()
	add_child(r)


func after_test() -> void:
	get_tree().paused = false
	if is_instance_valid(r):
		r.free()


func _full_charge(id: String) -> void:
	r.setup(id)
	assert_bool(r.hold_to_charge()).override_failure_message("%s: no charge" % id).is_true()
	for i in 90:  # 다 모을 때까지
		r.frame(null)
	assert_float(r.caster.input.charge_ratio(r.t)).override_failure_message("%s: not full" % id).is_equal(1.0)


func _unspent(id: String, what: String) -> void:
	assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).override_failure_message("%s %s: cast %s" % [id, what, r.casts]).is_equal(0)
	assert_bool(r.caster.is_ready(SkillCaster.Slot.CHARGE)).override_failure_message("%s %s: cooldown spent" % [id, what]).is_true()


## 멈춘 동안 뗀 손가락(놓친 손 뗌): 다음 터치는 새 누름이다. 옛 모으기를 내지 않고, 쿨타임도 그대로.
func test_missed_release_then_a_tap_does_not_fire_the_stale_charge() -> void:
	for id in HEROES:
		_full_charge(id)
		# 판이 멈춘 동안 손가락을 뗐다 (멈춘 컨트롤러에 안 옴) → 같은 손가락 번호로 새로 톡
		r.touch(AT + Vector2(120, -40), true)
		r.frame(null)
		r.touch(AT + Vector2(120, -40), false)
		for i in 5:
			r.frame(null)
		_unspent(id, "stale tap")
		assert_bool(r.caster.is_gesture_charging()).override_failure_message("%s: still charging" % id).is_false()
		assert_bool(r.player.walk_locked).override_failure_message("%s: walk still locked" % id).is_false()
		# 그 뒤 다시 모아 놓으면 정상으로 한 번 나간다
		assert_bool(r.hold_to_charge()).is_true()
		r.touch(AT, false)
		r.frame(null)
		assert_int(r.casts.count(SkillCaster.Slot.CHARGE)).override_failure_message("%s: recharge %s" % [id, r.casts]).is_equal(1)


## 멈추는 화면(강화 인장 고르기·배움 묻기)이 닫히면 그 사이 놓친 손가락을 잊는다: 모으기는 쿨타임 없이 풀리고 이동도 풀린다.
func test_pause_screens_drop_the_charge_on_close() -> void:
	r.setup("yi_sun_sin")
	r.add_child(r.ctrl)  # 무리(TouchController.GROUP)에 들려면 나무 안에 (_ready가 무리에 넣는다)
	r.ctrl.set_physics_process(false)
	var u: UpgradeDef = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).upgrade_pool.upgrades[0]
	for kind in ["seal", "lesson"]:
		assert_bool(r.hold_to_charge()).is_true()
		var screen: Node = SealChoice.new() if kind == "seal" else LessonAsk.new()
		add_child(screen)
		if kind == "seal":
			(screen as SealChoice).open([u] as Array[UpgradeDef], Vector2.ZERO, false, {})
			(screen as SealChoice).close()
		else:
			(screen as LessonAsk).open(1)
			(screen as LessonAsk).choose(0)
		r.tick()
		assert_bool(r.caster.is_gesture_charging()).override_failure_message("%s: charge kept" % kind).is_false()
		assert_bool(r.player.walk_locked).override_failure_message("%s: walk still locked" % kind).is_false()
		_unspent("yi_sun_sin", kind)
		screen.free()


## 앱 전환 취소: 모은 것을 버리고 쿨타임은 그대로.
func test_focus_loss_cancel_keeps_the_cooldown() -> void:
	for id in HEROES:
		_full_charge(id)
		r.ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		r.cancel_touch(AT)
		for i in 20:
			r.frame(null)
		_unspent(id, "focus loss")
		r.ctrl._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)


## 구역 넘기(SkillCaster.cancel_runs)가 아직 아무 일도 안 한 기술을 끊으면 쿨타임을 돌려준다.
## 맞힘 수가 아니라 '나갔는지'로: 빈 곳에 놓은 별·끌어온 천둥처럼 0타라도 나간 기술은 그대로 씀 (독립 검토).
func test_cancelled_run_before_it_fires_refunds_the_cooldown() -> void:
	r.setup("gwanggaeto")
	r.caster._cd[SkillCaster.Slot.CHARGE] = 5.0
	r.caster.runs.add(SkillCaster.Slot.CHARGE, Pending.new())
	var fired := Fired.new()  # 나갔지만 아직 0타
	r.caster._cd[SkillCaster.Slot.TAP] = 3.0
	r.caster.runs.add(SkillCaster.Slot.TAP, fired)
	var keep := Keep.new()  # 그만두지 않는 기술
	r.caster._cd[SkillCaster.Slot.DASH] = 4.0
	r.caster.runs.add(SkillCaster.Slot.DASH, keep)
	r.caster.cancel_runs()
	assert_bool(r.caster.is_ready(SkillCaster.Slot.CHARGE)).is_true()  # 안 나감 → 돌려줌
	assert_float(r.caster.cooldown_left(SkillCaster.Slot.TAP)).is_equal(3.0)  # 나갔음(0타) → 그대로
	assert_float(r.caster.cooldown_left(SkillCaster.Slot.DASH)).is_equal(4.0)  # 끊기지 않음 → 그대로


## 광개토 땅울림: 착지 전엔 안 나간 것, 그만두면 쿨타임을 돌려줄 대상.
func test_quake_before_landing_counts_as_unfired() -> void:
	var land := QuakeSkill.LandRun.new(QuakeSkill.new(), SkillContext.new())
	assert_bool(land.unfired()).is_true()
	assert_bool(land.cancel()).is_true()
	assert_bool(land.unfired()).is_false()  # 그만둔 뒤엔 끝남
	assert_bool(SkillRun.new().unfired()).is_false()  # 기본: 나간 것으로 본다


## 구역을 넘겨도 이어지는 진행.
class Keep extends SkillRun:
	func cancel() -> bool:
		return false


## 착지 전처럼 아직 아무 일도 안 한 진행 (그만두면 cancelled).
class Pending extends SkillRun:
	func unfired() -> bool:
		return not finished

	func cancel() -> bool:
		finished = true
		cancelled = true
		return true

	func tick(_delta: float) -> bool:
		return finished


## 빈 곳에 놓은 별처럼 나갔지만 아직 0타인 진행 (그만둘 수는 있음).
class Fired extends SkillRun:
	func cancel() -> bool:
		finished = true
		cancelled = true
		return true

	func tick(_delta: float) -> bool:
		return finished
