extends GdUnitTestSuite
## 원거리 회피 = 튕겨내기 (사용자 2026-12-05 '다'): 내닫으며 적 탄을 몸으로 피하면 그 탄이 쏜 적에게 되날아가고,
## 반격 시간·둘레 휘청은 근접 회피에만 열린다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ARCHER := preload("res://data/enemies/archer.tres")
const ELITE := preload("res://data/enemies/waegun_elite.tres")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster


func before_test() -> void:
	EnemyAttack.active_windups = 0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	caster = SkillCaster.new()
	caster.name = "SkillCaster"
	caster.player = player
	caster.kit = HERO.kit
	player.add_child(caster)
	add_child(player)
	player.global_position = Vector2.ZERO


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _enemy(data: EnemyData, pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	e.target = player
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	return e


func _arrow(shooter: Enemy, pos: Vector2, dir: Vector2) -> EnemyArrow:
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.direction = dir
	a.setup(player, pos, ARCHER.attack)
	a.shooter = shooter
	add_child(a)
	return a


func _deflects() -> Array:  # 앞 시험에서 끝나 지워질 차례인 것은 뺀다
	return get_children().filter(func(c: Node) -> bool: return c is ArrowDeflect and not c.is_queued_for_deletion())


func test_ranged_evade_opens_no_counter_but_melee_does() -> void:
	player.register_evade(false, true)
	assert_float(caster.counter_time_left()).is_equal(0.0)
	player.register_evade(false, false)
	assert_float(caster.counter_time_left()).is_greater(0.0)


func test_dashing_through_arrow_sends_it_back_to_the_shooter() -> void:
	var archer := _enemy(ARCHER, Vector2(400, 0))
	var hp0 := archer.health.current
	var a := _arrow(archer, Vector2(60, 0), Vector2.LEFT)
	player.request_dash(Vector2.UP)
	var gone := false
	for i in 12:
		if a.step(DT):
			gone = true
			break
	assert_bool(gone).is_true()  # 탄은 튕겨 나가며 사라짐
	assert_int(player.health.current).is_equal(player.health.max)
	assert_float(caster.counter_time_left()).is_equal(0.0)
	var ds := _deflects()
	assert_int(ds.size()).is_equal(1)
	var d := ds[0] as ArrowDeflect
	for i in 120:
		if not is_instance_valid(d) or d.step(DT):
			break
	assert_int(hp0).is_greater(ARCHER.attack.damage)
	assert_bool(archer.health.is_alive()).is_false()  # 졸병 궁수는 한 방 (12-09 A, DeflectChain)


func test_hard_shooter_takes_half() -> void:
	var d := ArrowDeflect.get_default()
	var trash := _enemy(ARCHER, Vector2(300, 0))
	var elite := _enemy(ELITE, Vector2(300, 100))
	assert_int(ArrowDeflect.damage_for(12, trash, d)).is_equal(12)
	var chunk := 0 if ArrowDeflect.is_mid(elite) else roundi(elite.health.max * d.hard_frac)  # 정예만 큰 몫 (12-09), 중간 우두머리는 없음 (12-10)
	assert_int(ArrowDeflect.damage_for(12, elite, d)).is_equal(maxi(roundi(12 * d.elite_mult), chunk))
	var bow := _enemy(preload("res://data/enemies/gu_khitan_bow.tres"), Vector2(300, 200))  # 순수 정예
	assert_int(ArrowDeflect.damage_for(12, bow, d)).is_equal(maxi(roundi(12 * d.elite_mult), roundi(bow.health.max * d.hard_frac)))
	assert_int(ArrowDeflect.damage_for(12, null, d)).is_equal(12)


func test_shooter_gone_fades_without_hitting() -> void:
	var archer := _enemy(ARCHER, Vector2(400, 0))
	var a := _arrow(archer, Vector2(60, 0), Vector2.LEFT)
	player.request_dash(Vector2.UP)
	for i in 12:
		if a.step(DT):
			break
	var ds := _deflects()
	assert_int(ds.size()).is_equal(1)
	var d := ds[0] as ArrowDeflect
	archer.free()
	var done := false
	for i in 60:
		if d.step(DT):
			done = true
			break
	assert_bool(done).is_true()
	assert_bool(d.hit_done).is_false()


func test_deflect_art_is_not_red() -> void:
	var d := ArrowDeflect.get_default()
	assert_float(d.color.r - maxf(d.color.g, d.color.b)).is_less(0.3)
	assert_float(d.shadow.r).is_less(0.2)


## 일제 사격 한 묶음에서는 volley_cap발까지만 되날린다 (검토: 5발을 한 번에 피하면 5발 다 되날아가 잡몹이 녹던 것).
func test_volley_cap() -> void:
	ArrowDeflect.reset()
	var cap := ArrowDeflect.get_default().volley_cap
	assert_int(cap).is_greater(0)
	for i in cap:
		assert_bool(ArrowDeflect.volley_ok("v1", cap)).is_true()
	assert_bool(ArrowDeflect.volley_ok("v1", cap)).is_false()
	assert_bool(ArrowDeflect.volley_ok("v2", cap)).is_true()
	assert_bool(ArrowDeflect.volley_ok("", cap)).is_true()
	ArrowDeflect.reset()
	var src := FileAccess.get_file_as_string("res://tests/sim_world.gd")
	assert_bool(src.contains("ArrowDeflect")).is_true()  # 손으로 굴리는 시뮬도 튕겨낸 탄을 굴린다
