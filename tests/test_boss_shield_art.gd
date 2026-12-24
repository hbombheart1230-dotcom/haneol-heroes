extends GdUnitTestSuite
## 오시와케 방패벽의 진짜 방패 (BossShieldArt, 12-24): 땅에서 솟아 서고 수명 끝에 가라앉는다. 그림만 — 몸 크기·막기는 그대로.
## 떠 있던 널판 그림은 방패벽과 필살 첫 수에서 빠졌다.

const SHIELD := "res://data/enemies/silla_boss_shield.tres"


func test_rise_and_sink_curve() -> void:
	assert_float(BossShieldArt.risen(0.0, INF)).is_equal(0.0)
	assert_float(BossShieldArt.risen(BossShieldArt.RISE_TIME * 0.8, INF)).is_equal_approx(BossShieldArt.OVERSHOOT, 0.01)
	assert_float(BossShieldArt.risen(BossShieldArt.RISE_TIME, INF)).is_equal(1.0)
	assert_float(BossShieldArt.risen(3.0, BossShieldArt.SINK_TIME * 0.5)).is_equal_approx(0.5, 0.01)
	assert_float(BossShieldArt.risen(3.0, 0.0)).is_equal(0.0)


func test_one_picture_per_shield_body_unchanged() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.horde_enabled = false
	sp.target = auto_free(Node2D.new())
	add_child(sp.target)
	add_child(sp)
	sp.set_physics_process(false)
	var w := sp.spawn_at(load(SHIELD), Vector2.ZERO)
	w.set_physics_process(false)
	var l := Lifetime.attach(sp, w, 4.0)
	var r := w.body_radius
	var a := BossShieldArt.ensure(w)
	assert_object(BossShieldArt.ensure(w)).is_same(a)
	assert_object(a.life).is_same(l)
	a._process(0.1)
	assert_float(a._k).is_between(0.3, 1.1)
	assert_float(w.body_radius).is_equal(r)
	assert_vector(w.scale).is_equal(Vector2.ONE)


func test_floating_plank_is_gone() -> void:
	for f in ["res://data/enemies/silla_relief_chief.tres", "res://data/vfx/enemy/oshiwake_fx.tres"]:
		assert_bool(FileAccess.get_file_as_string(f).contains("oshiwake_wall")).override_failure_message(f).is_false()
