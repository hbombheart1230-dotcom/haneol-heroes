extends GdUnitTestSuite
## 뒤로 훌쩍 뛰어 빠지기 (BackHop, 2026-12-02 사용자): 뒤로 내닫는 동안만 그림을 포물선으로 띄우고, 끝나면 제자리.
## 3D 영웅은 순신의 뒤로 빠지는 동작을 나눠 쓴다 (뼈 24/24 같음). 거리·판정은 그대로.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


class FakeRig extends RefCounted:
	var anims := ["backstep"]

	func has_anim(a: String) -> bool:
		return anims.has(a)


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(p)
	return p


func test_data_on_for_four_heroes_and_3d_clip_shared() -> void:
	for id in HEROES:
		var hero := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(hero.dash_dir.back_hop_height).override_failure_message(id).is_greater(0.0)
		assert_str(String(hero.dash_dir.back_fallback)).override_failure_message(id).is_not_equal("hit")  # 맞는 그림으로 빠지지 않게
		assert_bool(hero.dash_dir.backstep_enabled).override_failure_message(id).is_false()  # 거리는 일반 내닫기
		var keys := []
		for c in (load("res://data/live3d/%s.tres" % id) as Live3DHeroData).clips:
			keys.append(String(c.get("key", "")))
		assert_bool(keys.has("backstep")).override_failure_message(id).is_true()


func test_hop_only_while_dashing_back() -> void:
	var p := _player()
	var view := Node2D.new()
	add_child(auto_free(view))
	assert_float(BackHop.height(p)).is_equal(0.0)
	p.dash_kind = DashDirection.Kind.BACK
	p._dash_tk = 1.0
	p._since_dash_start = BackHop.total(p) * 0.5  # 한가운데 = 가장 높이 (내닫기 + 끝에 더 떠 있는 시간)
	assert_float(BackHop.height(p)).is_equal_approx(p.hero.dash_dir.back_hop_height, 0.01)
	assert_float(BackHop.total(p)).is_greater(p.dash_duration)  # 내닫기보다 길게 떠 있다 내려앉음
	var y := BackHop.lift(view, p, 0.0)
	assert_float(view.position.y).is_equal_approx(-y, 0.01)
	p._since_dash_start = BackHop.total(p) + 0.01  # 끝: 제자리로
	y = BackHop.lift(view, p, y)
	assert_float(y).is_equal(0.0)
	assert_float(view.position.y).is_equal_approx(0.0, 0.01)


func test_3d_anim_only_when_rig_has_it() -> void:
	var p := _player()
	var rig := FakeRig.new()
	assert_str(BackHop.anim_3d(p, rig)).is_empty()
	p.dash_kind = DashDirection.Kind.BACK
	p._since_dash_start = 0.05
	assert_str(BackHop.anim_3d(p, rig)).is_equal("backstep")
	assert_float(BackHop.clip_time(p)).is_greater(0.0)
	rig.anims = []
	assert_str(BackHop.anim_3d(p, rig)).is_empty()


## 끝에 더 떠 있는 동안 치거나 맞으면 바로 끝, 구역 넘기(물리 멈춤) 중에는 높이를 건드리지 않는다 (검토 47b760cd).
func test_tail_ends_on_strike_and_hop_skips_when_frozen() -> void:
	var p := _player()
	p.dash_kind = DashDirection.Kind.BACK
	p._dash_tk = 1.0
	p._dash_time_left = 0.0
	p._since_dash_start = p.dash_duration + 0.05  # 꼬리 시간 안
	p.since_strike = 99.0
	assert_bool(BackHop.active(p)).is_true()
	p.since_strike = 0.01  # 방금 침
	assert_bool(BackHop.active(p)).is_false()
	var view := Node2D.new()
	add_child(auto_free(view))
	p.set_physics_process(false)
	view.position.y = -5.0
	assert_float(BackHop.lift(view, p, 12.0)).is_equal(0.0)
	assert_float(view.position.y).is_equal(-5.0)  # 그대로


## 맞은 뒤 무적 중에 뒤로 빠져도 꼬리는 남고, 꼬리 동안 새로 맞으면 끝 (검토 05f3faf7: 무적 남은 시간만 보면 바로 땅으로 떨어졌다).
func test_tail_kept_when_hit_before_hop_ends_when_hit_during() -> void:
	var p := _player()
	p.dash_kind = DashDirection.Kind.BACK
	p._dash_tk = 1.0
	p._dash_time_left = 0.0
	p._since_dash_start = p.dash_duration + 0.05
	p.since_strike = 99.0
	p._hurt_total = 0.6
	p._hurt_cd = 0.6 - (p._since_dash_start + 0.1)  # 뛰기 0.1초 전에 맞음
	assert_bool(BackHop.active(p)).is_true()
	p._hurt_cd = 0.6 - 0.02  # 방금(꼬리 중) 맞음
	assert_bool(BackHop.active(p)).is_false()
