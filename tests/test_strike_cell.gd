extends GdUnitTestSuite
## 치는 순간에 보일 칸 (EnemyAttackData.strike_cell, 12-28 "잡몹들한테 왜 맞는지 모르게 맞는"): 무기가 앞으로 나온 칸을 피해가 나는 때에 맞춘다.
## 그림 칸만 바뀌고 예고·피해·경직·탄 자리는 그대로.

const IDS: Array[String] = ["chaser", "cc_beetle", "mk_beetle", "cc2_beetle", "waegun_soldier", "tsushima_wako", "silla_wae_soldier",
	"silla_wae_jumper", "silla_wae_veteran", "yodong_soldier", "yodong_sapper", "yodong_spear", "noryang_ashigaru", "myeong_ashigaru",
	"noryang_assassin", "noryang_dark_ninja", "cc2_insect", "fg_call_soldier",
	"cc_mouse", "mk_mouse", "cc2_mouse"]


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
		assert_int(d.attack.strike_cell).is_between(d.sprite_sheet.strike_frame("attack"), d.sprite_sheet.frame_count("attack") - 1)
		assert_int(d.attack.peak_cell).is_between(1, d.attack.strike_cell - 1)
		assert_bool(d.attack.kind == EnemyAttackData.Kind.SHOOT).is_false()
		assert_object(d.attack.lob).is_null()  # 던지는 적: 항아리가 손을 떠나는 때는 맞는 때가 아니다
		assert_bool(ResourceLoader.exists("res://data/live3d/%s.tres" % id)).is_false()


## 실제 적의 그림: 빨리 젖히고, 머물고, 치기 바로 앞에 넘어가, 맞는 순간 치는 칸.
func test_sprite_rises_holds_and_lands_on_the_hit() -> void:
	for id in IDS:
		var p := _player()
		var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
		e.data = load("res://data/enemies/%s.tres" % id)
		e.position = Vector2(60, 0)
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		var a := e.attack
		assert_object(a.data).override_failure_message(id + ": 칸을 적은 공격을 실제로는 쓰지 않는다").is_same(e.data.attack)
		a.state = EnemyAttack.State.READY
		assert_bool(EnemyAttackPhase.begin(a, e.global_position, p)).is_true()
		var peak := a.data.peak_cell
		var strike := a.data.strike_cell
		var held := 0
		var steps := 0
		var last := 0
		while a.state == EnemyAttack.State.WINDUP and steps < 400:
			EnemySprite.update(e, true)
			assert_int(e.sprite.frame).is_between(last, strike - 1)  # 거꾸로 가지 않고, 치는 칸이 먼저 나오지 않는다
			last = e.sprite.frame
			held += int(last == peak)
			steps += 1
			a.tick(1.0 / 60.0, e.global_position, p)
		assert_float(held / float(steps)).is_greater(0.6)
		assert_int(a.state).is_equal(EnemyAttack.State.RECOVER)
		EnemySprite.update(e, true)
		assert_int(e.sprite.frame).is_equal(strike)


func test_timing_and_damage_stay() -> void:
	for id in IDS:
		var d: EnemyAttackData = (load("res://data/enemies/%s.tres" % id) as EnemyData).attack
		var plain := d.duplicate() as EnemyAttackData
		plain.strike_cell = -1
		plain.peak_cell = -1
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


## 칸을 적은 자료는 모두 위에서 실제로 돌려 본다: 무리 동작이 공격을 덮어쓰는 적(돌진하는 여진·4군 6진 졸병)에 적으면 헛값.
func test_every_marked_enemy_is_listed() -> void:
	for f in ResourceLoader.list_directory("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d and d.attack and (d.attack.strike_cell >= 0 or d.attack.peak_cell >= 0):
			assert_array(IDS).contains([f.get_basename()])


## 여러 적이 함께 쓰는 잔매(growth_jab)로 바뀌어도 그 적의 칸: 두 타 모두. 돌진으로 바뀌면 그대로 둔다.
func test_shared_jab_uses_the_foes_own_cells() -> void:
	var jab: EnemyAttackData = load("res://data/enemies/traits/growth_jab.tres")
	for id in IDS:
		var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
		e.data = load("res://data/enemies/%s.tres" % id)
		e.target = _player()
		add_child(e)
		e.set_physics_process(false)
		var own := Vector2i(e.data.attack.peak_cell, e.data.attack.strike_cell)
		for d: EnemyAttackData in [jab, jab.follow_up]:
			e.attack.data = d
			assert_vector(GruntSwing.cells(e)).is_equal(own)
		var run := EnemyAttackData.new()
		run.kind = EnemyAttackData.Kind.CHARGE
		e.attack.data = run
		assert_vector(GruntSwing.cells(e)).is_equal(Vector2i(-1, -1))


## 명량 검은 자객: 등 뒤로 뛰는 첫 동작은 그대로, 이어지는 찌르기(실제로 때리는 것)만 새 몸짓의 칸.
func test_follow_up_thrust_of_the_leaping_ninja() -> void:
	var d: EnemyData = load("res://data/enemies/myeong_dark_ninja.tres")
	assert_int(d.attack.strike_cell).is_equal(-1)
	var hit := d.attack.follow_up
	assert_int(hit.damage).is_greater(0)
	assert_int(hit.strike_cell).is_equal(d.sprite_sheet.strike_frame("attack"))
	assert_int(hit.peak_cell).is_between(1, hit.strike_cell - 1)
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = d
	e.target = _player()
	add_child(e)
	e.set_physics_process(false)
	assert_vector(GruntSwing.cells(e)).is_equal(Vector2i(-1, -1))
	e.attack.data = hit
	assert_vector(GruntSwing.cells(e)).is_equal(Vector2i(hit.peak_cell, hit.strike_cell))
