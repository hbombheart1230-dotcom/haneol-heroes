extends GdUnitTestSuite
## 영웅 고르기 소리 (사용자 2026-11-30 시험판 6: "아무 소리도 없다"): 카드를 누르면 그 영웅 무기 소리, 고르면 징·큰 국악 소리.
## 한 번 고를 때 소리는 [무기, 징, 큰 국악] 셋뿐 (단추 소리 ui가 겹치지 않는다). 화면에 끌기(스크롤·옆 밀기)는 없다.

const FEEL := preload("res://data/ui/hero_select_feel.tres")
const IDS := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _select() -> HeroSelect:
	var list: Array[HeroData] = []
	for id in IDS:
		list.append(load("res://data/heroes/%s.tres" % id) as HeroData)
	var hs := HeroSelect.new()
	hs.size = Vector2(720, 1280)
	add_child(hs)
	auto_free(hs)
	hs.open(list)
	return hs


func test_feel_sounds_come_from_tres() -> void:
	assert_str(String(FEEL.touch_sound)).is_equal("ui")
	assert_array(FEEL.pick_sounds).contains_exactly([&"gugak_jing", &"gugak_big"])


func test_touch_plays_hero_weapon_sound() -> void:
	var hs := _select()
	for i in IDS.size():
		hs.sounds_played.clear()
		hs.handle_touch(0, hs.slot_rect(i).get_center(), true)
		assert_array(hs.sounds_played).contains_exactly([hs.heroes[i].attack.melee_hit_sfx])
		hs.handle_touch(0, Vector2(-50, -50), false)  # 카드 밖에서 떼면 안 고름 → 더 나는 소리 없음
		assert_int(hs.sounds_played.size()).is_equal(1)


func test_one_pick_makes_weapon_then_both_burst_sounds_no_ui() -> void:
	var hs := _select()
	var c := hs.slot_rect(0).get_center()
	hs.handle_touch(0, c, true)
	assert_bool(hs.handle_touch(0, c, false)).is_true()
	var want: Array[StringName] = [hs.heroes[0].attack.melee_hit_sfx]
	want.append_array(FEEL.pick_sounds)
	assert_array(hs.sounds_played).contains_exactly(want)
	assert_bool(hs.sounds_played.has(&"ui")).is_false()


func test_start_flow_pick_does_not_add_ui_sound() -> void:
	var src := (load("res://scripts/game/start_flow.gd") as GDScript).source_code
	var at := src.find("func _on_hero_picked")
	var body := src.substr(at, src.find("\nfunc ", at + 10) - at)
	assert_bool(body.contains("Feedback.ui()")).override_failure_message("고른 뒤 단추 소리가 겹침").is_false()


func test_sounds_exist_in_bank() -> void:
	var bank := load("res://data/audio/sfx_bank.tres") as SoundBank
	for k in FEEL.pick_sounds:
		assert_bool(bank.has(k)).override_failure_message("%s 없음" % k).is_true()
	for id in IDS:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_bool(bank.has(HeroSelect.touch_sound_of(h))).override_failure_message("%s 무기 소리 없음" % id).is_true()


func test_sounds_played_stays_bounded() -> void:
	var hs := _select()
	for i in 30:
		hs.handle_touch(0, hs.slot_rect(i % 4).get_center(), true)
		hs.handle_touch(0, Vector2(-50, -50), false)
	assert_int(hs.sounds_played.size()).is_equal(HeroSelect.SOUNDS_KEPT)
