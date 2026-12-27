extends GdUnitTestSuite
## 묵포공의 움직이는 것들 (12-23): 벌은 한 줄기로 예고 원 바깥만 돈다.

const SQUIRREL := preload("res://data/enemies/mukpodo_squirrel.tres")


func test_bees_circle_outside_the_tell() -> void:
	var b: BeeStream = auto_free(BeeStream.new())
	b.d = BeeStreamData.new()
	b.ring = 120.0 + b.d.clear
	b._vel = Vector2(b.d.speed, 0)
	b._path.append(Vector2.ZERO)
	for i in 90:
		b.lead(1.0 / 60.0)
		if i > 30:
			assert_float(b._head.length()).is_between(121.0, 230.0)
	assert_float(b.trail(200.0).distance_to(b._head)).is_less_equal(200.5)
	assert_float(b.trail(200.0).distance_to(b._head)).is_greater(60.0)  # 뒤처져 줄을 짓는다


func test_only_the_boss_uses_them() -> void:
	var el: BossElementSet = SQUIRREL.attack_fx.element
	assert_object(el.stream).is_not_null()
	assert_object((load("res://data/vfx/enemy/garden_fx.tres") as EnemyFxSet).element).is_null()  # 정예·중장은 빌려 쓴다: 예전대로


## 33 앞발 할퀴기 첫 타: 부채 대신 나란한 발톱 세 줄. 가만히 서면 가운데 줄에 맞고, 줄 사이 틈(영웅 몸보다 넓다)이나 옆으로 비키면 안 맞는다.
func test_claw_is_three_lines_with_safe_gaps() -> void:
	var d: EnemyAttackData = SQUIRREL.patterns[0]
	assert_str(d.move_name).is_equal("앞발 할퀴기")
	assert_bool(d.swept()).is_true()
	assert_int(d.pick_kind).is_equal(int(EnemyAttackData.Kind.CONE))
	assert_float(d.line_gap).is_greater(52.0)  # 영웅 몸 지름 = Player.body_radius 26 × 2
	for aim: Vector2 in [Vector2.DOWN, Vector2(0.6, -0.8)]:
		var a := EnemyAttack.new(d, 0.0)
		a.aim_origin = Vector2.ZERO
		a.aim_dir = aim
		for y: float in [50.0, 110.0, 180.0]:
			assert_bool(a.contains(aim * y)).override_failure_message("%d" % y).is_true()
		assert_bool(a.contains(aim * 231.0)).is_false()  # 옛 부채(230)보다 멀리 닿지 않는다
		var rows := d.strips(Vector2.ZERO, aim)
		assert_int(rows.size()).is_equal(3)
		for i in rows.size():
			var mid: Vector2 = (rows[i][0] + rows[i][1]) * 0.5
			assert_bool(a.contains(mid)).is_true()  # 예고하는 줄 = 맞는 줄
			if i > 0:
				var gap: Vector2 = (mid + (rows[i - 1][0] + rows[i - 1][1]) * 0.5) * 0.5
				var n := d.tilt_dir(aim).orthogonal()
				for k: float in [-27.0, 0.0, 27.0]:
					assert_bool(a.contains(gap + n * k)).override_failure_message("틈 %d %.0f" % [i, k]).is_false()


## 발톱 획은 맞는 줄 안에서만 긋는다.
func test_claw_strokes_stay_on_the_lines() -> void:
	var d: EnemyAttackData = SQUIRREL.patterns[0]
	var c := (load("res://data/vfx/enemy/mukpo_fx.tres") as EnemyFxSet).element.cut_for("앞발 할퀴기", d)
	assert_object(c).is_not_null()
	var a := EnemyAttack.new(d, 0.0)
	a.aim_origin = Vector2.ZERO
	a.aim_dir = Vector2.RIGHT
	for ax: Array in d.strips(Vector2.ZERO, a.aim_dir):
		var fx: BladeCutFx = auto_free(BladeCutFx.play(self, c, ax[0], ax[1], float(ax[2]), a.aim_dir))
		var mid: Vector2 = (ax[0] + ax[1]) * 0.5
		for i in 21:
			for px: float in [0.0, BladeCutFx.thickness(c, i / 20.0, fx._w) - 1.0]:
				var p := fx.to_global(fx.at(i / 20.0, px))
				assert_bool(a.contains(mid + (p - mid) * 0.99)).override_failure_message("%d %.0f" % [i, px]).is_true()
