extends GdUnitTestSuite
## 센 타격에 졸병 날아가기 (EnemyFling·EnemyFlingData, 메인 12-08 조각 4): 조건(졸병·확률·간격·기술 한 번에 하나·피해 문턱),
## 날아가는 길의 적 한 번씩, 벽에 박히면 기절 한 번, 끝나면 스스로 사라짐. 숫자는 데이터에서 읽는다.

const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")


func before_test() -> void:
	EnemyFling.reset()


func after_test() -> void:
	EnemyFling.reset()


func _d() -> EnemyFlingData:
	return EnemyFlingData.get_default()


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	return p


func _enemy(at: Vector2, boss: bool = false) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	var ed := SOLDIER.duplicate() as EnemyData
	ed.is_boss = boss
	e.data = ed
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


func _ctx() -> RefCounted:
	return SkillContext.new()


func test_data_file() -> void:
	var d := _d()
	assert_float(d.chance).is_between(0.01, 0.5)  # 가끔
	assert_float(d.gap).is_greater(0.0)
	assert_object(d.trail_tex).is_not_null()
	assert_object(d.splat_tex).is_not_null()


func test_flings_trash_away_from_hero() -> void:
	var p := _player()
	var e := _enemy(p.global_position + Vector2(50, 0))
	assert_bool(EnemyFling.maybe(_ctx(), e, 30, p, _d(), 0.0)).is_true()
	assert_bool(e.launch.active()).is_true()
	assert_float(e.launch.dir().x).is_greater(0.9)


func test_conditions() -> void:
	var d := _d()
	var p := _player()
	assert_bool(EnemyFling.maybe(_ctx(), _enemy(Vector2(50, 0)), 30, p, d, 0.999)).is_false()  # 확률 밖
	assert_bool(EnemyFling.maybe(_ctx(), _enemy(Vector2(50, 0)), d.min_damage - 1, p, d, 0.0)).is_false()  # 작은 피해
	assert_bool(EnemyFling.maybe(_ctx(), _enemy(Vector2(50, 0), true), 30, p, d, 0.0)).is_false()  # 우두머리
	var ctx := _ctx()
	assert_bool(EnemyFling.maybe(ctx, _enemy(Vector2(50, 0)), 30, p, d, 0.0)).is_true()
	EnemyFling.reset()
	assert_bool(EnemyFling.maybe(ctx, _enemy(Vector2(50, 40)), 30, p, d, 0.0)).is_false()  # 기술 한 번에 하나
	assert_bool(EnemyFling.maybe(_ctx(), _enemy(Vector2(50, 80)), 30, p, d, 0.0)).is_true()
	assert_bool(EnemyFling.maybe(_ctx(), _enemy(Vector2(50, 120)), 30, p, d, 0.0)).is_false()  # 간격 안


func test_path_enemies_hit_once() -> void:
	var p := _player()
	var e := _enemy(p.global_position + Vector2(50, 0))
	EnemyFling.maybe(_ctx(), e, 40, p, _d(), 0.0)
	var f: EnemyFling = null
	for c in e.get_parent().get_children():
		if c is EnemyFling:
			f = c
	assert_object(f).is_not_null()
	var near := _enemy(e.global_position + Vector2(20, 0))
	var far := _enemy(e.global_position + Vector2(0, 300))
	var hp := near.health.current
	assert_int(f.path_hits([near, far, e])).is_equal(1)  # 저 자신은 안 침
	assert_int(near.health.current).is_equal(hp - maxi(roundi(40 * _d().path_damage_mult), 1))
	assert_float(near.knockback.length()).is_greater(0.0)
	assert_int(f.path_hits([near, far])).is_equal(0)  # 한 번씩만


func test_wall_stuns_once_and_frees() -> void:
	var p := _player()
	var e := _enemy(p.global_position + Vector2(50, 0))
	EnemyFling.maybe(_ctx(), e, 40, p, _d(), 0.0)
	var f: EnemyFling = null
	for c in e.get_parent().get_children():
		if c is EnemyFling:
			f = c
	# 적이 안 움직이는(벽에 막힌) 채로 진행이 wall_from을 넘게 날기 시간을 흘린다
	var t := 0.0
	while t < _d().fling_time + 0.2:
		t += 1.0 / 60.0
		e.launch.tick(1.0 / 60.0)
		f._physics_process(1.0 / 60.0)
	assert_bool(f.walled()).is_true()
	assert_bool(e.is_stunned()).is_true()
	f._process(_d().splat_life + 0.1)
	assert_bool(f.is_queued_for_deletion()).is_true()


## 얼거나 기절해 곡선이 안 흐르는 동안은 벽이 아니다 (독립 검토 bbefee79: 들판 한가운데서 박히던 것).
func test_frozen_mid_flight_is_not_wall() -> void:
	var p := _player()
	var e := _enemy(p.global_position + Vector2(50, 0))
	EnemyFling.maybe(_ctx(), e, 40, p, _d(), 0.0)
	var f: EnemyFling = null
	for c in e.get_parent().get_children():
		if c is EnemyFling:
			f = c
	var t := 0.0
	while t < _d().fling_time + 0.2:
		t += 1.0 / 60.0
		f._physics_process(1.0 / 60.0)  # 곡선(launch.tick)이 안 흐름 = 얼음·기절
	assert_bool(f.walled()).is_false()


func test_hidden_enemies_not_hit() -> void:
	var p := _player()
	var e := _enemy(p.global_position + Vector2(50, 0))
	EnemyFling.maybe(_ctx(), e, 40, p, _d(), 0.0)
	var f: EnemyFling = null
	for c in e.get_parent().get_children():
		if c is EnemyFling:
			f = c
	var prop := _enemy(e.global_position + Vector2(15, 0))
	prop.data.auto_target = false
	assert_int(f.path_hits([prop])).is_equal(0)
