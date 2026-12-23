extends GdUnitTestSuite
## 광폭 외침 먹 고리 (FrenzyRing, 12-17): 고리 안에 있으면 작게 다침 (12-23 안쪽 전부), 고리 하나에 한 번·틈, 옅어진 고리·바깥은 안전, 외침 바로 뒤엔 나갈 틈, 색은 원소색.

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


func test_whole_inside_hurts_outside_is_safe() -> void:
	var t := D.grow + 0.05
	for x in [0.0, 60.0, 120.0, 190.0]:  # 대장 곁부터 띠까지
		assert_bool(FrenzyRing.touches(_p(t), Vector2(x, 0), 20.0, D)).override_failure_message(str(x)).is_true()
	assert_bool(FrenzyRing.touches(_p(t), Vector2(260, 0), 20.0, D)).is_false()  # 바깥
	assert_bool(FrenzyRing.touches(_p(D.life * D.hit_until + 0.01), Vector2(60, 0), 20.0, D)).is_false()  # 옅어진 고리


## 열두 대장: 반지름은 300~420 (초대형 줄이고 보통 키움), 고리 색은 저마다 원소색 (빨강 예고·보라 아님), 외침이 시작될 때 바로 곁에 있어도
## 보고(반응 .35초) 내닫아 첫 피해 전에 고리 밖으로 나간다.
func test_every_boss_reach_colour_and_way_out() -> void:
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var hero := DodgeBuild.home_of(st.id)
		var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
		e.data = st.boss
		add_child(e)
		e.set_physics_process(false)
		var own := e.body_radius * EnemySprite.look(e) * D.scale
		var r := FrenzyRing.reach(e, D)
		assert_float(r).override_failure_message(sid).is_equal_approx(clampf(own, 300.0, 420.0), 0.01)
		var c := FrenzyRing.tone_of(e)
		assert_float(c.a).override_failure_message("%s 색 없음" % sid).is_equal(1.0)
		assert_bool(c.g > c.r * 0.4).override_failure_message("%s 빨강" % sid).is_true()
		assert_bool(c.b > c.g + 0.15 and c.r > c.g).override_failure_message("%s 보라" % sid).is_false()
		var rad := 22.0
		var far := r * D.band_out + rad - (e.body_radius * e.size_mult + rad)
		var need := 0.35 + (hero.dash_duration * far / hero.dash_distance if far <= hero.dash_distance else hero.dash_duration + (far - hero.dash_distance) / hero.move_speed)
		print("[ring-out] %s r %.0f (몸 %.0f) 나갈 거리 %.0f 걸리는 시간 %.2f 첫 피해 %.2f 걸어서 %.2f" % [e.data.id, r, own, far, need, D.first_hit_for(r), 0.35 + far / hero.move_speed])
		assert_float(need).override_failure_message("%s %.2f초" % [sid, need]).is_less(D.first_hit_for(r))


func test_no_hit_before_first_hit_time() -> void:
	var player := _player()
	var n := auto_free(FrenzyRing.new()) as FrenzyRing
	n.data = D
	n.player = player
	player.global_position = Vector2(40, 0)
	n.pulses = [_p(D.grow + 0.05)]
	n._age = D.first_hit - 0.05
	n._check_hero()
	assert_int(n.hits).is_equal(0)
	n._age = D.first_hit + 0.01
	n._check_hero()
	assert_int(n.hits).is_equal(1)


func test_hits_once_per_ring_with_grace() -> void:
	var player := _player()
	var n := auto_free(FrenzyRing.new()) as FrenzyRing
	n.data = D
	n.player = player
	n._age = 5.0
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
	n._age = 5.0
	player.global_position = Vector2(190, 0)
	n.pulses = [_p(D.grow + 0.05)]
	n._check_hero()
	assert_int(n.hits).is_equal(0)
	assert_bool(n.step_danger_at(Vector2(190, 0), 20.0)).is_false()


func test_step_danger_inside() -> void:
	var n := auto_free(FrenzyRing.new()) as FrenzyRing
	n.data = D
	n.pulses = [_p(D.grow + 0.05)]
	assert_bool(n.step_danger_at(Vector2(0, 190), 20.0)).is_true()
	assert_bool(n.step_danger_at(Vector2(0, 30), 20.0)).is_true()
	assert_bool(n.step_danger_at(Vector2(0, 400), 20.0)).is_false()
