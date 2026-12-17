extends GdUnitTestSuite
## 광폭 외침 먹 고리 (FrenzyRing, 12-17): 퍼지는 띠에 닿으면 작게 다침, 고리 하나에 한 번·틈, 옅어진 고리·안쪽·바깥은 안전, 빨강 없음.

const D := preload("res://data/combat/frenzy_ring.tres")
const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = YI
	p.set_physics_process(false)
	return p


func _p(t: float, r: float = 200.0) -> Dictionary:
	return {"c": Vector2.ZERO, "r": r, "t": t, "hit": false}


func test_data_values() -> void:
	assert_bool(D.enabled).is_true()
	assert_int(D.hero_damage).is_between(1, 10)  # 작게 (영웅 최대 100)
	assert_float(D.grace).is_greater_equal(D.every)  # 고리 하나에 한 번이 넘지 않게
	assert_bool(D.color.r > D.color.g * 2.0 and D.color.r > 0.3).is_false()  # 빨강 아님 (예고 전용)
	assert_bool(D.splash_color.r > 0.3).is_false()


func test_radius_grows_like_fx_ring() -> void:
	assert_float(FrenzyRing.radius_at(200.0, 0.0, D)).is_equal_approx(200.0 * D.grow_from, 0.01)
	assert_float(FrenzyRing.radius_at(200.0, D.grow, D)).is_equal_approx(200.0, 0.01)
	assert_float(FrenzyRing.radius_at(200.0, 0.5, D)).is_equal_approx(200.0, 0.01)
	var feel := load("res://data/feel/combat_feel.tres")
	assert_float(D.grow).is_equal_approx(float(feel.get("fx_ring_grow")), 0.0001)  # 그림과 같은 퍼짐


func test_touch_band_only() -> void:
	var t := D.grow + 0.05
	assert_bool(FrenzyRing.touches(_p(t), Vector2(190, 0), 20.0, D)).is_true()  # 띠 위
	assert_bool(FrenzyRing.touches(_p(t), Vector2(60, 0), 20.0, D)).is_false()  # 안쪽 (우두머리 곁)
	assert_bool(FrenzyRing.touches(_p(t), Vector2(260, 0), 20.0, D)).is_false()  # 바깥
	assert_bool(FrenzyRing.touches(_p(D.life * D.hit_until + 0.01), Vector2(190, 0), 20.0, D)).is_false()  # 옅어진 고리


func test_hits_once_per_ring_with_grace() -> void:
	var player := _player()
	var n := auto_free(FrenzyRing.new()) as FrenzyRing
	n.data = D
	n.player = player
	player.global_position = Vector2(190, 0)
	n.pulses = [_p(D.grow + 0.05), _p(D.grow + 0.05)]
	var hp0 := player.health.current
	n._check_hero()
	n._check_hero()
	assert_int(n.hits).is_equal(1)  # 두 고리가 겹쳐도 틈 동안 한 번
	assert_int(hp0 - player.health.current).is_equal(D.hero_damage)
	n._grace = 0.0
	player.health.current = hp0
	n.pulses = [_p(D.grow + 0.05)]
	n.pulses[0]["hit"] = true
	n._check_hero()
	assert_int(n.hits).is_equal(1)  # 이미 친 고리는 다시 안 침


func test_disabled_no_hit() -> void:
	var d := D.duplicate() as FrenzyRingData
	d.enabled = false
	var player := _player()
	var n := auto_free(FrenzyRing.new()) as FrenzyRing
	n.data = d
	n.player = player
	player.global_position = Vector2(190, 0)
	n.pulses = [_p(D.grow + 0.05)]
	n._check_hero()
	assert_int(n.hits).is_equal(0)
	assert_bool(n.step_danger_at(Vector2(190, 0), 20.0)).is_false()


func test_step_danger_in_band() -> void:
	var n := auto_free(FrenzyRing.new()) as FrenzyRing
	n.data = D
	n.pulses = [_p(D.grow + 0.05)]
	assert_bool(n.step_danger_at(Vector2(0, 190), 20.0)).is_true()
	assert_bool(n.step_danger_at(Vector2(0, 400), 20.0)).is_false()
