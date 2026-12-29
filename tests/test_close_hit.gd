extends GdUnitTestSuite
## 붙은 적 평타 (37, 사용자 "사임당 안쪽이 안 맞아"): 몸이 붙은 앞쪽 적과 겨눈 적은 타별 부채꼴이 좁아도 맞는다.
## 먼 적의 부채꼴과 뒤쪽 적은 예전 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DT := 1.0 / 60.0

var p: Player
var a: AutoAttack


func after_test() -> void:
	GameTime.reset_all()
	BladeBite.reset()


func _hero(id: String) -> void:
	p = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/%s.tres" % id)
	add_child(p)
	p.set_physics_process(false)
	p.contact = SheetContact.new(p.hero.sprite_sheet, p.hero.blade_bite.clip_contact)
	a = AutoAttack.new()
	a.name = "AutoAttack"
	a.player = p
	a.data = p.hero.attack
	p.add_child(a)
	a.set_physics_process(false)
	p.facing = Vector2.RIGHT


func _foe(deg: float, px: float) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = SOLDIER
	add_child(e)
	e.set_physics_process(false)
	e.global_position = p.global_position + Vector2.from_angle(deg_to_rad(deg)) * px
	e.health.max = 99999
	e.health.current = 99999
	return e


func _hurt(e: Enemy) -> bool:
	return e.health.current < e.health.max


## 진짜 손 평타 한 타 (내딛기와 걷기 포함).
func _swing(step: int, list: Array) -> void:
	a.manual_strike(step, false, list)
	for i in 60:
		if not a.swing_pending():
			return
		p.position += PlayerMove.compute(p, DT) * DT
		a.tick(DT, list)


func test_saimdang_second_swing_hits_touching_foes_in_front() -> void:
	for deg: float in [-40.0, 40.0]:
		_hero("shin_saimdang")
		var front := _foe(0.0, 49.0)
		var side := _foe(deg, 50.0)
		_swing(2, [front, side])
		assert_bool(_hurt(front)).is_true()
		assert_bool(_hurt(side)).override_failure_message("붙은 적 %d도" % int(deg)).is_true()


## 살짝 벌어진 앞쪽 적 (몸 사이 28px)도 2타에 맞고, 옆으로 벌어진 적은 아니다. 순신·광개토는 이 값이 없다.
func test_saimdang_second_swing_hits_slightly_parted_foes_in_front() -> void:
	_hero("shin_saimdang")
	a.chain_step = 2
	a._swing_dir = Vector2.RIGHT
	var front := _foe(41.0, 0.0)
	front.global_position = Vector2.from_angle(deg_to_rad(41.0)) * (26.0 + front.body_radius * front.size_mult + 28.0)
	var side := _foe(0.0, 0.0)
	side.global_position = Vector2.from_angle(deg_to_rad(-70.0)) * (26.0 + side.body_radius * side.size_mult + 28.0)
	MeleeStrike.strike(a, Vector2.ZERO, [front, side])
	assert_bool(_hurt(front)).is_true()
	assert_bool(_hurt(side)).is_false()
	for id: String in ["yi_sun_sin", "gwanggaeto"]:
		assert_float((load("res://data/heroes/%s.tres" % id) as HeroData).attack.near_gap).is_equal(0.0)


func test_foes_behind_and_far_edges_stay_unhit() -> void:
	_hero("shin_saimdang")
	var front := _foe(0.0, 49.0)
	var back := _foe(180.0, 50.0)
	var wide := _foe(35.0, 150.0)  # 2타의 먼 부채꼴(44도) 밖
	_swing(2, [front, back, wide])
	assert_bool(_hurt(front)).is_true()
	assert_bool(_hurt(back)).is_false()
	assert_bool(_hurt(wide)).is_false()


## 겨눈 적은 걸으며 쳐서 옆으로 비껴도, 겹쳐 지나쳐도 맞는다. 세 영웅의 모든 타.
func test_the_aimed_foe_is_never_lost_up_close() -> void:
	for id: String in ["shin_saimdang", "yi_sun_sin", "gwanggaeto"]:
		for step in range(ComboSteps.next_step(0, (load("res://data/heroes/%s.tres" % id) as HeroData).attack), 4):
			for px: float in [20.0, 40.0, 60.0]:
				for deg: float in [0.0, 40.0, 90.0]:
					_hero(id)
					var foe := _foe(0.0, px)
					p.set_move_input(Vector2.from_angle(deg_to_rad(deg)))
					for i in 20:
						PlayerMove.compute(p, DT)
					_swing(step, [foe])
					assert_bool(_hurt(foe)).override_failure_message("%s %d타 %dpx 걷기 %d도" % [id, step, int(px), int(deg)]).is_true()


func test_off_by_default() -> void:
	var d := BasicAttackData.new()
	assert_float(d.close_gap).is_less(0.0)
	assert_float(d.aimed_gap).is_less(0.0)
	assert_float(d.near_gap).is_equal(0.0)


## 몸이 큰 대장이라도 먼 사거리는 늘지 않고, 몸이 닿으면 맞는다.
func test_big_bodies_do_not_stretch_the_reach() -> void:
	_hero("yi_sun_sin")
	a.chain_step = 1
	var big := _foe(0.0, 185.0)  # 1타 사거리 155 밖, 몸 사이는 90 안
	big.body_radius = 98.0
	a.aimed = big
	a._swing_dir = Vector2.RIGHT
	MeleeStrike.strike(a, p.global_position, [big])
	assert_bool(_hurt(big)).is_false()
	big.global_position = Vector2.from_angle(deg_to_rad(80.0)) * 120.0
	MeleeStrike.strike(a, p.global_position, [big])
	assert_bool(_hurt(big)).is_true()


func test_auto_swing_keeps_the_aimed_foe_and_forgets_a_gone_one() -> void:
	_hero("shin_saimdang")
	var foe := _foe(0.0, 40.0)
	p.set_move_input(Vector2.DOWN)
	for i in 20:
		PlayerMove.compute(p, DT)
	for i in 60:
		p.position += PlayerMove.compute(p, DT) * DT
		a.tick(DT, [foe])
		if _hurt(foe):
			break
	assert_bool(_hurt(foe)).is_true()
	var gone: Enemy = ENEMY_SCENE.instantiate()
	add_child(gone)
	a.aimed = gone
	gone.free()
	var other := _foe(180.0, 40.0)
	a.chain_step = 2
	a._swing_dir = Vector2.RIGHT
	p.global_position = Vector2.ZERO
	other.global_position = Vector2(-40, 0)
	MeleeStrike.strike(a, Vector2.ZERO, [other])
	assert_bool(_hurt(other)).is_false()
