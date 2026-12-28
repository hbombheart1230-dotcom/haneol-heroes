extends GdUnitTestSuite
## 오시와케 어려움: 창 양옆 띠가 창보다 0.6초 뒤에 터진다 (FlankWait, 12-28). 창을 내닫아 피하고 띠에 내려앉아도 나갈 틈.

const OSHI := "res://data/enemies/silla_relief_chief.tres"
const HEROES := ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]
const DT := 1.0 / 60.0


func after_test() -> void:
	BossSim.reset_globals()


func _hero(id: String) -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	var d := load("res://data/heroes/%s.tres" % id) as HeroData
	p.move_speed = d.move_speed
	p.dash_distance = d.dash_distance
	p.dash_duration = d.dash_duration
	p.max_dash_charges = d.max_dash_charges
	return p


func _boss(mode: int, p: Player, path := OSHI) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = load(path)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	add_child(sp)
	sp.add_child(e)
	e.set_physics_process(false)
	e.target = p
	e.difficulty_mode = mode
	return e


func _spear(e: Enemy) -> EnemyAttackData:
	for a: EnemyAttackData in e.data.patterns:
		if a.move_name == "방패벽":
			return a.follow_up
	return null


## 창 예고를 열고 띠를 깐다.
func _lay(e: Enemy, p: Player) -> Array[BossMark]:
	p.global_position = Vector2(0, 280)
	e.attack.data = _spear(e)
	assert_bool(e.attack.begin_windup(e.global_position, p)).is_true()
	return BossMark.spawn(e)


func test_only_hard_waits() -> void:
	for mode in 3:
		var p := _hero("gwanggaeto")
		var e := _boss(mode, p)
		var marks := _lay(e, p)
		assert_int(marks.size()).is_equal(2)
		BossMark.fire(e)
		assert_float(marks[0]._fire_left).override_failure_message("난이도 %d" % mode).is_equal_approx(0.6 if mode == 1 else 0.15, 0.001)


func test_other_bosses_do_not_wait() -> void:
	var seen := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d and d.boss_feel and d.id != &"silla_relief_chief":
			seen += 1
			assert_array(Array(d.boss_feel.flank_wait_by_level)).override_failure_message(f).is_empty()
	assert_int(seen).is_greater(10)


## 띠는 예고 시작부터 터질 때까지 끊기지 않고 보이며 차오른다. 창이 칠 때는 아직 덜 찼고, 터지기 직전에 다 찬다.
func test_the_band_fills_until_it_strikes() -> void:
	var p := _hero("gwanggaeto")
	var e := _boss(1, p)
	var m := _lay(e, p)[0]
	var last := -0.001
	while e.attack._timer > DT:
		e.attack._timer -= DT
		assert_bool(m.shown_warning()).is_true()
		assert_float(FlankWait.filled(m)).is_greater_equal(last)
		last = FlankWait.filled(m)
	assert_float(last).is_between(0.4, 0.75)
	BossMark.fire(e)
	e.attack.cancel()
	assert_float(FlankWait.filled(m)).is_equal_approx(last, 0.05)
	p.global_position = Vector2(0, -400)
	var n := 0
	while n < 60:
		m._physics_process(DT)
		n += 1
		if m.struck:
			break
		assert_bool(m.shown_warning()).is_true()
		assert_float(FlankWait.filled(m)).is_greater_equal(last)
		last = FlankWait.filled(m)
	assert_float(n * DT).is_between(0.55, 0.65)
	assert_float(last).is_greater(0.95)


## 창 0.15초 전에 옆으로 내닫으면 네 영웅 모두 띠 안에 내려앉는다. 거기서 한 번 더 내닫거나 (알아채는 데 0.3초를 써도) 걸어서 나간다.
func test_every_hero_can_leave_the_band() -> void:
	for id: String in HEROES:
		var p := _hero(id)
		var e := _boss(1, p)
		var marks := _lay(e, p)
		var x := PlayerDash.reach_with(p, 1.0, 1.0)
		var spot := Vector2(x, 280)
		var inside: Array = marks.filter(func(m: BossMark) -> bool: return m.contains(spot))
		assert_int(inside.size()).override_failure_message("%s 첫 내닫기 %d" % [id, x]).is_equal(1)
		assert_int(p.max_dash_charges).is_greater_equal(2)
		assert_bool((inside[0] as BossMark).contains(Vector2(x * 2.0, 280))).override_failure_message("%s 둘째 내닫기" % id).is_false()
		assert_float(0.3 + p.dash_duration + p.dash_glide_time).override_failure_message("%s 내닫기 시간" % id).is_less(0.6)
		var edge := x
		while (inside[0] as BossMark).contains(Vector2(edge, 280)):
			edge += 1.0
		var left := 0.6 - maxf(p.dash_duration + p.dash_glide_time - 0.15, 0.0)
		var need := (edge - x) / p.move_speed
		print("[띠 나가기] %s 내닫기 %.0fpx, 남은 %.0fpx, 걷기 %.2f초 / 남은 %.2f초" % [id, x, edge - x, need, left])
		assert_float(need).override_failure_message("%s 걷기" % id).is_less(left - 0.1)


## 창을 친 뒤 대장이 쓰러지면 남은 띠는 치지 않는다.
func test_a_dead_boss_does_not_strike_later() -> void:
	var p := _hero("gwanggaeto")
	var e := _boss(1, p)
	var m := _lay(e, p)[0]
	p.global_position = m.global_position
	BossMark.fire(e)
	var hp := p.health.current
	e.health.current = 0
	m._physics_process(DT)
	assert_bool(m.struck).is_true()
	assert_int(p.health.current).is_equal(hp)


## 호위는 늦춘 띠가 터질 때까지 빈틈을 메우지 않는다.
func test_the_escort_waits_for_the_band() -> void:
	var p := _hero("gwanggaeto")
	var e := _boss(1, p)
	_lay(e, p)
	e.attack.state = EnemyAttack.State.RECOVER
	e.attack._since_strike = 0.3
	assert_bool(BossEscort.resting(e.attack)).is_false()
	e.attack._since_strike = 0.65
	assert_bool(BossEscort.resting(e.attack)).is_true()


## 광폭처럼 회복이 짧아도 띠가 터질 때까지 다음 공격(이어치기 포함)을 시작하지 않는다. 띠가 없으면 짧은 회복 그대로.
func test_the_boss_recovers_until_the_band_strikes() -> void:
	for mode: int in [0, 1]:
		var p := _hero("gwanggaeto")
		var e := _boss(mode, p)
		var m := _lay(e, p)[0]
		BossMark.fire(e)
		e.attack.state = EnemyAttack.State.RECOVER
		e.attack._timer = 0.12
		p.global_position = Vector2(0, -400)
		var n := 0
		while e.attack.state == EnemyAttack.State.RECOVER and n < 90:
			if is_instance_valid(m) and not m.struck:
				m._physics_process(DT)
			e.attack._timer -= DT
			n += 1
			if e.attack._timer <= 0.0:
				break
		assert_float(n * DT).override_failure_message("난이도 %d" % mode).is_between(0.55 if mode == 1 else 0.08, 0.68 if mode == 1 else 0.2)


func test_a_broken_boss_drops_the_band() -> void:
	var p := _hero("gwanggaeto")
	var e := _boss(1, p)
	var m := _lay(e, p)[0]
	BossMark.fire(e)
	e.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() + 3.0)
	var hp := p.health.current
	p.global_position = m.global_position
	m._physics_process(DT)
	assert_bool(m.struck).is_true()
	assert_int(p.health.current).is_equal(hp)
