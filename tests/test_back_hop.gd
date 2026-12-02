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
	p._dash_time_left = p.dash_duration * 0.5  # 한가운데 = 가장 높이
	assert_float(BackHop.height(p)).is_equal_approx(p.hero.dash_dir.back_hop_height, 0.01)
	var y := BackHop.lift(view, p, 0.0)
	assert_float(view.position.y).is_equal_approx(-y, 0.01)
	p._dash_time_left = 0.0  # 끝: 제자리로
	y = BackHop.lift(view, p, y)
	assert_float(y).is_equal(0.0)
	assert_float(view.position.y).is_equal_approx(0.0, 0.01)


func test_3d_anim_only_when_rig_has_it() -> void:
	var p := _player()
	var rig := FakeRig.new()
	assert_str(BackHop.anim_3d(p, rig)).is_empty()
	p.dash_kind = DashDirection.Kind.BACK
	p._dash_time_left = 0.05
	assert_str(BackHop.anim_3d(p, rig)).is_equal("backstep")
	rig.anims = []
	assert_str(BackHop.anim_3d(p, rig)).is_empty()
