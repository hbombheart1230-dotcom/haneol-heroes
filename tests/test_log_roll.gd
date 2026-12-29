extends GdUnitTestSuite
## 통나무 굴리기 (37, LogRollMark): 그림이 몸을 지나는 때에 맞는다. 띠 전체가 한순간에 맞던 것 (앞쪽은 닿기 전, 뒤쪽은 지나간 뒤).

const DT := 1.0 / 60.0
const LOG := "res://data/enemies/draw/sejong_saimdang_mid/fg_log.tres"

var player: Player
var world: Node2D
var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	Feedback.instance = null
	world = auto_free(Node2D.new())
	add_child(world)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.set_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	Feedback.instance = _was


## 진짜 길로 예고를 걸고 띠를 깐다. 띠는 가로 (적이 위).
func _lay(hero_at := Vector2(0, 300)) -> LogRollMark:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = (load("res://data/enemies/fg_clan_chief.tres") as EnemyData).duplicate()
	world.add_child(e)
	e.set_physics_process(false)
	e.target = player
	player.global_position = hero_at
	player._hurt_cd = 0.0
	player._skill_invuln = 0.0
	e.attack.data = load(LOG)
	e.attack.state = EnemyAttack.State.READY
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	var out := BossMark.spawn(e)
	assert_int(out.size()).is_equal(1)
	var m := out[0] as LogRollMark
	assert_object(m).is_not_null()
	m.set_physics_process(false)
	return m


func _hp() -> int:
	return player.health.current


## 영웅을 띠의 along(way로 잰 px)에 세우고 치면 몇 초 뒤에 맞나 (안 맞으면 INF).
func _hit_at(along: float, side := 0.0) -> float:
	var m := _lay()
	player.health.current = player.health.max
	player.global_position = m.global_position + m.way() * along + m.way().orthogonal() * side
	var full := _hp()
	BossMark.fire(m.source)
	for i in 120:
		if _hp() < full:
			return i * DT
		if m.is_queued_for_deletion():
			break
		m._physics_process(DT)
	return INF


func test_the_hit_comes_when_the_log_reaches_the_body() -> void:
	var d := (load(LOG) as EnemyAttackData).marks
	for along: float in [-740.0, -400.0, 0.0, 400.0, 740.0]:
		var t := _hit_at(along)
		assert_float(absf(d.roll.at(t, d.band_length) - along)).override_failure_message("%s: %s초" % [along, t]).is_less_equal(d.roll.radius + d.roll.speed * DT)
	assert_float(_hit_at(-740.0)).is_equal(0.0)  # 띠의 시작은 전과 같은 때 (이르지 않다)
	assert_float(_hit_at(0.0, d.band_width * 0.5 + 2.0)).is_equal(INF)
	assert_float(_hit_at(-d.band_length * 0.5 - 5.0)).is_equal(INF)  # 띠 밖은 굴러 오는 통나무가 지나도 안 맞는다


func test_behind_the_log_is_safe_and_the_front_is_not() -> void:
	var m := _lay()
	player.global_position = m.global_position + m.way() * 700.0 + m.way().orthogonal() * 200.0
	var full := _hp()
	BossMark.fire(m.source)
	assert_bool(m.struck).is_false()
	for i in 40:
		m._physics_process(DT)
	var here := m.global_position + m.way() * m.far()
	assert_bool(m.contains(here - m.way() * 60.0)).is_false()
	assert_bool(m.contains(here + m.way() * 60.0)).is_true()
	assert_bool(m.shown_warning()).is_true()
	player.global_position = here - m.way() * 60.0  # 지나간 자리로 걸어 들어감
	for i in 60:
		m._physics_process(DT)
	assert_int(_hp()).is_equal(full)
	assert_bool(m.done).is_true()


## 한 번만 맞고, 먼저 피했어도 통나무 앞에 돌아와 서면 맞는다. 내닫아 지나가면 안 맞는다.
func test_one_hit_and_a_dash_goes_through() -> void:
	var m := _lay()
	var full := _hp()
	m._evaded = true
	BossMark.fire(m.source)
	for i in 100:
		if not m.struck:
			m._physics_process(DT)
	assert_int(_hp()).is_equal(full - m.damage)
	assert_bool(m.hit).is_true()
	player.health.current = full
	var n := _lay()
	BossMark.fire(n.source)
	player._dash_time_left = 0.1
	for i in 100:
		if not n.struck:
			n._physics_process(DT)
	assert_int(_hp()).is_equal(full)
	assert_bool(n.done).is_true()
	player._dash_time_left = 0.0


## 예고가 끊기면 구르지 않고, 다음 공격이 구르는 통나무를 다시 치지 않는다.
func test_broken_windup_never_rolls_and_no_second_strike() -> void:
	var m := _lay()
	m.source.attack.cancel()
	m._physics_process(DT)
	assert_bool(m.struck).is_true()
	assert_bool(m.done).is_false()
	var n := _lay(Vector2(0, 300))
	player.global_position = Vector2(3000, 0)
	BossMark.fire(n.source)
	n._physics_process(DT)
	var age := n._age
	BossMark.fire(n.source)
	assert_float(n._age).is_equal(age)
	assert_bool(n.struck).is_false()


## 그림은 판정과 같은 자리에 있고, 영웅에게 닿은 뒤에도 마저 구른다. 끊기거나 치워진 띠의 통나무는 같이 사라진다.
func test_the_picture_is_where_the_hit_is() -> void:
	for swept in [false, true]:
		var m := _lay()
		var f: LogRollFx = null
		for c in world.get_children():
			if c is LogRollFx and (c as LogRollFx).mark == m:
				f = c
		assert_object(f).is_not_null()
		f.set_process(false)
		player.global_position = Vector2(3000, 0)
		BossMark.fire(m.source)
		for i in 20:
			m._physics_process(DT)
			f._process(DT)
		assert_float(f.d.at(f._t, f.band)).is_equal_approx(m.far(), 0.01)
		assert_int(f._next).is_greater(0)
		if swept:
			m.struck = true
		else:
			m._end()
		m.free()
		assert_bool(f.is_queued_for_deletion()).is_equal(swept)


func test_the_look_is_full_inside_the_band() -> void:
	var d := (load(LOG) as EnemyAttackData).marks.roll
	assert_float(d.at(0.0, 1500.0)).is_equal(-750.0)
	assert_float(d.at(d.span(1500.0), 1500.0)).is_equal_approx(750.0, 0.01)
	assert_float(d.alpha(0.0, 1500.0)).is_equal(1.0)
	assert_float(d.alpha(d.span(1500.0), 1500.0)).is_equal(1.0)
	assert_float(d.alpha(-d.lead - 0.01, 1500.0)).is_equal(0.0)
	assert_float(d.alpha(d.span(1500.0) + d.after + d.fade + 0.01, 1500.0)).is_equal(0.0)
