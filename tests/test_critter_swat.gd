extends GdUnitTestSuite
## 우두머리급의 한 방이 풀벌레를 지운다 (CritterSwat, 사용자 2026-12-01 "대장이 나비를 죽여 줘 — 한 방에 두세 개씩").

const HERO := preload("res://data/heroes/shin_saimdang.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var _t := [0.0]


func before_test() -> void:
	EnemyAttack.clock = func() -> float: return _t[0]


func after_test() -> void:
	EnemyAttack.clock = Callable()
	CritterSwat.reset()
	for n in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		n.free()


func _foe(path: String) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load(path)
	add_child(e)
	e.set_physics_process(false)
	return e


func _critters(n: int, at: Vector2, swat: int) -> Array:
	var out: Array = []
	for i in n:
		var c := SummonCritter.new()
		c.swat_max = swat
		c.add_to_group(CritterSkill.GROUP)
		add_child(c)
		c.set_physics_process(false)
		c.global_position = at + Vector2(i * 10, 0)
		out.append(c)
	return out


func test_data_value() -> void:
	var d := HERO.kit.tap as CritterSkill
	assert_int(d.boss_swat_max).is_equal(3)
	assert_int(d.boss_shake_max).is_equal(2)
	assert_float(d.boss_shake_every).is_equal(1.5)
	assert_object(d.swat_vfx).is_not_null()


## 털기: 우두머리급 공격마다 몸 둘레(몸 반경 + 여유) 안 풀벌레를 가까운 것부터 2마리까지, 한 방 몫과 따로. 둘레 밖은 그대로.
func test_shake_takes_two_from_the_body_separately() -> void:
	var boss := _foe("res://data/enemies/waegun_commander.tres")
	boss.global_position = Vector2.ZERO
	var r := boss.body_radius * boss.size_mult
	var near := _critters(3, Vector2(r * 0.5, 0), 3)
	for c: SummonCritter in near:
		c.shake_max = 2
	var far := _critters(1, Vector2(r + 400.0, 0), 3)
	(far[0] as SummonCritter).shake_max = 2
	_t[0] = 7.0
	assert_int(CritterSwat.shake(boss)).is_equal(2)
	assert_int(CritterSwat.shake(boss)).is_equal(0)  # 같은 공격
	var all_in := func(_p: Vector2) -> bool: return true
	assert_int(CritterSwat.swat(boss, all_in)).is_equal(2)  # 한 방 몫은 따로 (남은 가까운 하나 + 먼 하나)
	var trash := _foe("res://data/enemies/waegun_soldier.tres")
	_t[0] = 8.0
	assert_int(CritterSwat.shake(trash)).is_equal(0)


## 한 방에 가까운 것부터 최대 수만, 같은 한 방(같은 시각)에 함께 터지는 장판도 그 몫을 나눠 쓴다, 다음 한 방은 다시.
func test_boss_hit_removes_up_to_the_cap_per_hit() -> void:
	var boss := _foe("res://data/enemies/waegun_commander.tres")
	boss.global_position = Vector2.ZERO
	var cs := _critters(5, Vector2(50, 0), 3)
	var all_in := func(_p: Vector2) -> bool: return true
	_t[0] = 1.0
	assert_int(CritterSwat.swat(boss, all_in)).is_equal(3)
	var gone := cs.filter(func(c: SummonCritter) -> bool: return c.is_queued_for_deletion())
	assert_int(gone.size()).is_equal(3)
	assert_bool((cs[0] as SummonCritter).is_queued_for_deletion()).is_true()  # 가까운 것부터
	assert_bool((cs[4] as SummonCritter).is_queued_for_deletion()).is_false()
	assert_int(CritterSwat.swat(boss, all_in)).is_equal(0)  # 같은 한 방 (장판)
	_t[0] = 2.0
	assert_int(CritterSwat.swat(boss, all_in)).is_equal(2)


## 정적 상태는 reset으로 비워진다 (시뮬 BossSim.reset_globals도 부른다): 같은 시각의 몫이 다음 판으로 새지 않는다.
func test_reset_clears_budget_and_total() -> void:
	var boss := _foe("res://data/enemies/waegun_commander.tres")
	_critters(4, Vector2(50, 0), 3)
	var all_in := func(_p: Vector2) -> bool: return true
	_t[0] = 3.0
	assert_int(CritterSwat.swat(boss, all_in)).is_equal(3)
	assert_int(CritterSwat.total).is_greater_equal(3)
	BossSim.reset_globals()
	EnemyAttack.clock = func() -> float: return _t[0]
	assert_int(CritterSwat.total).is_equal(0)
	assert_int(CritterSwat.swat(boss, all_in)).is_equal(1)  # 같은 시각이지만 몫이 비워져 남은 하나


## 같은 거리면 x가 작은 쪽, 그다음 y가 작은 쪽부터 (결정적).
func test_ties_break_by_position() -> void:
	var boss := _foe("res://data/enemies/waegun_commander.tres")
	boss.global_position = Vector2.ZERO
	var right := _critters(1, Vector2(60, 0), 1)[0] as SummonCritter
	var left := _critters(1, Vector2(-60, 0), 1)[0] as SummonCritter
	var down := _critters(1, Vector2(0, 60), 1)[0] as SummonCritter
	var up := _critters(1, Vector2(0, -60), 1)[0] as SummonCritter
	var all_in := func(_p: Vector2) -> bool: return true
	_t[0] = 4.0
	assert_int(CritterSwat.swat(boss, all_in)).is_equal(1)
	assert_bool(left.is_queued_for_deletion()).is_true()
	_t[0] = 4.5
	CritterSwat.swat(boss, all_in)
	assert_bool(up.is_queued_for_deletion()).is_true()  # x 같으면 y가 작은 쪽
	_t[0] = 5.0
	CritterSwat.swat(boss, all_in)
	assert_bool(down.is_queued_for_deletion()).is_true()
	assert_bool(right.is_queued_for_deletion()).is_false()


## 범위 밖·잡몹·물결 정예·끈 값(0)은 지우지 않는다. 중간 우두머리(boss_feel)는 지운다.
func test_only_boss_tier_inside_the_area() -> void:
	var trash := _foe("res://data/enemies/waegun_soldier.tres")
	var wave_elite := _foe("res://data/enemies/cc_mantis_captain.tres")
	var mid := _foe("res://data/enemies/waegun_elite.tres")
	var cs := _critters(2, Vector2(50, 0), 3)
	var off := _critters(1, Vector2(50, 0), 0)
	var all_in := func(_p: Vector2) -> bool: return true
	var none_in := func(_p: Vector2) -> bool: return false
	_t[0] = 5.0
	assert_int(CritterSwat.swat(trash, all_in)).is_equal(0)
	assert_int(CritterSwat.swat(wave_elite, all_in)).is_equal(0)
	assert_int(CritterSwat.swat(mid, none_in)).is_equal(0)
	assert_int(CritterSwat.swat(mid, all_in)).is_equal(2)
	assert_bool((off[0] as SummonCritter).is_queued_for_deletion()).is_false()
	assert_bool((cs[1] as SummonCritter).is_queued_for_deletion()).is_true()


## 부를 때 데이터 값이 풀벌레에 넘어간다.
func test_cast_passes_swat_max() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = HERO
	add_child(p)
	var caster: SkillCaster = auto_free(SkillCaster.new())
	caster.player = p
	caster.world = self
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	caster.kit = HERO.kit
	caster.cast(SkillCaster.Slot.TAP)
	await get_tree().process_frame
	var n := 0
	for c in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		assert_int((c as SummonCritter).swat_max).is_equal(3)
		assert_int((c as SummonCritter).shake_max).is_equal(2)
		assert_float((c as SummonCritter).shake_every).is_equal(1.5)
		assert_object((c as SummonCritter).swat_vfx).is_not_null()
		n += 1
	assert_int(n).is_greater(0)


## 공격과 상관없는 털기 (사용자 "못 털어 낸다"): 몸에 붙은 지 shake_every초 지나면 털고, 다시 그만큼 기다린다. 다 떨어지면 시계를 새로 잰다.
func test_tick_shakes_after_every_seconds_on_body() -> void:
	var boss := _foe("res://data/enemies/waegun_commander.tres")
	boss.global_position = Vector2.ZERO
	var r := boss.body_radius * boss.size_mult
	var near := _critters(4, Vector2(r * 0.3, 0), 3)
	for c: SummonCritter in near:
		c.shake_max = 2
		c.shake_every = 1.5
	_t[0] = 10.0
	assert_int(CritterSwat.tick(boss)).is_equal(0)  # 처음 붙은 때
	_t[0] = 11.4
	assert_int(CritterSwat.tick(boss)).is_equal(0)
	_t[0] = 11.5
	assert_int(CritterSwat.tick(boss)).is_equal(2)
	_t[0] = 12.0
	assert_int(CritterSwat.tick(boss)).is_equal(0)  # 다시 1.5초
	_t[0] = 13.0
	assert_int(CritterSwat.tick(boss)).is_equal(2)
	for c in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		c.free()
	_t[0] = 20.0
	assert_int(CritterSwat.tick(boss)).is_equal(0)  # 없음 → 시계 지움
	var again := _critters(2, Vector2(r * 0.3, 0), 3)
	for c: SummonCritter in again:
		c.shake_max = 2
		c.shake_every = 1.5
	_t[0] = 21.0
	assert_int(CritterSwat.tick(boss)).is_equal(0)  # 새로 붙은 때부터
	_t[0] = 22.6
	assert_int(CritterSwat.tick(boss)).is_equal(2)


## 졸병·shake_every 0인 풀벌레·몸 밖 풀벌레는 시간 털기 없음.
func test_tick_only_boss_tier_with_interval() -> void:
	var trash := _foe("res://data/enemies/waegun_soldier.tres")
	var boss := _foe("res://data/enemies/waegun_commander.tres")
	trash.global_position = Vector2.ZERO
	boss.global_position = Vector2(2000, 0)
	var r := boss.body_radius * boss.size_mult
	var on_trash := _critters(2, Vector2.ZERO, 3)
	for c: SummonCritter in on_trash:
		c.shake_max = 2
		c.shake_every = 1.5
	var no_interval := _critters(2, Vector2(2000 + r * 0.3, 0), 3)
	for c: SummonCritter in no_interval:
		c.shake_max = 2
	for t in [0.0, 2.0, 4.0]:
		_t[0] = t
		assert_int(CritterSwat.tick(trash)).is_equal(0)
		assert_int(CritterSwat.tick(boss)).is_equal(0)
