extends GdUnitTestSuite
## 보이는 적이 없을 때의 탭 (사용자 12-23 "세종이 사거리에 적 없을 때 땅 치는 거"): 동작은 나가고, 글자는 날다가 먹으로 흐려지고,
## 넷째 기술은 쓰지 않고 아껴 두었다가 적이 보이면 나간다. 세종·사임당만 (순신·광개토는 예전 그대로).

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var foes: Array = []
var casts: Array = []
var winds: Array = []
var fired: Array[Projectile] = []
var now := 0.0
var _auto: bool = AutoFinishData.get_default().on


func after_test() -> void:
	AimKeepData.get_default().on = true
	EnemyAttack.clock = Callable()
	AutoFinishData.get_default().on = _auto
	for n in get_children():
		if n is Projectile or n is OrbitGlyphs or n is DamageZone:
			remove_child(n)
			n.free()


func _setup(id: String) -> void:
	var hero: HeroData = load("res://data/heroes/%s.tres" % id)
	casts = []
	winds = []
	foes = []
	fired = []
	now = 0.0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	var a := AutoAttack.new()
	a.name = "AutoAttack"
	a.player = player
	a.data = hero.attack
	a.projectile_scene = PROJECTILE_SCENE
	a.projectile_parent = self
	player.add_child(a)
	add_child(player)
	player.set_physics_process(false)
	a.set_physics_process(false)
	a.ranged_windup.connect(func(d: Vector2) -> void: winds.append(d))
	a.melee_windup.connect(func(d: Vector2) -> void: winds.append(d))
	a.projectile_fired.connect(func(p: Projectile) -> void: fired.append(p))
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.enemy_source = func() -> Array: return foes
	caster.hit_stop_enabled = false
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))
	caster.auto_attack()


func _wait(seconds: float) -> void:
	for i in ceili(seconds / DT):
		now += DT
		caster.auto_attack().tick(DT, foes)
		caster.tick(DT, now)


func _foe(at: Vector2) -> void:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = 999999
	e.health.current = 999999
	e.global_position = at
	foes = [e]


func test_empty_screen_taps_play_but_save_the_finisher() -> void:
	for id in ["sejong", "shin_saimdang"]:
		_setup(id)
		for i in 7:
			caster.combo_tap()
			_wait(1.0)
		assert_int(winds.size()).override_failure_message(id).is_greater_equal(7)  # 죽은 단추 아님
		assert_bool(casts.has(SkillCaster.Slot.TAP)).override_failure_message(id).is_false()
		assert_int(caster.combo.streak).override_failure_message(id).is_equal(caster.kit.combo_hits)
		assert_bool(TapChain.finisher_armed(caster)).override_failure_message(id).is_false()  # 준비 표시도 안 뜬다
		_wait(5.0)  # 오래 기다려도 남는다
		_foe(player.global_position + Vector2(0, -80))
		caster.combo_tap()
		_wait(0.6)
		assert_bool(casts.has(SkillCaster.Slot.TAP)).override_failure_message(id).is_true()


## 되돌리는 값: 끄면 예전처럼 빈 곳에도 넷째 기술.
func test_switch_off_spends_it_as_before() -> void:
	AimKeepData.get_default().on = false
	_setup("sejong")
	for i in 7:
		caster.combo_tap()
		_wait(1.0)
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_true()


## 순신·광개토는 그대로 (아끼지 않는다).
func test_melee_heroes_unchanged() -> void:
	for id in ["yi_sun_sin", "gwanggaeto"]:
		_setup(id)
		for i in 7:
			caster.combo_tap()
			_wait(0.6)
		assert_bool(casts.has(SkillCaster.Slot.TAP)).override_failure_message(id).is_true()


## 빈 곳에 던진 글자: 화면 끝까지 안 가고, 뒤 절반은 판정 없이 먹으로 흐려지고, 사라질 때 튐·풀림 그림이 없다. 적을 겨눈 탄은 그대로.
func test_air_letter_fades_quietly() -> void:
	_setup("sejong")
	caster.combo_tap()
	_wait(0.5)
	assert_int(fired.size()).is_equal(1)
	var p := fired[0]
	p.set_physics_process(false)
	assert_bool(p.to_edge).is_false()
	assert_float(p.harm_time).is_greater(0.0)
	assert_float(p.harm_time).is_less(p.lifetime)
	p._age = p.lifetime * 0.9
	p._physics_process(0.001)
	assert_float(p.modulate.a).is_less(0.3)
	assert_float(p.modulate.r).is_less(0.5)
	p._age = p.lifetime
	assert_bool(RangedFeel.should_fizzle(p)).is_false()
	_setup("sejong")
	_foe(player.global_position + Vector2(0, -300))
	caster.combo_tap()
	_wait(0.5)
	assert_bool(fired[0].to_edge).is_true()
	assert_float(fired[0].harm_time).is_equal(0.0)


## 두 규칙이 겹칠 때: 빠른 칼(kit.quick_min_cycle 안엔 마무리 없음) + 보이는 적 없음(아낌). 둘 다 풀려야 넷째가 나가고, 그동안 찬 연타는 남는다.
func test_quick_cycle_and_empty_screen_together() -> void:
	AutoFinishData.get_default().on = false  # 손 탭만 본다
	_setup("sejong")
	EnemyAttack.clock = func() -> float: return now
	caster.kit = caster.kit.duplicate()
	caster.kit.quick_cards = 1.0
	var full := caster.kit.combo_hits
	caster.combo.streak = full
	caster.combo.finish_at = now  # 막 마무리를 냈다 + 화면이 빔
	caster.combo_tap()
	_wait(caster.kit.quick_min_cycle + 0.3)  # 박자는 지났지만 여전히 아무도 없다
	assert_int(winds.size()).is_equal(1)
	assert_bool(TapChain.finisher_armed(caster)).is_false()
	caster.combo_tap()
	_wait(1.0)
	assert_int(winds.size()).is_equal(2)
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_false()
	assert_int(caster.combo.streak).is_equal(full)
	_foe(player.global_position + Vector2(0, -300))  # 적은 보이지만 박자 안
	caster.combo.finish_at = now
	assert_bool(TapChain.finisher_armed(caster)).is_false()
	caster.combo_tap()
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_false()
	assert_int(caster.combo.streak).is_equal(full)  # 평타로 돌린 탭도 마무리 자리를 지킨다
	_wait(caster.kit.quick_min_cycle + 0.1)
	assert_bool(TapChain.finisher_armed(caster)).is_true()
	caster.combo_tap()
	_wait(0.2)
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_true()
