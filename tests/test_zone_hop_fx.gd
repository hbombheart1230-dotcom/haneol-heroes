extends GdUnitTestSuite
## 구역 건너뛰기 뜀·착지 연출 (ZoneHopFx, 사용자 "점프하고 착지할 때 효과가 아예 없고 소리도 없어").
## 시험판의 착지 먹 튐은 먹색 방울 4~8개라 밤바다 갑판(어두운 남색)에 묻혀 보이지 않았다 → 밝은 색·큰 번짐.

const FEEL := preload("res://data/stages/zones/zone_hop_feel.tres")


func after_test() -> void:
	Feedback.instance = null
	GameTime.reset()


func _feedback() -> Feedback:
	var f: Feedback = auto_free(Feedback.new())
	f.camera = auto_free(Camera2D.new())
	add_child(f.camera)
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	f.sfx_enabled = false
	add_child(f)
	return f


func test_data_is_attached_and_readable_on_dark_decks() -> void:
	var d: ZoneHopFxData = FEEL.fx
	assert_object(d).is_not_null()
	assert_float(d.drop_color.get_luminance()).is_greater(0.7)  # 먹색이면 갑판에 묻힌다
	assert_bool(d.land_ink).is_false()
	assert_object(d.land_bloom_vfx).is_not_null()
	assert_float(d.land_bloom_vfx.color.get_luminance()).is_greater(0.7)
	assert_object(d.takeoff_puff_vfx).is_not_null()
	assert_object(d.splash_vfx).is_not_null()
	assert_bool(d.land_sfx.has("gugak_buk")).is_true()  # 국악 한 타는 북 (꽹과리 아님)
	# 착지 L3 (사용자 결정 2026-12-01 "넘어갈 때 밋밋 — 충격파·카메라 흔들기"): 11-27의 '약하게'(≤0.4·≤0.08)를 바꿈.
	# 시험판 10 "지도 넘어가는 연출 없는데" → 사용자 A안 (2026-12-01): 흔들림 0.7·멈춤 0.16·줌 1.3, 한지색 밝은 충격 (어두운 갑판에서 먹 충격이 안 보였다).
	# 그래도 끝없이 세지지 않게 상한은 둔다.
	assert_float(d.land_trauma).is_less_equal(0.7)
	assert_float(d.land_trauma_cap).is_less_equal(0.7)
	assert_float(d.land_stop).is_less_equal(0.16)
	assert_float(d.land_zoom_punch).is_less_equal(1.3)
	assert_float(d.land_shock_vfx.color.get_luminance()).is_greater(0.7)  # 먹색 충격은 어두운 갑판에 묻힌다


func test_takeoff_air_and_land_fire() -> void:
	var f := _feedback()
	var was := GameSettings.haptics_enabled
	GameSettings.haptics_enabled = true
	Haptics.last = []
	var fx := ZoneHopFx.new(FEEL.fx)
	fx.takeoff(Vector2.ZERO, Vector2.UP)
	var after_takeoff: int = f.kill_fx._drops.size()
	assert_int(after_takeoff).is_greater_equal(FEEL.fx.takeoff_drops)
	fx.air(0.5, 0.2, Vector2(0, -100), Vector2(0, -200), Vector2.UP)
	assert_int(f.kill_fx._drops.size()).is_greater(after_takeoff)  # 먹 꼬리
	f._last_haptic = -INF
	fx.land(Vector2(0, -300), Vector2.UP, get_tree())
	assert_array(Haptics.last).is_equal([FEEL.fx.land_haptic_ms, FEEL.fx.land_haptic_amp])
	assert_bool(GameTime.is_stopped()).is_true()
	assert_float(f.trauma).is_greater(0.0)
	GameSettings.haptics_enabled = was


## 착지 멈춤은 멈춤 끔(SkillCaster.hit_stop_enabled, 설정·시뮬)을 따른다 (Codex befc640f).
func test_land_stop_respects_hit_stop_off() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/zone_hop_fx.gd")
	assert_bool(src.contains("SkillCaster.hit_stop_on_for(tree, fb.player)")).is_true()


## 결과·구역 넘기에서 줌을 기준으로 되돌리고 트윈을 죽인다.
func test_clear_zoom_restores_base_and_kills_tween() -> void:
	var f := _feedback()
	var cam: Camera2D = f.camera
	cam.zoom = Vector2.ONE
	cam.set_meta(&"base_zoom", Vector2.ONE)
	var tw := cam.create_tween().set_ignore_time_scale(true)
	tw.tween_property(cam, "zoom", Vector2.ONE * 1.18, 0.5)
	cam.set_meta(&"zoom_tween", tw)
	tw.custom_step(0.25)
	assert_float(cam.zoom.x).is_greater(1.0)
	ZoneHopFx.clear_zoom(f)
	assert_float(cam.zoom.x).is_equal_approx(1.0, 0.0001)
	assert_bool(tw.is_valid()).is_false()
	var main_src := FileAccess.get_file_as_string("res://scripts/game/main.gd")
	assert_bool(main_src.contains("ZoneHopFx.clear_zoom(Feedback.instance)")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/world/zone_hop.gd").contains("ZoneHopFx.clear_zoom")).is_true()
