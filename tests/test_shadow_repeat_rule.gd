extends GdUnitTestSuite
## 그림자 사본 (12-28 봇: 명량 보통 넷째 물결 피해의 46%): 보통은 그림자 중장이 제 공격을 친 뒤의 첫 내닫기만, 어려움은 3초·지옥은 2초마다.
## 칠 자리의 먹 그림자는 내닫기가 끝난 바로 그때부터.

const SHADOW := preload("res://data/enemies/myeong_shadow.tres")
const DT := 0.01


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()


func _world(mode: int) -> Array:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = SHADOW
	e.difficulty_mode = mode
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2(400, 0)
	e.target = p
	var m := e.get_node_or_null(NodePath(String(ShadowMirror.NODE))) as ShadowMirror
	if m == null:
		m = ShadowMirror.attach(e, SHADOW.mirror_copy)
	m.set_physics_process(false)
	m._physics_process(DT)
	return [p, e, m]


func _dash(p: Player) -> void:
	p.dash_started.emit(Vector2.RIGHT)
	p.dash_ended.emit()


func _wait(p: Player, m: ShadowMirror, secs: float) -> int:
	p._hurt_cd = 0.0  # 영웅의 틱이 멈춰 있어 맞은 뒤 무적이 저절로 안 풀린다
	var hp := p.health.current
	for i in roundi(secs / DT):
		m._physics_process(DT)
	return hp - p.health.current


## 그가 한 번 겨눠 친 것으로 (이어치기면 chained).
func _strike(e: Enemy, m: ShadowMirror, chained: bool = false) -> void:
	e.attack.windup_serial += 1
	e.attack._chain_hit = chained
	m._physics_process(DT)
	e.attack.strikes += 1
	m._physics_process(DT)


func test_normal_repeats_only_the_first_dash_after_his_attack() -> void:
	var w := _world(0)
	var p: Player = w[0]
	var m: ShadowMirror = w[2]
	_dash(p)
	assert_array(m.marks()).is_empty()
	assert_int(_wait(p, m, 1.0)).is_equal(0)  # 그가 아직 안 쳤다
	_strike(w[1], m)
	_dash(p)
	assert_int(m.marks().size()).is_equal(1)
	assert_int(_wait(p, m, 1.0)).is_equal(SHADOW.mirror_copy.damage)
	_wait(p, m, 3.0)
	_dash(p)
	assert_int(_wait(p, m, 1.0)).is_equal(0)  # 둘째 내닫기는 되풀이 안 함
	_strike(w[1], m, true)  # 이어치기 = 같은 공격
	_dash(p)
	assert_int(_wait(p, m, 1.0)).is_equal(0)
	_strike(w[1], m)
	_dash(p)
	assert_int(_wait(p, m, 1.0)).is_equal(SHADOW.mirror_copy.damage)


## 이어칠 타가 남은 동안의 내닫기는 되풀이하지 않고, 마지막 타 뒤의 첫 내닫기를 되풀이한다.
func test_normal_waits_for_the_last_hit_of_a_chain() -> void:
	var w := _world(0)
	var p: Player = w[0]
	var e: Enemy = w[1]
	var m: ShadowMirror = w[2]
	var first := EnemyAttackData.new()
	first.follow_up = EnemyAttackData.new()
	e.attack.last_struck = first
	_strike(e, m)
	_dash(p)
	assert_array(m.marks()).is_empty()
	assert_int(_wait(p, m, 1.0)).is_equal(0)
	e.attack.last_struck = first.follow_up
	_strike(e, m, true)
	_dash(p)
	assert_int(_wait(p, m, 1.0)).is_equal(SHADOW.mirror_copy.damage)


## 그가 쓰러지면 칠 자리 그림자도 바로 사라지고 아무것도 안 친다.
func test_the_mark_goes_with_him() -> void:
	var w := _world(2)
	var p: Player = w[0]
	var m: ShadowMirror = w[2]
	_dash(p)
	assert_int(m.marks().size()).is_equal(1)
	(w[1] as Enemy).health.current = 0
	assert_int(_wait(p, m, 1.0)).is_equal(0)
	assert_array(m.marks()).is_empty()


## 그의 공격을 피하려고 (치기 전에) 시작한 내닫기는 되풀이하지 않는다.
func test_normal_spares_the_dash_that_dodged_him() -> void:
	var w := _world(0)
	var p: Player = w[0]
	var m: ShadowMirror = w[2]
	p.dash_started.emit(Vector2.RIGHT)
	_strike(w[1], m)
	p.dash_ended.emit()
	assert_int(_wait(p, m, 1.0)).is_equal(0)


func test_hard_waits_three_seconds_and_hell_two() -> void:
	for c: Array in [[1, 3.0], [2, 2.0]]:
		var w := _world(c[0])
		var p: Player = w[0]
		var m: ShadowMirror = w[2]
		assert_float(m.hit_wait()).is_equal(c[1])
		_dash(p)
		assert_int(_wait(p, m, 0.75)).is_equal(SHADOW.mirror_copy.damage)  # 내닫기마다 (그가 안 쳤어도)
		_wait(p, m, float(c[1]) - 1.2)
		_dash(p)
		assert_array(m.marks()).is_empty()  # 이번엔 안 다친다: 그림자도 없다
		assert_int(_wait(p, m, 0.75)).is_equal(0)
		_dash(p)
		assert_int(_wait(p, m, 0.75)).is_equal(SHADOW.mirror_copy.damage)


func test_the_spot_shows_at_once_and_strikes_after_seven_tenths() -> void:
	var w := _world(2)
	var p: Player = w[0]
	var m: ShadowMirror = w[2]
	p.global_position = Vector2(30, 40)
	_dash(p)
	assert_array(m.marks()).is_equal([Vector2(30, 40)])
	assert_bool(SHADOW.mirror_copy.show_mark).is_true()
	assert_object(m._top).is_not_null()  # 테는 여느 예고와 같은 층
	assert_int(m._top.z_index).is_equal(Enemy.ai_data().telegraph_rim_z)
	assert_int(_wait(p, m, 0.66)).is_equal(0)
	assert_int(m.marks().size()).is_equal(1)
	assert_int(_wait(p, m, 0.08)).is_equal(SHADOW.mirror_copy.damage)
	assert_array(m.marks()).is_empty()
