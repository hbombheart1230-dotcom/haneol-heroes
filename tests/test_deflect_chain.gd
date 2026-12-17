extends GdUnitTestSuite
## 튕겨내기 처치·사슬 (사용자 12-09 A, DeflectChain): 졸병 쏜 적은 한 방, 단단한 적은 elite_mult, 맞힌 뒤 chain_radius 안
## 다른 원거리 적에게 chain_count번 이어 날아감 (우두머리·근접·먼 적 빼고), 맞은 적 휘청, 내닫는 중엔 탄 받는 거리 덤.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ARCHER := preload("res://data/enemies/archer.tres")
const BOW_ELITE := preload("res://data/enemies/gu_khitan_bow.tres")
const MELEE := preload("res://data/enemies/chaser.tres")
const MELEE_ELITE := preload("res://data/enemies/waegun_elite.tres")
const BOW_MID := preload("res://data/enemies/khitan_bow_captain.tres")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0

var player: Player


func before_test() -> void:
	EnemyAttack.active_windups = 0
	ArrowDeflect.reset()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	var caster := SkillCaster.new()
	caster.name = "SkillCaster"
	caster.player = player
	caster.kit = HERO.kit
	player.add_child(caster)
	add_child(player)
	player.global_position = Vector2.ZERO


func after_test() -> void:
	EnemyAttack.active_windups = 0
	ArrowDeflect.reset()


func _enemy(data: EnemyData, pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	e.target = player
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	return e


func _live() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c is ArrowDeflect and not c.is_queued_for_deletion())


## 내닫아 탄을 튕기고, 생긴 획(이음 포함)이 모두 끝날 때까지 굴린다. 반환: 만들어진 획 수.
func _deflect_from(shooter: Enemy) -> int:
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.direction = Vector2.LEFT
	a.setup(player, Vector2(60, 0), ARCHER.attack)
	a.shooter = shooter
	add_child(a)
	player.request_dash(Vector2.UP)
	for i in 12:
		if a.step(DT):
			break
	var made := {}
	for i in 400:
		var ds := _live()
		if ds.is_empty():
			break
		for d: ArrowDeflect in ds:
			made[d.get_instance_id()] = true
			if d.step(DT):
				d.queue_free()
	return made.size()


func test_data_is_on() -> void:
	var d := ArrowDeflect.get_default()
	assert_bool(d.grunt_kill).is_true()
	assert_int(d.chain_count).is_equal(4)
	assert_float(d.chain_radius).is_equal(360.0)
	assert_float(d.chain_stagger).is_equal(1.0)
	assert_float(d.hard_stagger).is_equal(1.5)
	assert_float(d.hard_frac).is_greater(0.0)
	assert_bool(d.chain_melee).is_true()
	assert_float(d.elite_mult).is_equal(1.0)
	assert_float(d.dash_catch_px).is_greater(0.0)
	assert_float(d.color.r - maxf(d.color.g, d.color.b)).is_less(0.3)  # 쇠빛 흰색, 빨강 아님


func test_damage_on_kills_grunt_not_elite() -> void:
	var d := ArrowDeflect.get_default()
	var g := _enemy(ARCHER, Vector2(300, 0))
	var el := _enemy(BOW_ELITE, Vector2(300, 100))
	assert_int(DeflectChain.damage_on(g, 15, d)).is_greater_equal(g.health.current)
	assert_int(DeflectChain.damage_on(el, 7, d)).is_equal(7)
	assert_int(ArrowDeflect.damage_for(12, el, d)).is_equal(roundi(el.health.max * d.hard_frac))  # 정예: 최대 체력의 몫
	var boss_data := BOW_ELITE.duplicate() as EnemyData
	boss_data.is_boss = true
	var boss := _enemy(boss_data, Vector2(0, 300))
	assert_int(ArrowDeflect.damage_for(12, boss, d)).is_equal(roundi(12 * d.elite_mult))  # 우두머리는 몫 없음


func test_pick_next_rules() -> void:
	var near := _enemy(ARCHER, Vector2(100, 0))
	var nearer_melee := _enemy(MELEE, Vector2(50, 0))
	var far := _enemy(ARCHER, Vector2(400, 0))
	var boss_data := ARCHER.duplicate() as EnemyData
	boss_data.is_boss = true
	var boss := _enemy(boss_data, Vector2(30, 0))
	var list := [near, nearer_melee, far, boss]
	assert_object(DeflectChain.pick_next(list, Vector2.ZERO, 260.0, [])).is_same(near)
	assert_object(DeflectChain.pick_next(list, Vector2.ZERO, 260.0, [near.get_instance_id()])).is_null()
	assert_bool(DeflectChain.is_ranged(near)).is_true()
	assert_bool(DeflectChain.is_ranged(nearer_melee)).is_false()
	assert_object(DeflectChain.pick_next(list, Vector2.ZERO, 260.0, [near.get_instance_id()], true)).is_same(nearer_melee)  # 원거리 없으면 근접 졸병
	var el := _enemy(MELEE_ELITE, Vector2(40, 0))
	assert_bool(DeflectChain.is_ranged(el)).is_false()
	assert_object(DeflectChain.pick_next([el], Vector2.ZERO, 260.0, [], true)).is_null()  # 근접 정예는 안 튐
	var inv := _enemy(ARCHER, Vector2(20, 0))
	inv.phase_invuln = 1.0
	assert_object(DeflectChain.pick_next([inv], Vector2.ZERO, 260.0, [])).is_null()  # 무적 틈엔 안 튐


func test_grunt_shooter_dies_and_chain_hits_two_more() -> void:
	var shooter := _enemy(ARCHER, Vector2(400, 0))
	var b := _enemy(ARCHER, Vector2(400, 150))
	var c := _enemy(ARCHER, Vector2(400, 300))
	var out_of_reach := _enemy(ARCHER, Vector2(400, 1200))
	var made := _deflect_from(shooter)
	assert_int(made).is_equal(3)  # 처음 획 + 이음 둘
	assert_bool(shooter.health.is_alive()).is_false()
	assert_bool(b.health.is_alive()).is_false()
	assert_bool(c.health.is_alive()).is_false()
	assert_bool(out_of_reach.health.is_alive()).is_true()


func test_chain_stops_at_count() -> void:
	var shooter := _enemy(ARCHER, Vector2(400, 0))
	var others: Array[Enemy] = []
	for i in 4:
		others.append(_enemy(ARCHER, Vector2(400 + 60 * (i + 1), 0)))
	_deflect_from(shooter)
	var alive := others.filter(func(e: Enemy) -> bool: return e.health.is_alive()).size()
	assert_int(alive).is_equal(4 - ArrowDeflect.get_default().chain_count)


func test_elite_takes_chunk_and_staggers() -> void:
	var el := _enemy(BOW_ELITE, Vector2(400, 0))
	var hp0 := el.health.current
	_deflect_from(el)
	assert_bool(el.health.is_alive()).is_true()
	assert_int(el.health.current).is_less(hp0)
	assert_bool(EnemyHits.is_armored(el)).is_true()  # 정예라도
	assert_bool(el.reaction.is_staggered()).is_true()  # 실제로 묶임
	assert_float(el.reaction.stagger_left).is_greater(ArrowDeflect.get_default().hard_stagger - 0.1)  # 1.5초


## 지휘관(중간 우두머리)은 묶지 않는다 (12-10 메인): 큰 몫 없음, 경직 0, 공격 안 끊김 (그림만 움찔).
func test_mid_boss_flinches_only() -> void:
	var d := ArrowDeflect.get_default()
	var mid := _enemy(BOW_MID, Vector2(400, 0))
	assert_bool(ArrowDeflect.is_mid(mid)).is_true()
	assert_bool(ArrowDeflect.is_mid(_enemy(BOW_ELITE, Vector2(400, 300)))).is_false()
	var hp0 := mid.health.current
	var cd0: float = mid.attack.get("_cooldown")
	var st0: int = mid.attack.state
	_deflect_from(mid)
	assert_bool(mid.health.is_alive()).is_true()
	assert_int(hp0 - mid.health.current).is_less(roundi(mid.health.max * d.hard_frac))  # 20% 덩어리 없음
	assert_float(mid.reaction.stagger_left).is_equal(0.0)  # 묶임 없음
	assert_bool(mid.reaction.is_staggered()).is_false()
	assert_float(mid.attack.get("_cooldown")).is_equal(cd0)  # 공격 안 끊김 (끊기면 쿨이 새로 붙음)
	assert_int(mid.attack.state).is_equal(st0)



func test_dash_catches_wider() -> void:
	var shooter := _enemy(ARCHER, Vector2(400, 0))
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	a.direction = Vector2.LEFT
	a.setup(player, Vector2(200, 0), ARCHER.attack)
	a.shooter = shooter
	add_child(a)
	assert_float(a._catch()).is_equal(0.0)
	player.request_dash(Vector2.UP)
	assert_float(a._catch()).is_equal(ArrowDeflect.get_default().dash_catch_px)


func test_shielded_grunt_still_dies() -> void:  # 독립 검토: 정면 방패 배율(0.3)이면 damage로는 남았다 → kill()
	var g := _enemy(ARCHER, Vector2(400, 0))
	g.health.modifiers[HealthActionType.Enum.NONE] = HealthModifier.new(0, 0.3)
	g.health.modifiers[HealthActionType.Enum.KINETIC] = HealthModifier.new(0, 0.3)
	DeflectChain.after_hit(g, Vector2.ZERO, ArrowDeflect.get_default())
	assert_bool(g.health.is_alive()).is_false()


func test_decoy_is_not_a_chain_target() -> void:
	var real := _enemy(ARCHER, Vector2(600, 0))
	var fake := _enemy(ARCHER, Vector2(100, 0))
	fake.set_meta(EnemyClones.DECOY, real)
	assert_object(DeflectChain.pick_next([fake], Vector2.ZERO, 360.0, [], true)).is_null()
