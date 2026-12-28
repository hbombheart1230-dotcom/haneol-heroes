extends GdUnitTestSuite
## 같이 싸우는 동료도 구역을 넘기 전에 제 기술을 그만두고, 내려앉을 때까지 새로 쓰지 않는다 (12-27 코드 검토: 동료는 몸만 넘어가고
## 옛 구역에서 쓴 성좌진이 새 구역에서 이어 쳤다). 진짜 ZoneHop._hop·_landed와 진짜 세종 기술.


class _HopState extends RefCounted:
	func is_playing() -> bool:
		return true


class _HopMain extends Node2D:  # ZoneHop이 읽는 main 칸만
	var player: Player
	var state := _HopState.new()
	var hud: Node = null
	var spawner: EnemySpawner = null
	var run_config: RunConfig = null

	func is_choosing() -> bool:
		return false


var m: _HopMain
var z: ZoneHop
var ally: AllyHero
var foe: Enemy


func before_test() -> void:
	BossSim.reset_globals()
	m = _HopMain.new()
	add_child(m)
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	m.add_child(p)
	p.set_physics_process(false)
	m.player = p
	foe = load("res://scenes/enemy.tscn").instantiate()
	foe.data = load("res://data/enemies/waegun_commander.tres")
	m.add_child(foe)
	foe.set_physics_process(false)
	foe.global_position = Vector2(0, -150)
	z = ZoneHop.new()
	z.main = m
	m.add_child(z)
	z.set_physics_process(false)
	var zones: Array[ZoneData] = [ZoneData.new(), ZoneData.new()]
	z.plan = ZonePlan.new(zones)
	z.state = ZoneHop.State.AWAIT
	var rules := HomeSummonRules.new()
	rules.home = load("res://data/heroes/sejong.tres")
	rules.entry = HomeSummonEntry.new()
	rules.entry.slot = SkillCaster.Slot.CHARGE
	ally = AllyHero.spawn_into(m, p, rules, true)


func after_test() -> void:
	if z._tween:
		z._tween.kill()
	await get_tree().process_frame
	m.free()
	BossSim.reset_globals()


func _hop() -> void:
	z._hop()
	if z._tween:
		z._tween.kill()  # 뛰는 그림은 이 시험 밖


func test_the_ally_skill_does_not_cross_into_the_new_zone() -> void:
	ally._brain(0.01)  # 등장하자마자 성좌진
	assert_int(ally.caster.runs.size()).is_greater(0)
	_hop()
	assert_int(ally.caster.runs.size()).is_equal(0)


func test_the_ally_casts_nothing_until_it_lands() -> void:
	var casts := [0]
	ally.caster.skill_started.connect(func(_s: int, _d: SkillDef) -> void: casts[0] += 1)
	_hop()
	assert_bool(ally.caster.can_process()).is_false()  # 기억해 둔 탭·이어 나갈 것도 멈춘다
	for i in 45:  # 4.5초: 부르기 기술 두 번(0초·3.5초)과 연타를 다 지날 만큼
		ally._brain(0.1)
	assert_int(casts[0]).is_equal(0)
	assert_int(ally.caster.runs.size()).is_equal(0)
	assert_bool(ally.active()).is_true()
	z._landed(m.player, null)
	assert_bool(ally.caster.can_process()).is_true()
	ally._brain(0.01)
	assert_int(casts[0]).is_greater(0)  # 내려앉으면 밀린 부르기 기술부터


## 넘는 사이 시간이 다 돼 물러간 동료의 감춘 몸은 내려앉아도 다시 움직이지 않는다 (남은 영역은 지금처럼 끝까지).
func test_an_ally_that_leaves_during_the_hop_stays_away() -> void:
	var body := ally.body
	var caster := ally.caster
	_hop()
	ally._leave()
	await get_tree().process_frame
	await get_tree().process_frame
	z._landed(m.player, null)
	assert_bool(is_instance_valid(body)).is_true()
	assert_bool(caster.can_process()).is_false()
