extends GdUnitTestSuite
## 영웅 순서대로 열기 (HeroUnlock, 사용자 확정 2026-12-03): 순신 → 광개토 → 사임당 → 세종, 앞 영웅이 첫 전장을 보통으로 깨면 다음.
## 처음 한 번만 (넷 다 열리면 heroes_all_open), 옛 저장은 다 열림, 잠긴 카드는 안 골라짐, 원정 목록에서 빠짐.

var heroes: Array = []
var stages: Array = []
var _saved := []


func before_test() -> void:
	_saved = [GameSettings.heroes_all_open, GameSettings.hero_unlock_seen, GameSettings.hero_cleared,
		GameSettings.level_cleared, GameSettings.hero_id, GameSettings.hero_unlock_pending]
	GameSettings.heroes_all_open = false
	GameSettings.hero_unlock_seen = PackedStringArray()
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	HeroUnlock.rules_override = LockRig.ordered()
	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var m: Node = auto_free(main_scene.instantiate())
	heroes = m.heroes
	stages = m.stages


func after_test() -> void:
	GameSettings.heroes_all_open = _saved[0]
	GameSettings.hero_unlock_seen = _saved[1]
	GameSettings.hero_cleared = _saved[2]
	GameSettings.level_cleared = _saved[3]
	GameSettings.hero_id = _saved[4]
	GameSettings.hero_unlock_pending = _saved[5]
	HeroUnlock.rules_override = null


func _h(id: String) -> HeroData:
	for h in heroes:
		if String(h.id) == id:
			return h
	return null


func _win_first(id: String, level: int = 0) -> void:
	var h := _h(id)
	DifficultyUnlock.mark(h.id, level, h.campaign.ids()[0])


func test_list_order_is_unlock_order() -> void:
	var ids: Array = heroes.map(func(h: HeroData) -> String: return String(h.id))
	assert_array(ids).is_equal(["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"])
	var order: Array = HeroUnlock.rules().order.map(func(s: StringName) -> String: return String(s))
	assert_array(order).is_equal(ids)


func test_fresh_save_opens_only_first_then_chain() -> void:
	assert_array(Array(HeroUnlock.open_ids(heroes))).is_equal(["yi_sun_sin"])
	_win_first("yi_sun_sin")
	assert_bool(HeroUnlock.is_open(_h("gwanggaeto"), heroes)).is_true()
	assert_bool(HeroUnlock.is_open(_h("shin_saimdang"), heroes)).is_false()  # 순서를 건너뛰지 않음
	_win_first("sejong")  # 순서 뒤 영웅 기록은 앞 영웅을 열지 않는다
	assert_bool(HeroUnlock.is_open(_h("shin_saimdang"), heroes)).is_false()
	_win_first("gwanggaeto")
	_win_first("shin_saimdang")
	assert_bool(HeroUnlock.is_open(_h("sejong"), heroes)).is_true()


## 보통 이상이면 열린다 (사용자 12-29).
func test_hard_record_opens_too() -> void:
	var yi := _h("yi_sun_sin")
	GameSettings.level_cleared = {"yi_sun_sin/1": PackedStringArray([String(yi.campaign.ids()[0])])}
	assert_bool(HeroUnlock.is_open(_h("gwanggaeto"), heroes)).is_true()


func test_after_record_finds_new_hero_and_closes_rule_when_all_open() -> void:
	var before := HeroUnlock.open_ids(heroes)
	_win_first("yi_sun_sin")
	var called := HeroUnlock.after_record(before, heroes)
	assert_str(String(called.id)).is_equal("gwanggaeto")
	assert_str(HeroUnlock.call_line(called)).is_equal("한얼이 광개토를 불렀습니다")
	assert_bool(GameSettings.heroes_all_open).is_false()
	for id in ["gwanggaeto", "shin_saimdang"]:
		before = HeroUnlock.open_ids(heroes)
		_win_first(id)
		HeroUnlock.after_record(before, heroes)
	assert_bool(GameSettings.heroes_all_open).is_true()
	GameSettings.level_cleared = {}  # 다 열린 뒤엔 기록과 상관없이 열림 (다시 잠기지 않음)
	GameSettings.hero_cleared = {}
	assert_int(HeroUnlock.open_heroes(heroes).size()).is_equal(4)
	assert_bool(HeroUnlock.locks(heroes, stages).is_empty()).is_true()


func test_lock_lines_use_previous_hero_and_first_stage() -> void:
	var l := HeroUnlock.locks(heroes, stages)
	assert_str(String(l["gwanggaeto"])).is_equal("순신으로 한산도를 깨면 열립니다")
	assert_bool(String(l["shin_saimdang"]).begins_with("광개토로 ")).is_true()
	assert_bool(String(l["sejong"]).begins_with("사임당으로 ")).is_true()
	assert_bool(l.has("yi_sun_sin")).is_false()
	assert_str(String(HeroUnlock.locks(heroes, [])["gwanggaeto"])).is_equal("순신으로 한산도를 깨면 열립니다")  # 무대 목록 없이도 이름


func test_josa() -> void:
	assert_str(Josa.reul("세종")).is_equal("을")
	assert_str(Josa.reul("광개토")).is_equal("를")
	assert_str(Josa.ro("순신")).is_equal("으로")
	assert_str(Josa.ro("광개토")).is_equal("로")
	assert_str(Josa.ro("서울")).is_equal("로")  # ㄹ 받침


func test_rule_off_opens_all() -> void:
	var r := (HeroUnlock.rules().duplicate() as HeroUnlockOrder)
	r.enabled = false
	HeroUnlock.rules_override = r
	assert_int(HeroUnlock.open_heroes(heroes).size()).is_equal(4)


func test_old_save_with_picked_hero_is_all_open() -> void:
	var path := "user://test_hero_unlock_old.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("game", "cleared_stages", PackedStringArray())  # 20.16까지 저장은 진행 핵심 칸을 늘 함께 썼다
	cfg.set_value("game", "hero_clears", {})
	cfg.set_value("game", "stage_records", {})
	cfg.set_value("game", "hero_id", "sejong")  # 0.4.5 이전 저장: heroes_all_open 칸 없음, 영웅을 고른 적 있음
	cfg.save(path)
	GameSettings.load_settings(path)
	assert_bool(GameSettings.heroes_all_open).is_true()
	var fresh := ConfigFile.new()
	fresh.set_value("game", "hero_id", "")
	fresh.save(path)
	GameSettings.load_settings(path)
	assert_bool(GameSettings.heroes_all_open).is_false()
	GameSettings.heroes_all_open = false
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.save_settings(path)  # 새 판에서 고른 뒤 저장: 칸이 생겨 다시 읽어도 잠긴 채
	GameSettings.load_settings(path)
	assert_bool(GameSettings.heroes_all_open).is_false()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	GameSettings.heroes_all_open = true
	GameSettings.load_settings(path)  # 저장 파일이 없음 = 새로 깐 앱: 순신부터
	assert_bool(GameSettings.heroes_all_open).is_false()


func test_locked_card_cannot_be_picked_and_shows_line() -> void:
	var sel: HeroSelect = auto_free(HeroSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var list: Array[HeroData] = []
	for h in heroes:
		list.append(h)
	sel.open(list, HeroUnlock.locks(heroes, stages))
	var c := sel.slot_rect(1).get_center()  # 광개토 (잠김)
	sel.handle_touch(0, c, true)
	assert_bool(sel.handle_touch(0, c, false)).is_false()
	assert_str(sel.notice).is_equal("순신으로 한산도를 깨면 열립니다")
	c = sel.slot_rect(0).get_center()  # 순신 (열림)
	sel.handle_touch(0, c, true)
	assert_bool(sel.handle_touch(0, c, false)).is_true()


func test_reveal_once_and_blocks_picking_meanwhile() -> void:
	_win_first("yi_sun_sin")
	assert_str(String(HeroUnlock.pending_reveal(heroes))).is_equal("gwanggaeto")
	var sel: HeroSelect = auto_free(HeroSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var list: Array[HeroData] = []
	for h in heroes:
		list.append(h)
	sel.open(list, HeroUnlock.locks(heroes, stages), HeroUnlock.reveals(heroes))
	var c := sel.slot_rect(0).get_center()
	sel.handle_touch(0, c, true)
	assert_bool(sel.handle_touch(0, c, false)).is_false()  # 연출 중엔 안 골라짐
	sel._process(2.0)
	sel.handle_touch(0, c, true)
	assert_bool(sel.handle_touch(0, c, false)).is_true()
	GameSettings.hero_unlock_seen.append("gwanggaeto")
	assert_str(String(HeroUnlock.pending_reveal(heroes))).is_equal("")


## 넷째(세종)가 열리면 규칙이 닫히지만 연출은 한 번 남는다 (독립 검토).
func test_last_hero_reveal_survives_rule_closing() -> void:
	GameSettings.hero_unlock_pending = ""
	for id in ["yi_sun_sin", "gwanggaeto"]:
		_win_first(id)
	GameSettings.hero_unlock_seen = PackedStringArray(["gwanggaeto", "shin_saimdang"])
	var before := HeroUnlock.open_ids(heroes)
	_win_first("shin_saimdang")
	var called := HeroUnlock.after_record(before, heroes)
	assert_str(String(called.id)).is_equal("sejong")
	assert_bool(GameSettings.heroes_all_open).is_true()
	assert_str(String(HeroUnlock.pending_reveal(heroes))).is_equal("sejong")
	GameSettings.hero_unlock_seen.append("sejong")
	assert_str(String(HeroUnlock.pending_reveal(heroes))).is_equal("")
	GameSettings.hero_unlock_pending = ""


func test_old_all_open_save_gets_no_reveal() -> void:
	GameSettings.heroes_all_open = true
	GameSettings.hero_unlock_pending = ""
	assert_str(String(HeroUnlock.pending_reveal(heroes))).is_equal("")


func test_expedition_list_drops_locked_heroes() -> void:
	var open := HeroUnlock.open_heroes(heroes)
	assert_int(open.size()).is_equal(1)
	assert_str(String(open[0].id)).is_equal("yi_sun_sin")
