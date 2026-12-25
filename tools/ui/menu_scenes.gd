extends RefCounted
## 메뉴 화면을 하나씩 세운다 (촬영 tools/shots/menu_sweep.gd와 글 자리 시험 tests/test_menu_text_fit.gd가 같이 쓴다).
## make(id, sv): sv(SubViewport) 안에 그 화면을 열어 둔다. 톱니가 같이 보이는 화면이면 톱니도 얹는다.
## 판 안 화면(패·조작 연습·물음·결과)은 menu_scenes_play.gd.

const State := preload("res://tools/ui/menu_state.gd")
const Play := preload("res://tools/ui/menu_scenes_play.gd")

const IDS: Array[String] = ["language", "title", "story_0", "story_1", "story_last", "story_yi_sun_sin", "story_shin_saimdang",
	"hero_locked", "hero_locked_notice", "hero_open",
	"stage_new", "stage_new_notice", "stage_mid", "stage_mid_hard", "stage_hell", "stage_seal_hint", "stage_test", "stage_lock", "stage_lock_first",
	"stage_side", "stage_side_record", "stage_side_lock",
	"stage_gwanggaeto", "stage_sejong", "stage_shin_saimdang", "expedition", "expedition_far",
	"buy_difficulty", "buy_expedition", "buy_slot", "buy_owned", "buy_notice",
	"settings", "settings_exit", "settings_quit", "settings_replay", "settings_test", "credits", "scroll_empty", "scroll_full"]


static func ids() -> Array[String]:
	var out := IDS.duplicate()
	out.append_array(Play.ids())
	return out


static func add_full(sv: Node, c: Control) -> void:
	c.size = Vector2((sv as SubViewport).size)
	sv.add_child(c)
	c.size = Vector2((sv as SubViewport).size)


static func gear(sv: Node) -> void:
	var s := SettingsScreen.new()
	add_full(sv, s)
	var g := SettingsButton.new()
	g.screen = s
	add_full(sv, g)


static func make(id: String, sv: Node) -> Control:
	State.fresh()
	PurchaseLockTest.clear()
	if Play.has(id):
		return Play.make(id, sv)
	var part := id.split("_", true, 1)
	match part[0]:
		"language":
			var p := LanguagePick.new()
			add_full(sv, p)
			p.open(Loc.EN if Loc.english else Loc.KO)
			return p
		"title":
			var t := TitleScreen.new()
			add_full(sv, t)
			t.open()
			gear(sv)
			return t
		"story":
			return _story(part[1], sv)
		"hero":
			return _heroes(part[1], sv)
		"stage", "expedition", "buy", "scroll":
			return _stage(id, sv)
	return _settings(id, sv)


## 이야기 한 장면 (글이 다 떠오른 때). which = 공통 이야기의 장면 번호·last, 아니면 영웅 id (첫 장면), "영웅:번호".
static func _story(which: String, sv: Node) -> Control:
	var d: IntroData = load("res://data/intro/story_intro.tres")
	var i := 0
	if which.is_valid_int():
		i = int(which)
	elif which == "last":
		i = d.slides.size() - 1
	else:
		var at := which.split(":")
		if at[0] != "common":
			d = State.hero(at[0]).story
		i = int(at[1]) if at.size() > 1 else 0
	var s := StoryIntro.new()
	add_full(sv, s)
	s.open(d)
	s.t = s.timeline.slide_start(i) + d.slides[i].duration * 0.86
	s.set_process(false)
	gear(sv)
	return s


static func _heroes(which: String, sv: Node) -> Control:
	var all := State.heroes()
	if which == "open":
		for id in State.HEROES:
			State.clear_slots(id, 1)
	var h := HeroSelect.new()
	add_full(sv, h)
	h.open(all, HeroUnlock.locks(all, State.stages()))
	if which == "locked_notice":
		h.handle_touch(0, h.slot_rect(3).get_center(), true)
		h.handle_touch(0, h.slot_rect(3).get_center(), false)
	gear(sv)
	return h


static func _stage(id: String, sv: Node) -> Control:
	var who := "yi_sun_sin"
	match id:
		"stage_gwanggaeto", "stage_sejong", "stage_shin_saimdang":
			who = id.trim_prefix("stage_")
			State.clear_slots(who, 1)
		"stage_mid", "scroll_full", "scroll_empty":
			State.clear_slots(who, 2)
		"stage_mid_hard":
			State.clear_slots(who, 2)
			GameSettings.difficulty_id = &"hard"
		"stage_hell":
			State.clear_slots(who, 3, 2)
			GameSettings.difficulty_id = &"hell"
			for m in SideMode.shown():
				SideRecords.submit(m, &"yi_sun_sin", {"t": 1754.0, "k": 11140, "r": 12, "n": 19, "difficulty": 2})
		"stage_side_record":
			for m in SideMode.shown():
				SideRecords.submit(m, &"yi_sun_sin", {"t": 1754.0, "k": 11140, "r": 12, "n": 19, "difficulty": 0})
		"stage_seal_hint":
			State.clear_slots(who, 1)
			GameSettings.tips_seen = PackedStringArray()
		"stage_test":
			State.clear_slots(who, 1)
			HitRecordLog.force = true
			BossRush.armed = true
		"expedition", "expedition_far":
			State.clear_slots(who, 3)
		"stage_lock", "stage_lock_first", "buy_difficulty", "buy_expedition", "buy_slot", "buy_owned", "buy_notice", "stage_side_lock":
			who = "sejong"
			if id == "buy_slot" or id == "stage_lock":
				State.clear_slots(who, 1)
			elif id == "buy_difficulty":  # 다른 영웅으로 이겨 본 사람 (한 번도 못 이겼으면 구매 창 대신 한 줄: stage_lock_first)
				State.clear_slots("yi_sun_sin", 1)
			HitRecordLog.force = true
			PurchaseLockTest.toggle()
	var h := State.hero(who)
	var s := StageSelect.new()
	add_full(sv, s)
	s.open(h, CampaignProgress.new(State.stages(), GameSettings.hero_cleared), State.heroes())
	match id:
		"stage_new_notice":
			s.press(1)
		"stage_side", "stage_side_record", "stage_side_lock":
			s.press(StageSelectTabs.WHAT_SIDE)
		"expedition", "expedition_far":
			s.press(-2)
			if id == "expedition_far":
				s.press(-3)
				s.press(-3)
		"buy_difficulty", "stage_lock_first":
			s.press(-4)
		"buy_expedition":
			s.press(-2)
		"buy_slot":
			s.press(1)
		"buy_notice":
			s.press(-2)
			s.purchase_panel.service.notice = PurchaseService.PENDING
		"buy_owned":
			s.press(-2)
			PurchaseLockTest.set_bought(true)
		"scroll_full":
			s.press(-100)
		"scroll_empty":
			s.scroll.open(&"noryang_1598", 2, "노량")
	s.scroll._t = RecordScroll.OPEN_TIME
	gear(sv)
	BossRush.armed = false if id != "stage_test" else true
	return s


static func _settings(id: String, sv: Node) -> Control:
	HitRecordLog.force = true  # 시험판 (단추가 가장 많다)
	var s := SettingsScreen.new()
	add_full(sv, s)
	var tree := sv.get_tree()
	var paused := tree.paused
	s.exit_mode = &"quit" if id == "settings_quit" else &"title"
	s.open()
	tree.paused = paused
	s._was_paused = paused
	match id:
		"settings_exit", "settings_quit":
			s._confirming = true
		"settings_replay":
			s._replaying = true
			s._confirming = true
		"settings_test":
			s.tests.open()
		"credits":
			s.credits.size = s.size
			s.credits.open()
	return s
