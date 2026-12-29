extends GdUnitTestSuite
## 부채 화살 (EnemyTraitData.FAN_SHOT, 메인 2026-12-03 원거리 견제 ③): 활 대장 이어 쏘기 마지막 발을 3발 ±15°로.
## 보통 5물결부터 (12-28: 중장이 4물결로 옮겨도 보통 중장은 예전처럼 곧은 화살)·어려움 전 물결. 예고 줄도 같은 방향들 (RangedTelegraph), 쏘는 화살 수 = 줄 수.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAINS := ["khitan_bow_captain", "jurchen_bow_captain", "cc_hopper_captain"]

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _chain(n: int) -> EnemyAttackData:
	var head: EnemyAttackData = null
	for i in n:
		var d := EnemyAttackData.new()
		d.kind = EnemyAttackData.Kind.SHOOT
		d.follow_up = head
		head = d
	return head


func test_fan_only_on_last_shot() -> void:
	var first := _chain(3)
	var a := EnemyAttack.new(first)
	a.aim_dir = Vector2.RIGHT
	a.fan_count = 3
	a.fan_deg = 15.0
	assert_int(SmartMoves.shot_dirs(a).size()).is_equal(1)  # 첫 발·둘째 발은 한 줄
	a.data = first.follow_up.follow_up
	var dirs := SmartMoves.shot_dirs(a)
	assert_int(dirs.size()).is_equal(3)
	assert_float(rad_to_deg(dirs[0].angle())).is_equal_approx(-15.0, 0.01)
	assert_float(rad_to_deg(dirs[1].angle())).is_equal_approx(0.0, 0.01)
	assert_float(rad_to_deg(dirs[2].angle())).is_equal_approx(15.0, 0.01)
	var tail := EnemyAttackData.new()  # 성질이 사격 아닌 꼬리를 달아도 (중간 성질·이어치기 한 고리 더) 마지막 사격은 부채
	tail.kind = EnemyAttackData.Kind.THRUST
	var last := first.follow_up.follow_up.duplicate() as EnemyAttackData
	last.follow_up = tail
	a.data = last
	assert_int(SmartMoves.shot_dirs(a).size()).is_equal(3)
	a.fan_count = 1
	assert_int(SmartMoves.shot_dirs(a).size()).is_equal(1)  # 꺼짐 (기본)
	var melee := EnemyAttackData.new()
	melee.kind = EnemyAttackData.Kind.SLAM
	a.data = melee
	a.fan_count = 3
	assert_int(SmartMoves.shot_dirs(a).size()).is_equal(1)  # 사격만


func _arrows() -> int:
	var n := 0
	for c in sp.get_children():
		if c is EnemyArrow:
			n += 1
	return n


func test_captain_fires_three_arrows_on_last_shot_when_on() -> void:
	sp.difficulty_level = 2  # 어려움 1칸
	var e := sp.spawn_at(load("res://data/enemies/khitan_bow_captain.tres"), Vector2(0, -300))
	player.global_position = Vector2.ZERO
	EnemyTraits.adjust(e, Vector2.ZERO)  # 성질이 공격에 부채를 건다
	assert_int(e.attack.fan_count).is_equal(3)
	e.attack.aim_dir = Vector2.DOWN
	EnemyActions.fire_arrow(e)  # 첫 발
	assert_int(_arrows()).is_equal(1)
	var last := e.attack.data
	while last.follow_up:
		last = last.follow_up
	e.attack.data = last
	EnemyActions.fire_arrow(e)  # 마지막 발
	assert_int(_arrows()).is_equal(4)


func test_normal_early_waves_stay_single() -> void:
	var e := sp.spawn_at(load("res://data/enemies/khitan_bow_captain.tres"), Vector2(0, -300))
	e.wave_number = 3
	EnemyTraits.adjust(e, Vector2.ZERO)
	assert_int(e.attack.fan_count).is_equal(1)


func test_sim_bot_sees_side_lines() -> void:
	var d := _chain(1)
	d.windup = 0.7
	d.trigger_range = 600.0
	var a := EnemyAttack.new(d)
	a.fan_count = 3
	a.fan_deg = 15.0
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(300, 0)
	a.begin_windup(Vector2.ZERO, p)
	var side_pt := Vector2.from_angle(deg_to_rad(15.0)) * 300.0  # 옆 줄 위 (가운데서 ~78px)
	assert_bool(SimDodge.sees(a, side_pt)).is_true()
	a.fan_count = 1
	assert_bool(SimDodge.sees(a, side_pt)).is_false()


func _fan(d: EnemyData, level: int, wave: int) -> bool:
	return d.active_traits(level, wave).any(func(t: EnemyTraitData) -> bool: return t.kind == EnemyTraitData.Kind.FAN_SHOT)


func test_shipped_switches() -> void:
	for id: String in CAPTAINS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_bool(_fan(d, 0, 4)).override_failure_message(id).is_false()
		assert_bool(_fan(d, 0, 5)).override_failure_message(id).is_true()  # 보통 5물결부터
		assert_bool(_fan(d, 2, 1)).override_failure_message(id).is_true()  # 어려움 전 물결
		var t: EnemyTraitData = d.traits.filter(func(x: EnemyTraitData) -> bool: return x.kind == EnemyTraitData.Kind.FAN_SHOT)[0]
		assert_int(t.fan_count).is_less_equal(3)  # 읽힘: 부채는 3줄까지
		assert_str(t.label).is_equal("부채 화살")
	var gunner := load("res://data/enemies/waegun_gunner_captain.tres") as EnemyData
	assert_bool(_fan(gunner, 2, 1)).is_false()  # 한산 철포 대장은 그대로 (한산 보통이 기준)
