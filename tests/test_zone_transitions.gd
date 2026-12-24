extends GdUnitTestSuite
## 전장마다 구역 넘기 연출 (ZoneHopFeel.cover_style·fx)와 만주 세 구역 배색 (사용자 시험판 5).

const MAN := preload("res://data/stages/manchuria_395.tres")


class Canvas extends Control:
	var k := 0.0
	var f: ZoneHopFeel

	func _draw() -> void:
		ZoneHopCover.draw(self, Rect2(Vector2.ZERO, size), k, Vector2.RIGHT, f, 0.5)


func _feel(stage: String) -> ZoneHopFeel:
	return (load("res://data/stages/%s.tres" % stage) as StageTheme).zone_hop


func test_each_stage_has_its_own_cover_style() -> void:
	assert_int(_feel("manchuria_395").cover_style).is_equal(ZoneHopFeel.CoverStyle.FILL)
	assert_int(_feel("gyeongbokgung_1433").cover_style).is_equal(ZoneHopFeel.CoverStyle.GLYPHS)
	assert_int(_feel("chochungdo").cover_style).is_equal(ZoneHopFeel.CoverStyle.BRUSH_WIPE)
	assert_int((load("res://data/stages/zones/zone_hop_feel.tres") as ZoneHopFeel).cover_style).is_equal(ZoneHopFeel.CoverStyle.BRUSH_WIPE)  # 한산 (기본): 시험판 10 사용자 A안 "붓 쓸기" (단색 판은 로딩처럼 보였다)


func test_manchuria_breaks_planks_then_leaps_without_sea_splash() -> void:
	var f := _feel("manchuria_395")
	assert_object(f.fx.takeoff_vfx).is_not_null()
	assert_int(f.fx.splash_at.size()).is_equal(0)
	assert_object(f.gate).is_not_null()  # 목책을 부수고 (뛰어오르는 순간 ZoneHop._smash_gate)
	assert_float(f.rise_height).is_greater_equal(400.0)  # 크게 뛰어넘는다 (시험판 8 사용자 "그냥 휙" → 네 전장 같은 박자, 예전 '뛰지 않고 지나감' 30px 바꿈)


## 네 전장 같은 박자 (시험판 8 사용자 A+B): 크게 뛰어 오름 → 먹 덮고 0.55초 머물며 구역 이름 → 크게 내려앉음.
## 한 번 넘는 데 도움닫기 포함 2.6초 안 (예전 2초 상한은 '휙'이라던 짧은 박자 때 것).
func test_every_stage_hop_has_the_beat_and_stays_short() -> void:
	for s in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var f := _feel(s) if _feel(s) else ZoneHop.default_feel()
		assert_float(f.rise_time).override_failure_message(s).is_equal_approx(0.8, 0.001)
		assert_float(f.rise_height).override_failure_message(s).is_equal_approx(420.0, 0.001)
		assert_float(f.cover_time).override_failure_message(s).is_equal_approx(0.55, 0.001)
		assert_float(f.cover_from).override_failure_message(s).is_equal_approx(0.6, 0.001)
		assert_float(f.uncover_by).override_failure_message(s).is_equal_approx(0.6, 0.001)
		assert_float(f.land_time).override_failure_message(s).is_equal_approx(0.7, 0.001)
		assert_float(f.land_height).override_failure_message(s).is_equal_approx(380.0, 0.001)
		assert_str(String(f.leap_anim)).override_failure_message(s).is_equal("jump_leap")  # 떠오르는 동안 뛰는 그림 (달리는 그림으로 뜨지 않게)
		for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:  # 이 전장의 뛰는 그림이 네 영웅 시트에 다 있다 (없으면 달리는 그림으로 뜸)
			var h := load("res://data/heroes/%s.tres" % id) as HeroData
			assert_bool(h.sprite_sheet != null and h.sprite_sheet.has_anim(String(f.leap_anim))).override_failure_message("%s %s" % [s, id]).is_true()
		assert_float(f.approach_max + f.rise_time + f.cover_time + f.land_time).override_failure_message(s).is_less(2.6)
		# 구역 이름은 덮을 때 떠서 title_time 동안 남는다 (ZoneHop._enter): 일부러 덮음(0.55초)보다 길게 — 내려앉는 동안에도 읽히게.
		assert_float(f.title_time).override_failure_message(s).is_greater_equal(f.cover_time + f.land_time)


func test_cover_styles_draw_without_error() -> void:
	for s in ["manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var c: Canvas = auto_free(Canvas.new())
		c.size = Vector2(800, 600)
		c.f = _feel(s)
		c.k = 0.6
		add_child(c)
		c.queue_redraw()
		await get_tree().process_frame
		assert_bool(is_instance_valid(c)).is_true()


func test_manchuria_zones_differ_in_colour_and_no_red_wash() -> void:
	var seen := {}
	for z: ZoneData in MAN.zones:
		assert_object(z.look).is_not_null()
		seen[z.look.light_tint] = true
		assert_bool(z.wash.r > 0.8 and z.wash.g < 0.35 and z.wash.b < 0.35).is_false()  # 붉은 인주 금지
	assert_int(seen.size()).is_equal(3)
	assert_float(MAN.zones[2].wash.b).is_greater(MAN.zones[2].wash.g)  # 본진은 짙은 보라


## 착지 충격 L3 (시험판 9 "넘어갈 때 밋밋 — 충격파·카메라", 사용자 결정): 네 전장 모두 충격파 + 줌 펀치 + 흔들림·멈춤.
## 시험판 10 "지도 넘어가는 연출 없는데" → 사용자 A안 (2026-12-01): 줌 1.18 → 1.3, 멈춤 0.12 → 0.16, 흔들림 0.55 → 0.7, 충격은 한지색.
func test_every_stage_landing_has_shock_and_zoom_punch() -> void:
	for s in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var f := _feel(s) if _feel(s) else ZoneHop.default_feel()
		var fx := f.fx
		assert_object(fx).override_failure_message(s).is_not_null()
		assert_object(fx.land_shock_vfx).override_failure_message(s).is_not_null()
		assert_float(fx.land_zoom_punch).override_failure_message(s).is_equal_approx(1.3, 0.001)
		assert_float(fx.land_stop).override_failure_message(s).is_equal_approx(0.16, 0.001)
		assert_float(fx.land_trauma).override_failure_message(s).is_equal_approx(0.7, 0.001)
		var c := fx.land_shock_vfx.color
		assert_bool(c.r > 0.8 and c.g < 0.35 and c.b < 0.35).override_failure_message(s).is_false()  # 붉은색 아님 (적 예고 전용)
