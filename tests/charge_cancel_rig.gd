extends GdUnitTestSuite
## 손짓 모으기 시험의 공통 틀 (test_charge_aim_cancel·test_charge_cancel_exits가 이어받는다; 파일 400줄 규칙으로 나눔).
## 이름이 test_로 시작하지 않아 이 파일만으로는 돌지 않는다.

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0
const AT := Vector2(400, 900)

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var casts: Array = []
var t := 0.0


func _setup(id: String) -> void:
	casts = []
	t = 0.0
	var hero: HeroData = load("res://data/heroes/%s.tres" % id)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	add_child(player)
	player.set_physics_process(false)
	player.facing = Vector2.RIGHT
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))
	ctrl = auto_free(TouchController.new())
	ctrl.player = player
	ctrl.skill_caster = caster


func after_test() -> void:
	for c in get_children():
		if c is Projectile:
			remove_child(c)
			c.free()


func _touch(p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = pressed
	ctrl.handle_event(e, t)


func _tick() -> void:
	caster.tick(DT, t)
	ctrl._physics_process(DT)
	ChargeView.tick(caster, DT)


## 한 프레임: 손가락을 p로 (60Hz 터치 샘플) + 물리 한 번 (조준 따라가기).
func _frame(p: Variant) -> void:
	t += DT
	if p != null:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = p
		ctrl.handle_event(e, t)
	_tick()


func _hold_to_charge() -> void:
	_touch(AT, true)
	for i in 30:  # 0.5초 정지 → 모으기 (임계 0.3)
		t += DT
		_tick()
	assert_bool(caster.is_gesture_charging()).is_true()


func _old_rule() -> void:
	ctrl.move_data = ctrl.move_data.duplicate()
	ctrl.move_data.charge_flick_dashes = true


func _still_charging(id: String, what: String) -> void:
	assert_bool(caster.is_gesture_charging()).override_failure_message("%s: charge dropped (%s)" % [id, what]).is_true()
	assert_bool(player.is_dashing()).override_failure_message("%s: dashed (%s)" % [id, what]).is_false()


func _cancel_touch(p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = false
	e.canceled = true
	ctrl.handle_event(e, t)
