extends GdUnitTestSuite
## 들불은 보이는 만큼만 영웅을 데운다 (32): 예고에 비켜 작아진 불은 데지 않고, 그림이 파인 칸 끝에서도 데지 않는다. 적은 예전 그대로.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const FIRE := preload("res://data/stages/hazards/manchuria_fire.tres")
const DT := 1.0 / 60.0

var _f: GrassFire
var _p: Player


## 가로 한 줄 세 칸 (칸 가운데 440·520·600, 세로 0~80)이 모두 타는 풀밭과 안 움직이는 영웅.
func before_test() -> void:
	var d: FireData = FIRE.duplicate()
	d.patches = PackedVector3Array([Vector3(440, 40, 10), Vector3(520, 40, 10), Vector3(600, 40, 10)])
	_p = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 1000
	h.current = 1000
	_p.add_child(h)
	add_child(_p)
	_p.hero = YI
	_p.set_physics_process(false)
	var hz: StageHazards = auto_free(StageHazards.new())
	hz.player = _p
	add_child(hz)
	hz.setup([d] as Array[StageHazardData])
	_f = hz.get_child(0) as GrassFire
	_f.set_physics_process(false)
	_f.clock.wait = 9999.0
	_f.grid.ignite(Vector2(520, 40), 200.0)


func _lost() -> int:
	return 1000 - _p.health.current


func test_a_fire_shrunk_by_a_warning_burns_the_hero_only_after_it_grew_back() -> void:
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/waegun_soldier.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = Vector2(520, 40)
	e.health.max = 9999
	e.health.current = 9999
	_p.global_position = Vector2(520, 40)
	_f._look_t = 9999.0  # 예고 살피기 대신 여기서 켜고 끈다
	_f.view.hush[_f.grid.cell_at(Vector2(520, 40))] = 1
	for i in 90:
		_f._physics_process(DT)
	assert_int(_lost()).is_equal(0)
	assert_int(_f.enemy_ticks).is_greater(0)
	assert_int(e.health.current).is_less(9999)  # 적은 예전 그대로 덴다
	assert_bool(_f.grid.burns_hero(Vector2(600, 40))).is_true()  # 예고 밖의 칸은 그대로 덴다
	_f.view.hush.fill(0)
	for i in roundi(FIRE.calm_regrow / DT) - 2:
		_f._physics_process(DT)
		assert_bool(_f.grid.burns_hero(_p.global_position)).is_false()  # 다시 자라는 것이 보이는 동안
	for i in 60:
		_f._physics_process(DT)
	assert_int(_lost()).is_greater(0)


func test_the_hero_is_not_burned_outside_the_drawn_fire() -> void:
	var g := _f.grid
	for spot: Vector2 in [Vector2(520, 1), Vector2(520, 79), Vector2(401, 40), Vector2(639, 40)]:  # 불난 자리의 바깥 끝
		assert_bool(g.burning_at(spot)).is_true()
		assert_bool(g.burns_hero(spot)).is_false()
		_p.global_position = spot
		_f._burn_units()
	assert_int(_lost()).is_equal(0)
	for spot: Vector2 in [Vector2(520, 16), Vector2(480, 40), Vector2(416, 40)]:  # 안쪽, 그리고 이어진 두 칸 사이는 덴다
		assert_bool(g.burns_hero(spot)).is_true()
	_p.global_position = Vector2(480, 40)
	_f._burn_units()
	assert_int(_lost()).is_equal(FIRE.hero_damage)


## 진짜 예고로: 적이 바닥 예고를 그리는 동안 그 칸은 데지 않고, 예고가 걷히면 다시 덴다. 불이 다 꺼지면 남는 표가 없다.
func test_a_real_floor_warning_spares_the_hero_until_it_is_gone() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.set_process(false)
	sp.set_physics_process(false)
	add_child(sp)
	_f.host.spawner = sp
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/heavy.tres")
	sp.add_child(e)
	e.set_physics_process(false)
	_p.global_position = Vector2(520, 40)
	e.global_position = Vector2(520, 100)
	assert_bool(e.attack.begin_windup(e.global_position, _p)).is_true()
	assert_bool(e.attack.contains(_p.global_position)).is_true()
	for i in 40:
		_f._physics_process(DT)
		assert_bool(_f.grid.burns_hero(_p.global_position)).is_false()
	assert_int(_lost()).is_equal(0)
	e.attack.cancel()
	for i in 90:
		_f._physics_process(DT)
	assert_bool(_f.grid.burns_hero(_p.global_position)).is_true()
	assert_int(_lost()).is_greater(0)
	_f.view.hush.fill(1)
	_f.grid.rest(_f.view.hush, DT)
	_f._look_t = 0.1
	_f.grid.douse(_p.global_position, 999.0)
	_f._physics_process(DT)
	assert_int(_f.view.hush.count(1)).is_equal(0)
	assert_float(Array(_f.grid.calm).max() as float).is_equal(0.0)


## 꺼져 가는 칸은 저마다 다른 때부터 사그라들지만 (37), 꺼지기 직전까지 표에는 타는 칸이고 불길도 남는다.
func test_dying_cells_sink_at_their_own_time_but_stay_fire() -> void:
	assert_float(FireView.ebb(3.0, 7.0, 0.0)).is_equal(1.0)
	assert_float(FireView.ebb(3.0, 7.0, 1.0)).is_less(1.0)
	assert_float(FireView.ebb(7.0, 7.0, 0.5)).is_equal(0.0)
	var d: FireData = FIRE.duplicate()
	d.patches = PackedVector3Array([Vector3(-450, -700, 240)])
	var f := auto_free(GrassFire.new(d)) as GrassFire
	add_child(f)
	f.set_physics_process(false)
	f.grid.ignite(Vector2(-450, -700), 999.0)
	f._draw()
	for i in f.grid.size():
		f.grid.age[i] = d.burn_time - 0.01
	f._draw()
	for i in f.grid.size():
		var k := Vector2i((f.grid.at[i] / d.cell).floor()) - f.view._from
		assert_float(f.view._img.get_pixelv(k).r).is_between(0.5, 0.6)
		assert_bool(f.grid.burning_at(f.grid.at[i])).is_true()
		var stand: Array = []
		f.view._grow(i, 0.0, stand)
		assert_int(stand.size()).is_greater(0)
		for t: Array in stand:
			assert_float(t[1]).is_greater(0.05)
	f.grid.step(0.02)
	f._draw()
	for i in f.grid.size():  # 꺼진 틀: 타는 칸이 아니고 (0.4 아래), 숯을 붙드는 값만 남았다가 사라진다
		var k := Vector2i((f.grid.at[i] / d.cell).floor()) - f.view._from
		assert_float(f.view._img.get_pixelv(k).r).is_between(0.3, 0.36)
	f.grid.step(FireView.COOL)
	f._draw()
	assert_float(f.view._img.get_pixelv(Vector2i((f.grid.at[0] / d.cell).floor()) - f.view._from).r).is_equal(0.0)
