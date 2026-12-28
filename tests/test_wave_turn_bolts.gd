extends GdUnitTestSuite
## 광개토로 물결·구역을 넘길 때 엉뚱한 번개가 찍히지 않는다 (33 사용자 "광개토 물결 넘어갈때 이상한 번개 찍혀"):
## 1) 구역을 넘는 내닫기는 빈 바닥에 번개 흔적을 남기지 않는다 (보통 내닫기는 그대로).
## 2) 싸움이 비고 패가 열리면 남은 낙뢰·여운을 버린다. 멈춘 동안 치지 않고, 적이 남아 있으면 고른 뒤 이어진다.

const DT := 1.0 / 60.0
const HERO := "res://data/heroes/gwanggaeto.tres"


class _State extends RefCounted:
	func is_playing() -> bool:
		return true


class _Main extends Node2D:  # ZoneHop이 읽는 main 칸만
	var player: Player
	var state := _State.new()
	var hud: Node = null
	var spawner: EnemySpawner = null
	var run_config: RunConfig = null

	func is_choosing() -> bool:
		return false


var m: _Main
var foe: Enemy


func before_test() -> void:
	BossSim.reset_globals()
	m = _Main.new()
	m.process_mode = Node.PROCESS_MODE_ALWAYS  # 진짜 Main처럼
	add_child(m)


func after_test() -> void:
	get_tree().paused = false
	FxLayer.numbers_hidden = false
	m.free()
	BossSim.reset_globals()


func _hero(id: String) -> Player:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/%s.tres" % id)
	m.add_child(p)
	p.set_physics_process(false)
	m.player = p
	return p


func _ground(p: Player) -> PlayerGroundFx:
	var g := PlayerGroundFx.attach(m, p, null)
	g._on_dash_started(Vector2.UP)
	p.global_position += Vector2.UP * 200.0
	g._on_dash_ended()
	return g


func test_hop_dash_leaves_no_bolt() -> void:
	for id: String in ["gwanggaeto", "yi_sun_sin"]:
		var p := _hero(id)
		var g := _ground(p)
		assert_int(g._ink._fx.size()).override_failure_message(id + ": 보통 내닫기는 흔적이 남는다").is_greater(0)
		var z := ZoneHop.new()
		z.main = m
		m.add_child(z)
		z.set_physics_process(false)
		z.plan = ZonePlan.new([ZoneData.new(), ZoneData.new()] as Array[ZoneData])
		z.state = ZoneHop.State.AWAIT
		z._hop()
		if id == "gwanggaeto":
			assert_int(g._ink._fx.size()).is_equal(0)
		else:
			assert_int(g._ink._fx.size()).is_greater(0)  # 다른 영웅의 물결·별·먹은 그대로
		if z._tween:
			z._tween.kill()
		z.free()
		g.free()
		p.free()


## 다 모은 낙뢰를 낸다. 돌려주는 것 = 벼락의 긁기.
func _storm() -> WaveRake:
	var p := _hero("gwanggaeto")
	var d := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
	d.max_hp = 100000
	foe = load("res://scenes/enemy.tscn").instantiate()
	foe.data = d
	foe.target = p
	m.add_child(foe)
	foe.set_physics_process(false)
	foe.global_position = Vector2(150, 0)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = m
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [foe]
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as LightningSkill
	ctx.skill = sk
	sk.cast(ctx, 1.0)
	return m.get_children().filter(func(n: Node) -> bool: return n is WaveRake).front()


func _open() -> void:
	var s := SealChoice.new()
	m.add_child(s)
	s.open([(load(HERO) as HeroData).upgrade_pool.upgrades[0]] as Array[UpgradeDef], Vector2.ZERO, false, {})


## 남은 벼락과 여운을 손으로 끝까지 굴려, 그 사이 적이 잃은 체력을 돌려준다.
func _run_rest() -> int:
	var hp := foe.health.current
	for i in 240:
		for n in get_tree().get_nodes_in_group(TickDelay.GROUP):
			if not n.is_queued_for_deletion():
				(n as TickDelay).tick(DT)
		for n in m.get_children():
			if n is WaveRake and not n.is_queued_for_deletion():
				(n as WaveRake)._physics_process(DT)
	return hp - foe.health.current


func test_cards_drop_the_rest_when_the_field_is_empty() -> void:
	var rake := _storm()
	foe.remove_from_group(Enemy.GROUP)  # 산 적이 없는 판 (맞았는지는 그대로 잰다)
	_open()
	assert_int(_run_rest()).is_equal(0)
	assert_bool(rake.is_queued_for_deletion()).is_true()


func test_cards_keep_the_rest_while_a_foe_stands() -> void:
	_storm()
	_open()
	assert_int(_run_rest()).is_greater(0)


func test_nothing_strikes_while_paused() -> void:
	var rake := _storm()
	assert_bool(rake.can_process()).is_true()
	_open()
	assert_bool(get_tree().paused).is_true()
	assert_bool(rake.can_process()).is_false()
