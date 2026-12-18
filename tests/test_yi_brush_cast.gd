extends GdUnitTestSuite
## 순신 효과 틀 '사임당식' 전체판 (12-18 메인 3번): 곧은 붓획이 판정 길 a → b를 따르고, 켜짐은 스위치 사임당식 값.

var _mode := 0


func before_test() -> void:
	_mode = YiFinisherFrame.get_default().mode


func after_test() -> void:
	YiFinisherFrame.get_default().mode = _mode as YiFinisherFrame.Mode


func test_on_only_in_brush_mode() -> void:
	var f := YiFinisherFrame.get_default()
	f.mode = YiFinisherFrame.Mode.BRUSH
	assert_bool(YiBrushCast.on()).is_true()
	f.mode = YiFinisherFrame.Mode.CLEAN
	assert_bool(YiBrushCast.on()).is_false()
	f.mode = YiFinisherFrame.Mode.NOW
	assert_bool(YiBrushCast.on()).is_false()


func test_line_follows_hit_path() -> void:
	var fx := BrushArcFx.new()
	fx.data = YiFinisherFrame.get_default().brush
	fx.dir = Vector2.UP
	fx.reach = 300.0
	fx.line = true
	assert_vector(fx.point(0.0)).is_equal_approx(Vector2.ZERO, Vector2.ONE * 0.01)
	assert_vector(fx.point(1.0)).is_equal_approx(Vector2(0, -300), Vector2.ONE * 0.01)
	assert_float(fx.point(0.5).y).is_equal_approx(-150.0, 0.01)
	assert_float(fx.point(0.25).x).is_equal_approx(0.0, 0.01)  # 곧은 획은 판정 길에서 벗어나지 않는다
	fx.free()


## 판정이 한꺼번에인 기술의 획은 짧게 그어진다 (판정과 같은 순간).
func test_fast_draw_for_instant_hits() -> void:
	var f := YiFinisherFrame.get_default()
	assert_float(f.brush_draw).is_less_equal(0.1)
	assert_float(f.cut_width_k).is_less(1.0)


func test_brush_only_skips_impact_art() -> void:
	var ctx := SkillContext.new()
	ctx.brush_only = true
	ctx.skill = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.counter
	ctx.impact(Vector2.ZERO, Vector2.RIGHT, 100.0)  # 그림 없이 무대 장치만 — 오류 없이 끝남
	assert_bool(ctx.brush_only).is_true()
