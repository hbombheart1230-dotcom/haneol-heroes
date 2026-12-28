class_name StormShadowWorld
extends GdUnitTestSuite
## 칼바람 그림자 시험 공통 자리 (test_storm_shadow·test_storm_shadow_input): 진짜 순신·SkillCaster·TouchController·PlayerView를 세우고
## 게임과 같은 차례로 한 틱씩 손으로 굴린다. 시험은 없음.

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const SHADOW_GROUP := &"yi_storm_shadow"
const DT := 1.0 / 60.0
const AT := Vector2(400, 900)

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var view: PlayerView
var enemies: Array = []
var now := 0.0


func before_test() -> void:
	enemies = []
	now = 0.0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = HERO.duplicate()
	player.hero.kit = HERO.kit.duplicate()
	player.hero.kit.charge = HERO.kit.charge.duplicate()
	add_child(player)
	player.global_position = Vector2.ZERO
	player.facing = Vector2.UP
	caster = SkillCaster.new()
	caster.name = "SkillCaster"
	caster.player = player
	caster.kit = player.hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return enemies
	player.add_child(caster)
	caster.set_physics_process(false)
	view = PlayerView.new()
	view.name = "PlayerView"
	view.player = player
	player.add_child(view)
	view.set_physics_process(false)
	ctrl = auto_free(TouchController.new())
	ctrl.player = player
	ctrl.skill_caster = caster


func after_test() -> void:
	for c in get_children():
		if c is YiWaterPath or c is Projectile or c.is_in_group(SHADOW_GROUP):
			c.free()


func _storm() -> BladeStormSkill:
	return caster.kit.charge as BladeStormSkill


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 99999
	e.health.current = 99999
	enemies.append(e)
	return e


func _taken(e: Enemy) -> int:
	return e.health.max - e.health.current


## 다 모은 한 번의 적 하나당 총 피해: 잔 칼이 모두 닿는 졸병 하나 (BladeStormSkill.cast와 같은 셈 — 장 단계 배율·칼마다 나눔·졸병 몫을 칼마다 반올림).
func _full() -> int:
	var s := BladeStormStages.apply(_storm())
	var m := s.charge_scaling.damage_mult(1.0, s.vfx_level)
	var dmg := s.charge_scaling.damage_at(roundi(s.min_damage * m), roundi(s.max_damage * m), 1.0)
	var smalls := maxi(s.cut_count(1.0) - 1 - maxi(s.extra_cuts, 0), 1)
	var small := maxi(roundi(dmg * (1.0 - s.final_share) / float(smalls)), 1)
	var last := maxi(dmg - small * smalls, 1)
	return maxi(roundi(small * s.crowd_k), 1) * (s.cut_count(1.0) - 1) + maxi(roundi(last * s.crowd_k), 1)  # 세운 적은 졸병: 졸병 몫


## 게임처럼 한 틱: 터치 → 영웅 → 늦은 칼(TickDelay) → 기술. stick이 있으면 터치 대신 그 스틱.
func _tick(stick: Variant = null) -> void:
	now += DT
	if stick is Vector2:
		player.set_move_input(stick)
	else:
		ctrl._physics_process(DT)
	player.global_position += player.compute_velocity(DT) * DT
	for n in player.get_children():
		if n is TickDelay:
			(n as TickDelay).tick(DT)
	caster.tick(DT, now)


func _ticks(n: int, stick: Variant = null) -> void:
	for i in n:
		_tick(stick)


func _seconds(s: float, stick: Variant = null) -> void:
	_ticks(ceili(s / DT), stick)


func _cast() -> SkillRun:
	return caster.cast(SkillCaster.Slot.CHARGE, 1.0)


## 시전하고 손을 뗀 채 조금 있다가 오른쪽으로 걸어 나감.
func _cast_and_walk() -> SkillRun:
	var run := _cast()
	_ticks(6, Vector2.ZERO)
	_ticks(3, Vector2.RIGHT)
	return run


func _touch(i: int, p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = pressed
	ctrl.handle_event(e, now)


func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	ctrl.handle_event(e, now)


func _planted() -> bool:
	return player.stand_left > 0.0 and player.is_invulnerable()


func _shadows() -> Array:
	return get_tree().get_nodes_in_group(SHADOW_GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


## 아직 베는 그림자 (흩어지는 중인 것 빼고).
func _slashing() -> Array:
	return _shadows().filter(func(n: Node) -> bool: return not n.call("is_fading"))
