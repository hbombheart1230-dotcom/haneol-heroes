extends GdUnitTestSuite
## 치는 순간에 보일 칸 (EnemyAttackData.strike_cell, 12-28 "잡몹들한테 왜 맞는지 모르게 맞는"): 무기가 앞으로 나온 칸을 피해가 나는 때에 맞춘다.
## 그림 칸만 바뀌고 예고·피해·경직·탄 자리는 그대로.

const IDS: Array[String] = ["chaser", "cc_beetle", "mk_beetle", "cc2_beetle"]


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	return p


func test_only_baked_melee_grunts_and_a_real_frame() -> void:
	for id in IDS:
		var d: EnemyData = load("res://data/enemies/%s.tres" % id)
		assert_int(d.attack.strike_cell).is_between(d.sprite_sheet.strike_frame("attack") + 1, d.sprite_sheet.frame_count("attack") - 1)
		assert_int(d.attack.kind).is_equal(EnemyAttackData.Kind.SLAM)
		assert_bool(ResourceLoader.exists("res://data/live3d/%s.tres" % id)).is_false()


## 실제 적의 그림: 예고 동안은 그 앞 칸까지, 친 순간 정한 칸.
func test_sprite_shows_the_cell_when_it_strikes() -> void:
	for id in IDS:
		var p := _player()
		var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
		e.data = load("res://data/enemies/%s.tres" % id)
		e.position = Vector2(60, 0)
		e.target = p
		add_child(e)
		var a := e.attack
		a.state = EnemyAttack.State.READY
		assert_bool(EnemyAttackPhase.begin(a, e.global_position, p)).is_true()
		a._timer = 0.001
		EnemySprite.update(e, true)
		assert_int(e.sprite.frame).is_equal(e.data.attack.strike_cell - 1)
		a.tick(0.01, e.global_position, p)
		assert_int(a.state).is_equal(EnemyAttack.State.RECOVER)
		EnemySprite.update(e, true)
		assert_int(e.sprite.frame).is_equal(e.data.attack.strike_cell)


func test_timing_and_damage_stay() -> void:
	for id in IDS:
		var d: EnemyAttackData = (load("res://data/enemies/%s.tres" % id) as EnemyData).attack
		var plain := d.duplicate() as EnemyAttackData
		plain.strike_cell = -1
		assert_array(_play(d)).is_equal(_play(plain))


## 예고를 1/60초씩 돌려 [친 틱, 준 피해, 다시 준비된 틱].
func _play(d: EnemyAttackData) -> Array:
	var p := _player()
	var a := EnemyAttack.new(d)
	assert_bool(EnemyAttackPhase.begin(a, Vector2(50, 0), p)).is_true()
	a.target_point = p.global_position
	var hp := p.health.current
	var struck := -1
	var ready_at := -1
	for i in 400:
		if a.tick(1.0 / 60.0, Vector2(50, 0), p) != EnemyAttack.Result.NONE and struck < 0:
			struck = i
		if struck >= 0 and a.state == EnemyAttack.State.READY:
			ready_at = i
			break
	assert_int(struck).is_greater(0)
	return [struck, hp - p.health.current, ready_at]
