extends GdUnitTestSuite
## 기다렸다 부르는 람다가 '그사이 지워진 적·물결'을 쥐면 엔진이 "Lambda capture ... was freed" 오류 줄을 낸다 (끝없는 싸움 10분에 89줄, 12-24).
## 기다리는 사이 노드를 지우고 불러서, 그 줄이 하나도 없어야 한다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const MOB := preload("res://data/enemies/heavy.tres")

var player: Player
var sp: EnemySpawner
var log_ := CaptureLog.new()


class CaptureLog extends Logger:
	var n := 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if code.contains("Lambda capture") or rationale.contains("Lambda capture"):
			n += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	log_.n = 0
	OS.add_logger(log_)


func after_test() -> void:
	OS.remove_logger(log_)
	SynergyState.active.clear()
	for d in get_tree().get_nodes_in_group(TickDelay.GROUP):
		d.free()
	GameTime.reset()


func _mob(at: Vector2) -> Enemy:
	var e: Enemy = sp.spawn_at(MOB, at)
	e.set_physics_process(false)
	return e


func _ctx(es: Array) -> SkillContext:
	var c := SkillContext.new()
	c.player = player
	c.world = sp
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return es.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	return c


func _ring() -> int:  # 걸린 것을 모두 지금 부른다. 반환: 부른 수
	var ds := get_tree().get_nodes_in_group(TickDelay.GROUP)
	for d: TickDelay in ds:
		d.tick(99.0)
	return ds.size()


## 벌레 패 두 장을 든 사임당 (모아 터뜨리기는 패 v4부터 갈래가 아니라 풀벌레 기술이 가진다, CritterPile.rule).
func _pile() -> CritterPileData:
	var h := (load("res://data/heroes/shin_saimdang.tres") as HeroData).duplicate() as HeroData
	h.kit = h.kit.duplicate() as SkillKit
	var s := h.kit.tap.duplicate() as CritterSkill
	s.count = s.count_base + s.pile.cards_need
	h.kit.tap = s
	player.hero = h
	return CritterPile.rule(player)


func test_logger_sees_the_line() -> void:  # 자가 살아 있나: 일부러 쥐고 지우면 센다
	var n := Node.new()
	var f := func() -> bool: return is_instance_valid(n)
	n.free()
	f.call()
	assert_int(log_.n).is_equal(1)


func test_butterfly_target_gone_before_it_lands() -> void:
	var r := _pile()
	assert_object(r).is_not_null()
	var en := _mob(Vector2(100, 0))
	var c := _ctx([en])
	for i in r.pile_need + 2:
		var b := SummonCritter.new()
		b.ctx = c
		b.owner_node = player
		b.target = en
		b.bites = (player.hero.kit.tap as CritterSkill).bites_base  # 모인 힘은 마릿수가 아니라 입으로 센다 (CritterPile.strength)
		b.add_to_group(CritterSkill.GROUP)
		sp.add_child(b)
		b.set_physics_process(false)
		b.global_position = en.global_position
	assert_int(CritterPile.slam(c)).is_greater(0)
	en.free()
	assert_int(_ring()).is_greater(0)
	assert_int(log_.n).is_equal(0)


func test_butterfly_target_gone_after_it_lands() -> void:  # 빨리 물기 끝내기 + 둘째 나비
	var r := _pile()
	var en := _mob(Vector2(100, 0))
	en.health.max = 100000
	en.health.current = 100000
	CritterPile._land(_ctx([en]), r, en, r.pile_need, 10, 1000, r.second_beats)
	assert_bool(en.has_meta(CritterPile.BOOST)).is_true()
	en.free()
	assert_int(_ring()).is_greater_equal(2)
	assert_int(log_.n).is_equal(0)


func test_finisher_last_target_gone_mid_sweep() -> void:
	player.facing = Vector2.RIGHT
	var es: Array = []
	for i in 3:
		es.append(_mob(Vector2.from_angle(-0.6 + 0.6 * i) * 150.0))
	var c := _ctx(es)
	c.projectile_scene = load("res://scenes/projectile.tscn")
	var s := (player.hero.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	var dir := s.fan_dir(c, player.global_position)
	var ts := s.fan_targets(c, player.global_position, dir)
	var f := YiFinisherFrame.get_default()
	var last := YiFinisherCast.last_target(ts, YiFinisherCast.delays_of(s, f, player.global_position, dir, ts))
	var run := YiFinisherCast.cast(s, c, player.global_position, dir, ts, f)
	assert_object(last).is_not_null()
	last.free()
	run.tick(1.0)
	assert_int(log_.n).is_equal(0)


func test_pusher_gone_before_the_wall_slam() -> void:
	var e := _mob(Vector2(0, -100))
	var d := EnemyAttackData.new()
	d.push_distance = 320.0
	d.pull_time = 0.3
	d.wall_slam_root = 0.6
	BossBinds.wall_slam(e, d, player)
	e.free()
	assert_int(_ring()).is_equal(1)
	assert_int(log_.n).is_equal(0)


func test_boss_gone_before_its_flag_breaks() -> void:
	var b: Enemy = sp.spawn_at(load("res://data/enemies/waegun_commander.tres"), Vector2(0, -200))
	b.set_physics_process(false)
	var w: Enemy = sp.spawn_at(load("res://data/enemies/waegun_flag.tres"), Vector2(100, 0))
	w.set_physics_process(false)
	BossFlag.on_plant(b, w)
	b.free()
	w.health.damage(w.health.max * 10)
	assert_int(log_.n).is_equal(0)


func test_dragon_gone_before_its_cover_check() -> void:  # 짝패 울돌목의 용: 앞쪽 용이 먼저 지워져도
	var c := _ctx([])
	var front := InkDragonFx.new()
	sp.add_child(front)
	SynergyDragonCoil.new()._guard(c, front, 0.0, CastLife.zone_of(c))
	front.free()
	assert_int(_ring()).is_greater(0)
	assert_int(log_.n).is_equal(0)
