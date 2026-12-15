extends GdUnitTestSuite
## 내닫기 흔적 영웅별 모양 (사용자 "영웅 특성 살려서 파도·번개·별·먹붓으로, 색감도"):
## 순신 물결(푸른 물빛) · 광개토 번개(금빛) · 세종 별가루(금빛 별) · 사임당 먹 붓(먹+보라). 붉은 인주는 쓰지 않는다.

const WANT := {
	"yi_sun_sin": [DashTrailData.Style.WAVE, "ribbon"],
	"gwanggaeto": [DashTrailData.Style.BOLT, "bolt"],
	"sejong": [DashTrailData.Style.STARS, "ribbon"],
	"shin_saimdang": [DashTrailData.Style.BRUSH, "slash"],
}


func _trail(id: String) -> DashTrailData:
	return (load("res://data/heroes/%s.tres" % id) as HeroData).dash_trail


func _kinds(fx: FxLayer) -> Array:
	return fx._fx.map(func(f: Dictionary) -> String: return f["kind"])


func test_each_hero_has_its_own_shape() -> void:
	for id: String in WANT:
		var t := _trail(id)
		assert_int(t.style).override_failure_message(id).is_equal(WANT[id][0])
		var fx: FxLayer = auto_free(FxLayer.new())
		DashTrailDraw.draw(fx, t, Vector2.ZERO, Vector2(300, 0))
		var kinds := _kinds(fx)
		# 밑 먹은 공통
		assert_str(kinds[0]).is_equal("slash")
		assert_bool(kinds.slice(1).has(WANT[id][1])).override_failure_message("%s %s" % [id, kinds]).is_true()


func test_colours_match_the_hero() -> void:
	var yi := _trail("yi_sun_sin").stroke_color
	# 짙은 쪽빛 물빛 (12-15 쨍함 낮춤): 파랑이 빨강보다, 색상 180~205° (광개토 번개 215~220°와 떨어짐), 쨍하지 않게
	assert_bool(yi.b > yi.r + 0.15 and yi.b >= yi.g).is_true()
	assert_float(yi.h * 360.0).is_between(180.0, 205.0)
	assert_float(yi.s).is_less(0.5)
	for id in ["gwanggaeto", "sejong"]:
		var c := _trail(id).stroke_color
		# 금빛
		assert_bool(c.r > 0.9 and c.g > 0.75 and c.b < 0.5).override_failure_message(id).is_true()
		var f := _trail(id).flavor_vfx.color
		assert_bool(f.r > 0.9 and f.g > 0.8).override_failure_message(id).is_true()
	# 별가루
	assert_int(_trail("sejong").flavor_vfx.shape).is_equal(SkillVfxData.Shape.STAR)
	var sa := _trail("shin_saimdang").stroke_color
	# 보라
	assert_bool(sa.b > sa.g and sa.r > sa.g).is_true()
	# 먹
	assert_float(_trail("shin_saimdang").ink_color.v).is_less(0.15)


func test_wave_points_start_end_and_stay_within_amp() -> void:
	var a := Vector2(10, 20)
	var b := Vector2(410, 20)
	var pts := DashTrailDraw.wave_points(a, b, 14.0, 110.0)
	assert_vector(pts[0]).is_equal_approx(a, Vector2(0.01, 0.01))
	assert_vector(pts[-1]).is_equal_approx(b, Vector2(0.01, 0.01))
	var top := 0.0
	for p in pts:
		top = maxf(top, absf(p.y - 20.0))
	# 물결이 보이되 높이를 넘지 않는다
	assert_float(top).is_between(5.0, 14.01)
	assert_int(pts.size()).is_greater(10)
	# 길이 0이어도 안전
	assert_int(DashTrailDraw.wave_points(a, a, 14.0, 110.0).size()).is_equal(2)


func test_ribbon_fades_out() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	fx.add_ribbon(DashTrailDraw.wave_points(Vector2.ZERO, Vector2(200, 0), 10.0, 80.0), 20.0, 0.3, Color(0.4, 0.8, 1))
	fx._process(0.1)
	assert_int(fx.count()).is_equal(1)
	fx._process(0.3)
	assert_int(fx.count()).is_equal(0)
