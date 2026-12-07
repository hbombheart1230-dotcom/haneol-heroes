extends GdUnitTestSuite
## 4타 자동 (사용자 12-08 안 '가'): 자동 평타도 1·2·3으로 세고, 자동 3타가 닿으면 탭 없이 마무리 (TapChain.tap 그대로).
## 적이 닿는 거리에 없으면 안 나감, 마무리 준비가 안 됐으면(쿨타임) 버림 — 평타로 새지 않음. 끄면 지금 게임.
## 시험판 비교 스위치 auto_finisher (끔/켬, 기본 켬). 숫자는 데이터에서 읽는다 (기준 4절).

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var player: Player
var caster: SkillCaster
var foe: Enemy
var casts: Array = []
var now: float = 0.0
var _keep: bool


func before_test() -> void:
	_keep = AutoFinishData.get_default().on


func after_test() -> void:
	AutoFinishData.get_default().on = _keep
	for n in get_children():
		if n is Projectile or n is OrbitGlyphs or n is DamageZone:
			remove_child(n)
			n.free()


func _item() -> Dictionary:
	for it in TestToggles.items():
		if it["id"] == &"auto_finisher":
			return it
	return {}


func _setup(id: String, foe_at: Vector2) -> void:
	var hero: HeroData = load("res://data/heroes/%s.tres" % id)
	casts = []
	now = 0.0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	var attack := AutoAttack.new()
	attack.name = "AutoAttack"
	attack.player = player
	attack.data = hero.attack.duplicate()
	attack.projectile_scene = PROJECTILE_SCENE
	attack.projectile_parent = self
	player.add_child(attack)
	add_child(player)
	player.set_physics_process(false)
	attack.set_physics_process(false)
	foe = preload("res://scenes/enemy.tscn").instantiate()
	add_child(auto_free(foe))
	foe.set_physics_process(false)
	foe.health.max = 999999
	foe.health.current = 999999
	foe.global_position = player.global_position + foe_at
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.enemy_source = func() -> Array: return [foe]
	caster.hit_stop_enabled = false
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))
	caster.auto_attack()


func _wait(seconds: float, list: Array) -> void:
	for i in ceili(seconds / DT):
		now += DT
		caster.auto_attack().tick(DT, list)
		caster.tick(DT, now)


func _near() -> Vector2:
	return Vector2(caster.auto_attack().stats().melee_range * 0.5, 0)


## 스위치: 끔/켬, 기본 끔 = 파일 값 (18.2는 시뮬 결과 전이라 끔, 메인 12-07).
func test_switch_default_off() -> void:
	var it := _item()
	assert_bool(it.is_empty()).is_false()
	assert_array(it["values"]).is_equal([false, true])
	assert_int(int(it["default"])).is_equal(0)
	assert_bool(AutoFinishData.get_default().on).is_false()


## 켬: 손 탭 없이 자동 평타만으로 네 영웅 모두 마무리가 나간다.
func test_auto_swings_reach_the_finisher() -> void:
	AutoFinishData.get_default().on = true
	for id: String in HEROES:
		_setup(id, Vector2(60, 0))
		foe.global_position = player.global_position + _near()
		_wait(6.0, [foe])
		assert_bool(casts.has(SkillCaster.Slot.TAP)).override_failure_message(id).is_true()


## 끔 = 지금 게임: 자동 평타만으로는 마무리가 없다 (kit.combo_auto_counts가 끈 영웅).
func test_off_no_finisher_from_auto() -> void:
	AutoFinishData.get_default().on = false
	for id: String in HEROES:
		_setup(id, Vector2(60, 0))
		if caster.kit.combo_auto_counts:
			continue
		foe.global_position = player.global_position + _near()
		_wait(6.0, [foe])
		assert_bool(casts.has(SkillCaster.Slot.TAP)).override_failure_message(id).is_false()
		assert_int(caster.combo.streak).override_failure_message(id).is_equal(0)


## 허공에 안 터진다: 3타가 찼어도 닿는 거리에 적이 없으면 기다리다 버림.
func test_no_finisher_without_a_foe_in_reach() -> void:
	AutoFinishData.get_default().on = true
	_setup("yi_sun_sin", Vector2(5000, 0))
	caster.combo.streak = caster.kit.combo_hits
	caster.combo.auto_left = AutoFinishData.get_default().wait
	assert_object(TapChain.foe_in_reach(caster)).is_null()
	_wait(AutoFinishData.get_default().wait + 0.1, [])
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_false()
	assert_float(caster.combo.auto_left).is_equal(0.0)


## 마무리가 쿨타임이면 (쿨을 따르는 kit) 이번 자동 마무리는 버리고, 평타 한 타로 새지 않는다.
func test_dropped_when_not_ready_without_extra_hit() -> void:
	AutoFinishData.get_default().on = true
	_setup("sejong", Vector2(60, 0))
	caster.kit = caster.kit.duplicate()
	caster.kit.combo_finisher_free = false
	caster._cd[SkillCaster.Slot.TAP] = 30.0
	caster.combo.streak = caster.kit.combo_hits
	caster.combo.auto_left = 0.5
	assert_bool(TapChain.auto_finish(caster)).is_false()
	assert_float(caster.combo.auto_left).is_equal(0.0)
	var streak := caster.combo.streak
	for i in 3:
		now += DT
		caster.tick(DT, now)  # 자동 평타는 돌리지 않음: 마무리 대신 손 타가 새면 streak가 바뀐다
	assert_array([0, streak]).contains([caster.combo.streak])  # 그대로이거나 연타 시간이 지나 0 — 손 타가 새면 1
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_false()


func _tap() -> void:
	caster.gesture_down(0, Vector2(100, 100), now)
	_wait(DT, [foe])
	caster.gesture_up(0, now)


## 손으로 1·2·3을 치고 잠깐 쉬어도 (자동 평타가 끼어도) 마무리가 나간다 — 자동 평타가 손 3타를 1타로 지우지 않음 (검토 12-08).
func test_manual_three_then_pause_still_finishes() -> void:
	AutoFinishData.get_default().on = true
	_setup("yi_sun_sin", Vector2(60, 0))
	foe.global_position = player.global_position + _near()
	for i in 3:
		_tap()
		_wait(caster.tap_gap() + 0.05, [foe])
		if casts.has(SkillCaster.Slot.TAP):
			break
	_wait(1.0, [foe])  # 넷째 탭 없이 쉼
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_true()


## 모으는 중(버튼을 누른 채)에는 나가지 않는다. 내닫기는 기다림을 지운다.
func test_not_while_pressed_and_dash_clears() -> void:
	AutoFinishData.get_default().on = true
	_setup("yi_sun_sin", Vector2(60, 0))
	foe.global_position = player.global_position + _near()
	caster.combo.streak = caster.kit.combo_hits
	caster.combo.auto_left = 0.5
	caster.input.state = SkillInput.State.PRESSED
	assert_bool(TapChain.auto_finish(caster)).is_false()
	assert_float(caster.combo.auto_left).is_greater(0.0)
	caster.input.state = SkillInput.State.IDLE
	assert_bool(player.request_dash(Vector2.UP)).is_true()
	assert_float(caster.combo.auto_left).is_equal(0.0)


## 부른 동료 영웅(auto_finish_on 끔)은 자동 평타만으로 마무리가 없다.
func test_ally_caster_off() -> void:
	AutoFinishData.get_default().on = true
	_setup("yi_sun_sin", Vector2(60, 0))
	caster.auto_finish_on = false
	foe.global_position = player.global_position + _near()
	_wait(6.0, [foe])
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_false()
