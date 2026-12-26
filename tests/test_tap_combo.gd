extends GdUnitTestSuite
## 탭 연타 (A안): 제자리 탭 = 평타 한 타 (근접 1·2·3타), 넷째 탭 = tap 기술 마무리 (피해 배율·짧은 쿨타임),
## 너무 빠른 탭은 기억, 연계는 시간 안에만, 반격·대시 연계 우선은 그대로, 세종은 원거리 연사.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SEJONG := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var attack: AutoAttack
var casts: Array = []
var swings: Array = []
var shots := [0]
var now: float = 0.0


func _setup(hero: HeroData) -> void:
	casts = []
	swings = []
	shots = [0]
	now = 0.0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	attack = AutoAttack.new()
	attack.name = "AutoAttack"
	attack.player = player
	attack.data = hero.attack.duplicate()
	attack.data.melee_delay = 0.0  # 칼이 닿는 지연 없이 바로 (판정만 본다)
	attack.data.release_delay = 0.0
	attack.projectile_scene = PROJECTILE_SCENE
	attack.projectile_parent = self
	player.add_child(attack)
	add_child(player)
	attack.set_physics_process(false)
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.enemy_source = func() -> Array: return []
	caster.hit_stop_enabled = false
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_cast.connect(func(s: SkillCaster.Slot, _h: int) -> void: casts.append(s))
	caster.auto_attack()  # 자동 평타 신호 연결
	attack.melee_windup.connect(func(_d: Vector2) -> void: swings.append(attack.chain_step))
	attack.projectile_fired.connect(func(_p: Projectile) -> void: shots[0] += 1)


func _wait(seconds: float) -> void:
	var n := ceili(seconds / DT)
	for i in n:
		now += DT
		attack.tick(DT, [])
		caster.tick(DT, now)


func _tap() -> void:
	caster.gesture_down(0, Vector2(100, 100), now)
	_wait(DT)
	caster.gesture_up(0, now)


func test_combo_logic() -> void:
	var c := TapCombo.new()
	var d := BasicAttackData.new()  # chain_len 3, 첫 동작 1
	assert_int(c.decide(3, true, true)).is_equal(TapCombo.Action.HIT)
	assert_int(c.on_hit(3, d)).is_equal(1)
	assert_int(c.on_hit(3, d)).is_equal(2)
	assert_int(c.on_hit(3, d)).is_equal(3)
	assert_int(c.decide(3, true, true)).is_equal(TapCombo.Action.FINISH)
	assert_int(c.decide(3, true, false)).is_equal(TapCombo.Action.HIT)  # 마무리 쿨타임 중: 평타
	assert_int(c.on_hit(3, d)).is_equal(1)  # 동작은 다시 1타
	assert_int(c.streak).is_equal(1)  # 연타 수도 다시 1 (마무리가 아무 때나 나오지 않게)
	assert_int(c.decide(3, false, false)).is_equal(TapCombo.Action.BUFFERED)
	c.tick(2.0, 1.2)
	assert_int(c.streak).is_equal(0)  # 연계 끊김


func test_finisher_def_scales_damage_only() -> void:
	var d: SkillDef = YI.kit.tap
	var base := int(d.get("damage"))
	var s := TapCombo.scaled_def(d, 0.6)
	assert_object(s).is_not_same(d)
	assert_int(s.get("damage")).is_equal(roundi(int(d.get("damage")) * 0.6))
	assert_float(s.get("radius")).is_equal(d.get("radius"))
	assert_float(s.cooldown).is_equal(d.cooldown)
	assert_int(d.get("damage")).is_equal(base)  # 원본(강화 대상)은 그대로
	assert_object(TapCombo.scaled_def(d, 1.0)).is_same(d)


## 탭 셋 = 근접 1·2·3타 (셋째 강타), 넷째 = 해룡참 마무리, 쿨타임은 절반.
func test_four_taps_hit_hit_heavy_finisher() -> void:
	_setup(YI)
	assert_float(caster.tap_gap()).is_equal_approx(YI.attack.melee_interval * YI.attack.step_gap_mults[0], 0.001)
	for i in 3:
		_tap()
		_wait(caster.tap_gap() + 0.12)  # 타별 박자 (빠름·빠름·묵직) + 3타 모으기
	assert_array(swings).is_equal([1, 2, 3])
	assert_array(casts).is_empty()
	_tap()
	assert_array(casts).is_equal([SkillCaster.Slot.TAP])
	assert_float(caster.cooldown_ratio(SkillCaster.Slot.TAP)).is_less_equal(YI.kit.combo_finisher_cd_ratio + 0.01)


## 너무 빠른 탭은 기억했다가 나가고, 그래도 손 평타는 최소 간격보다 빨리 나가지 않는다.
func test_fast_taps_are_buffered_and_rate_capped() -> void:
	_setup(YI)
	_tap()
	_wait(caster.tap_gap() - 0.15)
	_tap()  # 아직 이르다: 기억
	assert_int(swings.size()).is_equal(1)
	assert_bool(caster.combo.has_buffer()).is_true()
	_wait(0.2)
	assert_int(swings.size()).is_equal(2)
	for i in 20:  # 미친 듯이 연타해도
		_tap()
	assert_int(swings.size()).is_less_equal(2 + ceili(21 * DT / caster.tap_gap()) + 1)


func test_combo_breaks_after_window() -> void:
	_setup(YI)
	_tap()
	_wait(caster.tap_gap() + 0.12)
	_tap()
	_wait(YI.kit.combo_window + 0.1)
	_tap()
	assert_int(caster.combo.streak).is_equal(1)  # 처음부터
	assert_int(swings[-1]).is_equal(1)


## 반격 시간은 여전히 최우선 (연타 중이어도).
func test_counter_still_wins() -> void:
	_setup(YI)
	_tap()
	_wait(caster.tap_gap() + 0.12)
	caster.on_evade()
	_tap()
	assert_array(casts).is_equal([SkillCaster.Slot.COUNTER])


## 너무 빨라서 기억해 둔 탭도, 그 사이 반격 시간이 열리면 평타·마무리가 아니라 반격으로 나간다.
func test_buffered_tap_yields_to_counter() -> void:
	_setup(YI)
	_tap()
	_tap()  # 간격 안: 기억됨
	assert_bool(caster.combo.has_buffer()).is_true()
	caster.on_evade()
	_wait(caster.tap_gap())
	assert_array(casts).is_equal([SkillCaster.Slot.COUNTER])
	assert_bool(caster.combo.has_buffer()).is_false()
	assert_int(swings.size()).is_equal(1)  # 기억된 탭이 평타로 새지 않음


## 세종: 탭 = 글자 던지기 연사, 넷째 = 정음진.
func test_sejong_taps_throw_then_finish() -> void:
	_setup(SEJONG)
	var seen: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())  # 보이는 적이 있어야 넷째가 나간다 (AimKeep)
	add_child(seen)
	seen.set_physics_process(false)
	seen.global_position = Vector2(1000, 0)
	caster.enemy_source = func() -> Array: return [seen]
	assert_bool(SEJONG.kit.ranged_taps).is_true()
	for i in 3:
		_tap()
		_wait(caster.tap_gap() + 0.12)
	assert_int(shots[0]).is_greater_equal(0)  # 적이 없으면 던지는 동작만 (헛손)
	assert_int(caster.combo.streak).is_equal(3)
	_tap()
	assert_array(casts).is_equal([SkillCaster.Slot.TAP])


func test_whiff_swing_without_enemies_counts() -> void:
	_setup(YI)
	_tap()
	assert_int(swings.size()).is_equal(1)
	assert_int(caster.combo.streak).is_equal(1)


## 4타 자동(AutoFinishData, 12-08)을 끄면 예전처럼 자동 평타는 셈에 안 든다 (켬은 test_auto_finisher).
func test_auto_hits_do_not_count_by_default() -> void:
	_setup(YI)
	assert_bool(YI.kit.combo_auto_counts).is_false()
	var af := AutoFinishData.get_default()
	var keep := af.on
	af.on = false
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = Vector2(40, 0)
	attack.tick(DT, [e])  # 자동 근접
	af.on = keep
	assert_int(swings.size()).is_equal(1)
	assert_int(caster.combo.streak).is_equal(0)


## 사용자 판 (07f0d8f): "4타 스킬이 아무 때나 나온다". 마무리 쿨타임 중 넷째 탭은 1타로 나가는데 연타 수가 3에 남아,
## 쿨타임이 풀리면 1타 하나 뒤 탭이 바로 마무리였다. 마무리는 1·2·3을 새로 이은 뒤에만.
## (순신·광개토는 이제 마무리가 쿨타임과 따로라 이 길이 없다 — 쿨타임을 따르는 영웅(세종·사임당)의 규칙으로 잰다.)
func test_finisher_needs_a_fresh_1_2_3_after_a_cooldown_hit() -> void:
	_setup(YI)
	caster.kit = YI.kit.duplicate()
	caster.kit.combo_finisher_free = false
	for i in 3:
		_tap()
		_wait(caster.tap_gap() + 0.12)
	caster._cd[SkillCaster.Slot.TAP] = 0.5  # 마무리 쿨타임이 아직 남음
	_tap()  # 넷째 탭 = 1타
	assert_array(casts).is_empty()
	assert_int(swings[-1]).is_equal(1)
	assert_int(caster.combo.streak).is_equal(1)  # 1타부터 다시 센다
	_wait(0.6)  # 쿨타임 풀림 (연계 시간 안)
	_tap()
	assert_array(casts).is_empty()  # 2타 (예전엔 여기서 해룡참)
	assert_int(swings[-1]).is_equal(2)


## 1·2·3타 뒤 다른 기술(모으기 해일검기)이나 내닫기를 썼으면 연타는 처음부터 (다음 탭이 마무리로 새지 않게).
func test_other_skill_or_dash_resets_the_chain() -> void:
	_setup(YI)
	for i in 3:
		_tap()
		_wait(caster.tap_gap() + 0.12)
	caster.cast(SkillCaster.Slot.CHARGE, 1.0)
	_wait(0.3)
	_tap()
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_false()
	assert_int(caster.combo.streak).is_equal(1)
	for i in 2:
		_wait(caster.tap_gap() + 0.12)
		_tap()
	_wait(caster.tap_gap() + 0.12)
	player.dash_started.emit(Vector2.RIGHT)
	_tap()
	assert_bool(casts.has(SkillCaster.Slot.TAP)).is_false()
	assert_int(caster.combo.streak).is_equal(1)


## 0인 피해 수치는 '꺼진 효과'다: 배율(긴 내닫기 2배 등)이 걸려도 1이 되어 켜지면 안 된다.
## (켜지면 발묵이 3초 뒤에야 발동을 알려 첫 판 안내가 3초 늦게 넘어가고, 피해 1 터짐이 생겼다.)
func test_scaling_keeps_a_switched_off_damage_off() -> void:
	var bleed := (load("res://data/heroes/shin_saimdang.tres") as HeroData).kit.dash.duplicate() as InkBleedSkill
	bleed.finale_damage = 0
	var big := TapCombo.scaled_def(bleed, 2.0) as InkBleedSkill
	assert_int(big.finale_damage).is_equal(0)
	assert_int(big.damage).is_equal(bleed.damage * 2)
	var small := TapCombo.scaled_def(bleed, 0.1) as InkBleedSkill
	assert_int(small.finale_damage).is_equal(0)
	assert_int(small.damage).is_equal(1)  # 켜진 피해는 최소 1



## 광개토 3타 (사용자 12-15 "1타 2타 중 뺄 거 골라 줘" → 1타 뺌): 2타·3타(강타) 뒤 셋째 탭이 1번 기술, 다른 영웅은 4타 그대로.
func test_gwanggaeto_combo_skips_first_step() -> void:
	var gw := load("res://data/heroes/gwanggaeto.tres") as HeroData
	assert_int(gw.kit.combo_hits).is_equal(2)
	var c := TapCombo.new()
	assert_int(c.on_hit(gw.kit.combo_hits, gw.attack)).is_equal(2)
	assert_int(c.on_hit(gw.kit.combo_hits, gw.attack)).is_equal(3)  # 강타 (chain_len)
	assert_int(c.decide(gw.kit.combo_hits, true, true)).is_equal(TapCombo.Action.FINISH)
	c.on_finish()
	assert_int(c.on_hit(gw.kit.combo_hits, gw.attack)).is_equal(2)  # 마무리 뒤 다시 2타부터
	assert_int(AutoAttack.next_chain_step(3, 0.1, gw.attack)).is_equal(2)  # 자동 평타도 2·3 순환
	assert_int(AutoAttack.next_chain_step(2, 9.0, gw.attack)).is_equal(2)  # 끊기면 첫 동작 = 2타
	for id in ["yi_sun_sin", "sejong", "shin_saimdang"]:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_int(h.kit.combo_hits).override_failure_message(id).is_equal(3)
		assert_int(h.attack.chain_first_step).override_failure_message(id).is_equal(1)
