extends GdUnitTestSuite
## 맞은 기록 insides 칸 (31, HitRecordInside): 내닫는 순간 살아 있는 예고마다 안이었나·내린 자리가 안인가. 읽기만 한다.

var _p: Player
var _reach := 0.0


func before_test() -> void:
	_p = auto_free(Player.new())
	_p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(_p)
	_p.set_physics_process(false)
	_p.global_position = Vector2.ZERO
	_p.dash.charges = _p.dash.max_charges
	assert_bool(_p.request_dash(Vector2.RIGHT)).is_true()  # 오른쪽으로 내닫는 중
	_reach = PlayerDash.reach_now(_p)


func _foe(at: Vector2, kind: EnemyAttackData.Kind, aim: Vector2, target := Vector2.ZERO, state := EnemyAttack.State.WINDUP) -> Enemy:
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/jurchen_soldier.tres")
	add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	e.global_position = at
	var d := EnemyAttackData.new()
	d.kind = kind
	d.length = 300.0
	d.width = 60.0
	d.radius = 80.0
	e.attack.data = d
	e.attack.state = state
	e.attack.aim_origin = at
	e.attack.aim_dir = aim
	e.attack.target_point = target
	return e


func _cells(list: Array) -> Array:
	var s := HitRecordInside.cell(_p, list)
	return [] if s == "" else Array(s.split("|")).map(func(x: String) -> Array: return Array(x.split(":")).slice(1))


func test_no_telegraph_is_empty() -> void:
	assert_array(_cells([])).is_empty()
	assert_array(_cells([_foe(Vector2(0, -200), EnemyAttackData.Kind.CHARGE, Vector2.DOWN, Vector2.ZERO, EnemyAttack.State.READY)])).is_empty()


## 안에 있다가 옆으로 나감 = 1, 0. 거리는 닿지만 방향이 빗나간 예고 = 0, 0.
func test_inside_and_outside() -> void:
	assert_array(_cells([_foe(Vector2(0, -200), EnemyAttackData.Kind.CHARGE, Vector2.DOWN)])).is_equal([["charge", "1", "0", "200"]])
	assert_array(_cells([_foe(Vector2(0, -200), EnemyAttackData.Kind.CHARGE, Vector2.UP)])).is_equal([["charge", "0", "0", "200"]])


## 밖에서 안으로 내닫음 = 0, 1. 여러 예고가 겹치면 가까운 차례로 모두.
func test_landing_inside_and_overlap() -> void:
	var slam := _foe(Vector2(400, 0), EnemyAttackData.Kind.SLAM, Vector2.LEFT, Vector2(_reach, 0))
	assert_array(_cells([slam])).is_equal([["slam", "0", "1", "400"]])
	var charge := _foe(Vector2(0, -200), EnemyAttackData.Kind.CHARGE, Vector2.DOWN)
	assert_array(_cells([slam, charge])).is_equal([["charge", "1", "0", "200"], ["slam", "0", "1", "400"]])


## 내린 자리는 실제로 간 거리와 같다: 보통 내닫기, 그리고 파란 칸을 쓴 긴 내닫기 (기록이 DashAutoSkill보다 먼저 불려도 뒤에 불려도).
func test_reach_matches_the_real_dash() -> void:
	for full: bool in [false, true]:
		for first: bool in [true, false]:
			var p: Player = auto_free(Player.new())
			p.hero = _p.hero
			var c := SkillCaster.new()
			c.name = "SkillCaster"
			p.add_child(c)
			add_child(p)
			p.set_physics_process(false)
			c.set_physics_process(false)
			c.set_process(false)
			p.global_position = Vector2(0, 3000)
			var got: Array[float] = []
			var note := func(_d: Vector2) -> void: got.append(HitRecordInside.reach(p))
			if first:
				p.dash_started.connect(note)
			c.dash_auto.attach(p)
			if not first:
				p.dash_started.connect(note)
			if full:
				for i in 50:
					c.dash_auto.walk.tick(1.0 / 60.0, Vector2(380, 0), 380.0, false, p.dash.charges)
			assert_bool(c.dash_auto.walk.full()).is_equal(full)
			assert_bool(p.request_dash(Vector2.RIGHT)).is_true()
			assert_bool(c.dash_auto.walk.long_dash).is_equal(full)
			for i in 90:
				p.global_position += p.compute_velocity(1.0 / 60.0) / 60.0
			assert_array(got).has_size(1)
			assert_float(got[0]).override_failure_message("긴 %s 먼저 %s: 셈 %.0f 실제 %.0f" % [full, first, got[0], p.global_position.x]).is_equal_approx(p.global_position.x, 12.0)


## 함께 터지는 표시와 필살의 굳는 범위도 적고, 감춘 표시는 안 적는다.
func test_marks_and_pilsal() -> void:
	var e := _foe(Vector2(0, -200), EnemyAttackData.Kind.CHARGE, Vector2.UP)
	var m: BossMark = auto_free(BossMark.new())
	m.data = BossMarkData.new()
	m.data.radius = 50.0
	m.source = e
	add_child(m)
	m.set_physics_process(false)
	m.global_position = Vector2(_reach, 0)
	assert_array(_cells([e])).contains([["mark", "0", "1", str(roundi(_reach))]]).has_size(2)
	m._must_hidden = true
	assert_array(_cells([e])).has_size(1)
	e.set_meta(PilsalRange.CENTER, Vector2.ZERO)
	e.set_meta(PilsalRange.DIR, Vector2.DOWN)
	assert_array(_cells([e])).has_size(2)
	assert_bool(e.has_meta(PilsalRange.DODGED)).is_false()


## 쏘기는 바닥 범위가 없다.
func test_shot_has_no_area() -> void:
	assert_array(_cells([_foe(Vector2(0, -300), EnemyAttackData.Kind.SHOOT, Vector2.DOWN)])).is_equal([["shoot", "-", "-", "300"]])


func test_reads_only() -> void:
	var e := _foe(Vector2(0, -200), EnemyAttackData.Kind.CHARGE, Vector2.DOWN)
	seed(7)
	var want := randi()
	FightRng.seed_run(5)
	var fight := FightRng.f()
	seed(7)
	FightRng.seed_run(5)
	HitRecordInside.cell(_p, [e])
	assert_int(randi()).is_equal(want)
	assert_float(FightRng.f()).is_equal(fight)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_bool(e.attack._evaded).is_false()


## 옛 파일 (칸 30개)의 줄도 이름으로 읽힌다: 새 칸은 맨 뒤.
func test_column_is_last_and_line_stays_whole() -> void:
	assert_str(HitRecord.COLUMNS[-1]).is_equal("insides")
	var l := HitRecord.line({"row": "dash", "insides": HitRecordInside.cell(_p, [_foe(Vector2(0, -200), EnemyAttackData.Kind.CHARGE, Vector2.DOWN)])})
	assert_int(l.split(",").size()).is_equal(HitRecord.COLUMNS.size())
	assert_bool(l.ends_with("jurchen_soldier:charge:1:0:200")).is_true()
