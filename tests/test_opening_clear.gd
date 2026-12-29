extends GdUnitTestSuite
## 빈틈이 끝난 틀에 소용돌이를 한 번 지운다: 남으면 '지금 치면 더 아프다'는 틀린 신호 (12-29). 졸병과 정예 모두.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
var _n := 0


func before_test() -> void:
	EnemyAttack.active_windups = 0


func test_opening_swirl_goes_when_the_opening_ends() -> void:
	for id: String in ["waegun_soldier", "waegun_elite"]:
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		p.hero = preload("res://data/heroes/yi_sun_sin.tres")
		add_child(p)
		var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
		e.data = load("res://data/enemies/%s.tres" % id)
		e.position = Vector2(0, -900)
		e.target = p
		add_child(e)
		var a := e.attack
		a.state = EnemyAttack.State.RECOVER
		a._timer = 0.05
		e.draw.connect(func() -> void: _n += 1)
		for i in 30:
			_n = 0
			await get_tree().physics_frame
			if a.state != EnemyAttack.State.RECOVER:
				break
		assert_int(a.state).is_equal(EnemyAttack.State.READY)
		a.hold(5.0)  # 곧바로 새 예고를 하지 않게
		await get_tree().physics_frame
		await get_tree().process_frame
		assert_int(_n).is_greater(0)  # 끝난 틀에 지움
		_n = 0
		for i in 4:
			await get_tree().physics_frame
		assert_int(_n).is_equal(0)  # 한 번만
		e.set_physics_process(false)
