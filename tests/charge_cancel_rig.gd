extends Node
## 손짓 모으기 시험의 공통 도우미 (test_charge_aim_cancel·test_charge_cancel_exits가 하나씩 들고 쓴다; 파일 400줄 규칙으로 나눔).
## 스위트가 아니다 (GdUnitTestSuite를 잇지 않음). 영웅·기술·터치 컨트롤러를 이 노드 아래에 만들고, 이 노드를 지우면 같이 지워진다.

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0
const AT := Vector2(400, 900)

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var casts: Array = []
var t := 0.0
## 트리 밖에 만든 터치 컨트롤러들 (이 노드가 지워질 때 남은 것을 지운다).
var _ctrls: Array[TouchController] = []


func setup(id: String) -> void:
	casts = []
	t = 0.0
	var hero: HeroData = load("res://data/heroes/%s.tres" % id)
	player = Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	add_child(player)
	player.set_physics_process(false)
	player.facing = Vector2.RIGHT
	caster = SkillCaster.new()
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))
	ctrl = make_ctrl()
	ctrl.player = player
	ctrl.skill_caster = caster


## 트리 밖 터치 컨트롤러 (이 노드가 지워질 때 부모가 없으면 같이 지운다).
func make_ctrl() -> TouchController:
	var c := TouchController.new()
	_ctrls.append(c)
	return c


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for c in _ctrls:
			if is_instance_valid(c) and c.get_parent() == null:
				c.free()


func touch(p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = pressed
	ctrl.handle_event(e, t)


func cancel_touch(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = false
	e.canceled = true
	ctrl.handle_event(e, t)


func tick() -> void:
	caster.tick(DT, t)
	ctrl._physics_process(DT)
	ChargeView.tick(caster, DT)


## 한 프레임: 손가락을 p로 (60Hz 터치 샘플, null이면 손가락 소식 없음) + 물리 한 번 (조준 따라가기).
func frame(p: Variant) -> void:
	t += DT
	if p != null:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = p
		ctrl.handle_event(e, t)
	tick()


## 제자리 0.5초 → 모으기 (임계 0.3). 모으는 중이면 참.
func hold_to_charge() -> bool:
	touch(AT, true)
	# 모으기 시작(0.45초) + 첫 마디까지 (12-08부터 첫 마디 전에 떼면 안 나감)
	var need := caster.input.threshold() + SkillGesture.drag_cancel_time(caster) + 0.05
	for i in ceili(need / DT):
		t += DT
		tick()
	return caster.is_gesture_charging()


## 끈 규칙 M1(첫 마디 전 90px 넘게 끌면 모으기 버림, 12-26에 끔)을 이 시험에서만 켠다: 규칙 코드가 살아 있는지 본다.
func m1_on() -> void:
	caster.kit = caster.kit.duplicate()
	caster.kit.gesture_charge_cancel_drag = 90.0


## 예전 결정(2026-11-24) 값: 세게 튕기면 모으기를 버리고 내닫는다.
func old_rule() -> void:
	ctrl.move_data = ctrl.move_data.duplicate()
	ctrl.move_data.charge_flick_dashes = true
