extends GdUnitTestSuite
## 영웅 고르기 소리 (사용자 2026-11-30 시험판 6: "아무 소리도 없다"): 카드를 누르면 그 영웅 무기 소리, 고르면 징·큰 국악 소리.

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


func test_touch_plays_hero_weapon_sound() -> void:
	var hs := _select()
	for i in IDS.size():
		hs.handle_touch(0, hs.slot_rect(i).get_center(), true)
		assert_str(String(hs.last_sound)).is_equal(String(hs.heroes[i].attack.melee_hit_sfx))
		hs.handle_touch(0, Vector2(-50, -50), false)  # 카드 밖에서 떼면 안 고름


func test_pick_plays_burst_sounds() -> void:
	var hs := _select()
	var c := hs.slot_rect(0).get_center()
	hs.handle_touch(0, c, true)
	assert_bool(hs.handle_touch(0, c, false)).is_true()
	assert_str(String(hs.last_sound)).is_equal(String(FEEL.pick_sounds.back()))


func test_sounds_exist_in_bank() -> void:
	var bank := load("res://data/audio/sfx_bank.tres") as SoundBank
	for k in FEEL.pick_sounds:
		assert_bool(bank.has(k)).override_failure_message("%s 없음" % k).is_true()
	for id in IDS:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_bool(bank.has(HeroSelect.touch_sound_of(h))).override_failure_message("%s 무기 소리 없음" % id).is_true()
