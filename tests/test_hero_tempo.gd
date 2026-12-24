extends GdUnitTestSuite
## 영웅 동작 빠르기 (12-24 "빨리감기 느낌", 순신·세종): 원본을 통째로 빨리 돌리지 않는다 — 박자표(beats)가
## 맞닿는 순간까지 2배 아래, 맞는 자세를 3칸 넘게 붙잡고, 맞닿는 시각(피해)은 시트 그대로.

const FRAME := 1.0 / 60.0
const SWINGS := {"yi_sun_sin": ["attack", "attack2", "attack3"], "sejong": ["throw", "throw2", "throw3"]}


func _live(id: String) -> Live3DHeroData:
	return load("res://data/live3d/%s.tres" % id)


## 평타 재생 배율 (시트 초 → 실제 초).
func _speed(h: HeroData) -> float:
	return h.blade_bite.swing_speed if h.blade_bite and h.blade_bite.enabled else 1.0


func test_beat_source_holds_and_interpolates() -> void:
	var b := [[0.0, 1.0], [0.1, 1.2], [0.2, 1.2], [0.3, 1.5]]
	assert_float(ClipSlicer.beat_source(-1.0, b)).is_equal_approx(1.0, 0.0001)
	assert_float(ClipSlicer.beat_source(0.05, b)).is_equal_approx(1.1, 0.0001)
	assert_float(ClipSlicer.beat_source(0.15, b)).is_equal_approx(1.2, 0.0001)
	assert_float(ClipSlicer.beat_source(0.25, b)).is_equal_approx(1.35, 0.0001)
	assert_float(ClipSlicer.beat_source(9.0, b)).is_equal_approx(1.5, 0.0001)


func test_swings_play_near_source_speed_and_hold_the_hit() -> void:
	for id: String in SWINGS:
		var h: HeroData = load("res://data/heroes/%s.tres" % id)
		var sheet := h.sprite_sheet
		for k: String in SWINGS[id]:
			var why := "%s %s" % [id, k]
			var beats: Array = _live(id).clip(k).get("beats", [])
			assert_int(beats.size()).override_failure_message(why).is_greater_equal(4)
			var contact := sheet.strike_frame(k) / sheet.fps[sheet.anim_names.find(k)]
			assert_float(float(beats[1][0])).override_failure_message(why + " 맞닿는 시각").is_equal_approx(contact, 0.002)
			var pre := (float(beats[1][1]) - float(beats[0][1])) / contact * _speed(h)
			assert_float(pre).override_failure_message("%s 앞 배율 %.2f" % [why, pre]).is_between(1.0, 2.0)
			var hold := (float(beats[2][0]) - contact) / _speed(h)
			assert_float(hold).override_failure_message("%s 붙잡기 %.3f" % [why, hold]).is_greater_equal(3.0 * FRAME - 0.002)
			assert_float(float(beats[2][1]) - float(beats[1][1])).override_failure_message(why).is_less(0.03)


func test_every_beat_table_moves_forward() -> void:
	for id: String in SWINGS:
		for c in _live(id).clips:
			var beats: Array = c.get("beats", [])
			for i in range(1, beats.size()):
				assert_float(float(beats[i][0])).override_failure_message(String(c["key"])).is_greater(float(beats[i - 1][0]))
				assert_float(float(beats[i][1])).override_failure_message(String(c["key"])).is_greater_equal(float(beats[i - 1][1]))


func test_run_steps_match_the_ground_sideways() -> void:
	var view: GDScript = load("res://scripts/player/player_view_3d.gd")
	assert_float(view.call("stride_fit", Vector2(300, 0), 0.8)).is_equal_approx(0.8, 0.0001)
	assert_float(view.call("stride_fit", Vector2(0, 300), 0.8)).is_equal_approx(1.0, 0.0001)  # 위아래는 더 빨라지지 않는다
	assert_float(view.call("stride_fit", Vector2.ZERO, 0.8)).is_equal_approx(1.0, 0.0001)
	for id: String in SWINGS:
		assert_float(_live(id).run_side_mult).override_failure_message(id).is_between(0.6, 0.95)


## 순신 3타: 짧게 솟았다가 맞는 순간엔 땅에 (그림만).
func test_yi_third_hop_lands_on_the_hit() -> void:
	var c := _live("yi_sun_sin").clip("attack3")
	var hop: Array = c["hop"]
	var contact := float(c["beats"][1][0])
	assert_float(ClipSlicer.beat_source(0.0, hop)).is_equal(0.0)
	assert_float(ClipSlicer.beat_source(contact, hop)).is_equal(0.0)
	assert_float(ClipSlicer.beat_source(0.08, hop)).is_between(15.0, 45.0)


func test_only_sejong_walks_through_casts() -> void:
	for id in ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]:
		assert_bool(_live(id).walk_casts).override_failure_message(id).is_equal(id == "sejong")


## 순신 3D 칸은 넓어도 몸 크기(1m당 px)는 다른 때와 같다.
func test_yi_wide_view_keeps_body_size() -> void:
	var d := _live("yi_sun_sin")
	assert_float(d.frame / d.ortho_size).is_equal_approx(256.0 / 2.0, 0.001)
