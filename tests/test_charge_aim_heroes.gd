extends GdUnitTestSuite
## 모으며 조준 넓히기 (사용자 2026-11-24 "모으면서도 다 싹"): 광개토 낙뢰·세종 성좌진·사임당 화폭을 실제 터치로 꾹 눌러 모으고 끌면
## 그 방향·자리가 중심, 끌지 않으면 예전 자동. 모으는 중 걷지 않고 (#125) 조준 표시는 성장 배율이 든 판정 그대로 (#95).

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const HEROES := ["gwanggaeto", "sejong", "shin_saimdang"]
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var enemies: Array = []


func _setup(id: String) -> void:
	enemies = []
	var hero: HeroData = load("res://data/heroes/%s.tres" % id)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	add_child(player)
	player.global_position = Vector2.ZERO
	player.facing = Vector2.RIGHT
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return enemies
	add_child(caster)
	caster.set_physics_process(false)
	ctrl = auto_free(TouchController.new())
	ctrl.player = player
	ctrl.skill_caster = caster


func after_test() -> void:
	for c in get_children():
		if c is Projectile or c is WaveRake or c is DamageZone:
			remove_child(c)
			c.free()
	EnemyAttack.active_windups = 0


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 9999
	e.health.current = 9999
	enemies.append(e)
	return e


func _touch(p: Vector2, t: float, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = pressed
	ctrl.handle_event(e, t)


func _drag(p: Vector2, t: float) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = p
	ctrl.handle_event(e, t)


func _step(t: float) -> void:
	caster.tick(DT, t)
	ChargeView.tick(caster, DT)  # 게임에선 SkillCaster._physics_process가 (조준 따라가기)
	ctrl._physics_process(DT)
	player.compute_velocity(DT)


## 꾹 눌러 모으고 (drag면 왼쪽으로 끌며) 놓는다. 그 뒤 박자 타격까지 돌린다.
func _charge_and_release(drag: bool) -> void:
	var at := Vector2(400, 900)
	_touch(at, 0.0, true)
	var t := 0.0
	while t < caster.kit.gesture_hold_threshold + 0.38:  # 모으기 시작 + 첫 마디 (12-08), 모은 양은 시작 시간과 상관없이 같게
		t += DT
		_step(t)
	assert_bool(caster.is_charging()).is_true()
	if drag:
		for i in 30:
			t += DT
			at = Vector2(400 - i * 5, 900)
			_drag(at, t)
			_step(t)
			assert_vector(player.walk_velocity()).is_equal(Vector2.ZERO)  # 끌기는 조준만 (#125)
		assert_bool(caster.aim.steered).is_true()
	else:
		for i in 30:
			t += DT
			_step(t)
		assert_bool(caster.aim.steered).is_false()
	_touch(at, t + DT, false)
	for i in 90:
		for n in get_children():
			if n is WaveRake and not n.is_queued_for_deletion():
				(n as WaveRake)._physics_process(DT)
		caster.tick(DT, t + DT * (i + 2))


func _hurt(e: Enemy) -> bool:
	return e.health.current < e.health.max


## 낙뢰: 끌면 끈 쪽 자리 둘레 적부터, 끌지 않으면 예전처럼 영웅에 가장 가까운 적부터 (벼락 1개 = 덜 모음).
func test_lightning_drag_picks_the_dragged_spot() -> void:
	_setup("gwanggaeto")
	var near_right := _enemy_at(Vector2(90, 0))
	var left := _enemy_at(Vector2(-240, 0))
	_charge_and_release(true)
	assert_bool(_hurt(left)).is_true()
	assert_bool(_hurt(near_right)).is_false()
	_setup("gwanggaeto")
	near_right = _enemy_at(Vector2(90, 0))
	left = _enemy_at(Vector2(-240, 0))
	_charge_and_release(false)
	assert_bool(_hurt(near_right)).is_true()  # 예전 자동


## 성좌진: 끌면 끈 쪽으로 별자리, 끌지 않으면 예전처럼 앞쪽 (조준 보정).
func test_constellation_drag_turns_the_stars() -> void:
	_setup("sejong")
	var left := _enemy_at(Vector2(-80, 0))
	var right := _enemy_at(Vector2(80, 0))
	_charge_and_release(true)
	assert_bool(_hurt(left)).is_true()
	assert_bool(_hurt(right)).is_false()


## 화폭: 끌면 화폭 가운데가 끈 쪽으로 옮겨 간다, 끌지 않으면 영웅 자리.
func test_canvas_drag_moves_the_scroll() -> void:
	_setup("shin_saimdang")
	var skill: CanvasSkill = player.hero.kit.charge
	# 적 자리는 진짜 맞는 끝에서 잡는다 (다 모은 반경 + 적 몸 + 여유 10): 패 0장이 26 첫 물결 크기(0.88배, 282px)로 커져 못 박은 자리(240·60)가 두 화폭 모두에 들었다 (패 v4).
	var edge := (ChargeView.scaled(skill) as CanvasSkill).radius_for(1.0) + HEAVY.body_radius + 10.0
	var left_at := Vector2(-edge, 0)
	var right_at := Vector2(edge - skill.steer_offset, 0)
	var far_left := _enemy_at(left_at)
	var near_right := _enemy_at(right_at)
	_charge_and_release(true)
	assert_bool(far_left.is_stunned()).is_true()
	assert_bool(near_right.is_stunned()).is_false()
	_setup("shin_saimdang")
	far_left = _enemy_at(left_at)
	near_right = _enemy_at(right_at)
	_charge_and_release(false)
	assert_bool(near_right.is_stunned()).is_true()
	assert_bool(far_left.is_stunned()).is_false()


## 조준 표시는 성장 배율이 든 사본으로 그린다 (발동과 같은 SkillGrowthData.scaled_def): 원 반경·선 폭 = 판정.
func test_aim_shape_uses_grown_values() -> void:
	CardFree.on = false  # 앞 스위트의 전장 차리기가 남긴 화면 끝 상한(340) 없이 자란 값을 잼
	CardFree.cap_all = false
	for id in HEROES:
		var d: SkillDef = (load("res://data/heroes/%s.tres" % id) as HeroData).kit.charge.duplicate()
		d.vfx_level = 6  # 큰 단계 (판정 1.3배)
		var g := SkillGrowthData.get_default()
		# 기술마다 제 곡선 (growth_size, 패 v4): 화폭은 단계로는 거의 안 크고 (283 = 320 × 0.886) 넓게 패로 화면 끝까지 커진다
		var k := g.size_for(d, d.vfx_level)
		var s := ChargeView.scaled(d)
		if d is LightningSkill:
			assert_float(FoeMark.circle(s as LightningSkill) + 20.0).is_equal_approx((d as LightningSkill).steer_by_wide[g.wide_cards(6)], 0.01)  # 제 배열 (steer_by_wide), 벼락 크기 배율은 안 곱함
		elif d is ConstellationSkill:
			assert_float((s as ConstellationSkill).line_width).is_equal_approx((d as ConstellationSkill).line_width * k, 0.01)
		elif d is CanvasSkill:
			assert_float((s as CanvasSkill).radius_for(1.0)).is_equal_approx((d as CanvasSkill).max_radius * k, 0.01)
			assert_float((s as CanvasSkill).radius_for(0.6)).is_equal_approx((g.scaled_def(d) as CanvasSkill).radius_for(0.6), 0.01)  # 시전과 같은 사본 = 조준 원이 맞는 넓이


## 그리기: 끌기 전엔 표시 없음 (자동), 끈 뒤엔 기술 모양 (오류 없이 실제 캔버스에서).
func test_aim_draws_after_drag() -> void:
	for id in HEROES:
		_setup(id)
		var at := Vector2(400, 900)
		_touch(at, 0.0, true)
		var t := 0.0
		for i in 30:  # 모으기 시작 0.45초 (12-08)
			t += DT
			_step(t)
		for i in 20:
			t += DT
			_drag(Vector2(400 - i * 6, 900), t)
			_step(t)
		caster.queue_redraw()
		await get_tree().process_frame
		assert_bool(caster.aim.steered).override_failure_message(id).is_true()
		caster.cancel_input()


## 화폭: 그린 조준 원(반경 + aim_edge_px) 안팎과 실제로 갇히는 적이 같다 (진짜로 시전, 0단계·끝 단계, 넓게 3장).
func test_canvas_circle_is_the_real_hit() -> void:
	CardFree.on = false
	CardFree.cap_all = false
	var soldier: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	for row: Array in [[0, 0.0], [7, 0.0], [3, 63.0]]:
		_setup("shin_saimdang")
		var d := player.hero.kit.charge.duplicate() as CanvasSkill
		d.vfx_level = row[0]
		d.max_radius += row[1]
		var grown := ChargeView.scaled(d) as CanvasSkill
		var ring := grown.radius_for(1.0) + grown.aim_edge_px
		var got := []
		for off: float in [-3.0, 3.0]:
			var e := _enemy_at(Vector2(ring + off, 0))
			e.data = soldier
			e.body_radius = soldier.body_radius
			got.append(e)
		var c := SkillContext.new()
		c.player = player
		c.world = self
		c.hit_stop_enabled = false
		c.enemy_source = func() -> Array: return enemies
		var cast_def := SkillGrowthData.get_default().scaled_def(d)
		c.skill = cast_def
		cast_def.cast(c, 1.0)
		assert_bool((got[0] as Enemy).is_stunned()).override_failure_message("원 안인데 안 갇힘 %s" % [row]).is_true()
		assert_bool((got[1] as Enemy).is_stunned()).override_failure_message("원 밖인데 갇힘 %s" % [row]).is_false()
