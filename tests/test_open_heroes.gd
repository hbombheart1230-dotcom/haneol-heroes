extends "res://tests/lock_app.gd"
## 영웅 한꺼번에 열기 (사용자 12-29, 파일 규칙 그대로): 새 저장은 순신만, 순신이 한산도를 보통 이상으로 한 번 이기면 셋이 함께 열린다.
## 전체판을 사면 바로 열리고, 이미 하던 사람은 다시 잠기지 않는다. 유료 잠금은 그대로: 셋의 첫 전장은 무료, 2장은 구매 창.

const HINT := "처음이면 순신부터"
const LINE := "순신으로 한산도를 깨면 열립니다"
const ONLY_YI := ["yi_sun_sin"]


## 저장 파일이 없는 새 앱의 값.
func _new_save() -> void:
	LockRig.fresh_memory()
	GameSettings.remove_save_files()
	GameSettings.load_settings()


func _open() -> Array:
	return Array(HeroUnlock.open_ids(LockRig.heroes()))


## 저장하고 껐다 켠다.
func _reload() -> void:
	assert_int(GameSettings.save_settings()).is_equal(OK)
	LockRig.fresh_memory()
	GameSettings.load_settings()


func test_new_save_has_only_yi_and_one_plain_line() -> void:
	_new_save()
	assert_bool(HeroUnlock.enforcing()).is_true()
	assert_array(_open()).is_equal(ONLY_YI)
	var l := HeroUnlock.locks(LockRig.heroes(), LockRig.stages())
	assert_int(l.size()).is_equal(3)
	for id in ["gwanggaeto", "shin_saimdang", "sejong"]:
		assert_str(String(l[id])).is_equal(LINE)
	Loc.apply(Loc.EN)
	assert_bool(LockRig.korean(String(HeroUnlock.locks(LockRig.heroes(), LockRig.stages())["sejong"]))).is_false()
	Loc.apply(Loc.KO)


## 시험판은 전체판 잠금 규칙이 꺼져 있어도 산 것이 아니다: 이 규칙이 보인다.
func test_rule_shows_while_the_paid_lock_is_off() -> void:
	FullUnlock.rules_override = null
	_new_save()
	assert_bool(FullUnlock.enforcing()).is_equal(FullUnlock.rules().enabled)
	assert_bool(HeroUnlock.bought()).is_false()
	assert_array(_open()).is_equal(ONLY_YI)


func test_first_win_at_any_level_opens_three_at_once() -> void:
	var hs := LockRig.heroes()
	for level in 3:
		_new_save()
		var before := HeroUnlock.open_ids(hs)
		DifficultyUnlock.mark(hs[YI].id, level, hs[YI].campaign.ids()[0])
		var called := HeroUnlock.after_record(before, hs)
		assert_str(HeroUnlock.call_line(called)).is_equal("한얼이 세 영웅을 불렀습니다")
		assert_bool(GameSettings.heroes_all_open).is_true()
		assert_str(HeroUnlock.waiting_line(hs)).contains("새 영웅 셋")
		_reload()
		assert_int(_open().size()).is_equal(4)
		assert_array(Array(HeroUnlock.reveals(hs))).is_equal(["gwanggaeto", "shin_saimdang", "sejong"])
		GameSettings.hero_unlock_seen = HeroUnlock.reveals(hs)
		assert_bool(HeroUnlock.reveals(hs).is_empty()).is_true()
		assert_str(HeroUnlock.waiting_line(hs)).is_empty()
		assert_object(HeroUnlock.after_record(HeroUnlock.open_ids(hs), hs)).is_null()  # 다음 승리에는 부름 줄이 없다


## 첫 전장이 아닌 승리로는 안 열린다.
func test_another_battlefield_does_not_open() -> void:
	_new_save()
	var yi := LockRig.hero("yi_sun_sin")
	LockRig.win(yi, yi.campaign.ids()[1])
	assert_array(_open()).is_equal(ONLY_YI)


## 진짜 메뉴: 새 앱은 잠긴 카드가 안 골라지고, 지면 그대로, 이기면 셋이 함께 차오른 뒤 골라진다.
func test_play_lose_then_win_then_meet_three() -> void:
	await _launch()
	_stories()
	var sel: HeroSelect = main.hero_select
	for i in [GW, SA, SE]:
		_tap(sel, sel.slot_rect(i).get_center())
		assert_bool(sel.is_open()).is_true()
		assert_str(sel.notice).is_equal(LINE)
	await _pick_hero(YI)
	if _sel().is_open():
		await _card(0)
	if main.tutorial_director and main.tutorial_director.running():
		main.tutorial_director.run.skip()
	main.state.player_died()
	assert_array(_open()).is_equal(ONLY_YI)
	assert_str(main.hud.unlock_line).is_empty()
	GameSettings.back_to_stage_list()
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame
	await _scene()
	await _card(0)
	main.state.boss_defeated()
	assert_str(main.hud.unlock_line).is_equal("한얼이 세 영웅을 불렀습니다")
	GameSettings.back_to_stage_list()
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame
	await _scene()
	_to_heroes()
	sel = main.hero_select
	assert_int(sel.reveal_ids.size()).is_equal(3)
	assert_bool(sel.locks.is_empty()).is_true()
	assert_float(sel._lit(sel.heroes[GW])).is_equal(sel._lit(sel.heroes[SE]))
	assert_float(sel._lit(sel.heroes[SE])).is_less(1.0)
	await _pick_hero(SE)
	assert_str(String(main.player.hero.id)).is_equal("sejong")


## 12-27~12-29에 다른 영웅부터 하던 저장: 하나라도 제 첫 전장을 이겼으면 모두 열린 채, 뒤늦은 연출도 없다.
func test_save_that_won_with_another_hero_stays_open() -> void:
	var hs := LockRig.heroes()
	for i in [YI, GW, SA, SE]:
		_new_save()
		GameSettings.hero_id = hs[i].id
		LockRig.win(hs[i], hs[i].campaign.ids()[0])
		_reload()
		assert_int(_open().size()).override_failure_message(LockRig.HEROES[i]).is_equal(4)
		assert_bool(HeroUnlock.reveals(hs).is_empty()).is_true()


## 옛 순서 규칙(30·31)에서 새 영웅을 못 만난 채 온 저장: 그대로 다 열리고 뒤늦은 연출이 없다. 37에서 막 연 표시는 껐다 켜도 남는다.
func test_old_waiting_mark_is_dropped_once() -> void:
	_new_save()
	var hs := LockRig.heroes()
	LockRig.win(hs[YI], hs[YI].campaign.ids()[0])
	GameSettings.hero_unlock_pending = "gwanggaeto"
	assert_int(GameSettings.save_settings()).is_equal(OK)
	var cfg := ConfigFile.new()
	cfg.load(GameSettings.settings_path)
	cfg.set_value("meta", "save_version", 1)
	cfg.set_value("meta", "written_by", 1)
	assert_int(SafeConfig.save(cfg, GameSettings.settings_path)).is_equal(OK)  # 확인 글까지 맞춰
	LockRig.fresh_memory()
	GameSettings.load_settings()
	assert_int(_open().size()).is_equal(4)
	assert_bool(HeroUnlock.reveals(hs).is_empty()).is_true()
	assert_str(HeroUnlock.waiting_line(hs)).is_empty()
	GameSettings.hero_unlock_pending = "gwanggaeto"
	_reload()
	assert_int(HeroUnlock.reveals(hs).size()).is_equal(3)


## 영웅 고르기가 뜬 채 구매가 확인되면 바로 풀리고, 그대로 세종을 고른 뒤 환불되면 세종 목록에 남지 않는다.
func test_purchase_and_refund_reach_the_open_screen() -> void:
	await _launch()
	_stories()
	var sel: HeroSelect = main.hero_select
	assert_int(sel.locks.size()).is_equal(3)
	GameSettings.full_unlocked = true
	main.purchase_service.changed.emit()
	assert_bool(sel.locks.is_empty()).is_true()
	GameSettings.tutorial_done = true
	await _pick_hero(SE)
	assert_bool(_sel().is_open()).is_true()
	GameSettings.full_unlocked = false
	main.purchase_service.changed.emit()
	assert_bool(_sel().is_open()).is_false()
	assert_bool(sel.is_open()).is_true()
	assert_int(sel.locks.size()).is_equal(3)
	await _pick_hero(YI)
	assert_str(String(main.player.hero.id)).is_equal("yi_sun_sin")


## 판 중에 환불: 다음 화면은 잠긴 영웅의 판이 아니라 영웅 고르기.
func test_refund_during_a_run_goes_to_hero_select() -> void:
	GameSettings.full_unlocked = true
	GameSettings.hero_id = &"sejong"
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.save_settings()
	shop.server = true
	await _launch()
	_stories()
	await _card(0)
	assert_str(String(main.player.hero.id)).is_equal("sejong")
	assert_bool(main.waiting_pick).is_false()
	shop.server = false
	GameSettings.full_unlocked = false
	GameSettings.save_settings()  # 진짜 환불처럼 저장까지 (장면을 새로 열면 파일을 다시 읽는다)
	GameSettings.replay_start = true  # 결과 화면 "다시 하기"
	main.queue_free()
	await get_tree().process_frame
	await _scene()
	assert_bool(main.hero_select.is_open()).is_true()
	assert_bool(GameSettings.replay_start).is_false()


## 메뉴를 안 거치고 판을 바로 여는 시험·촬영 도구는 새 저장에서도 어느 영웅으로든 그대로 열린다.
func test_direct_start_is_not_stopped() -> void:
	LockRig.fresh_memory()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_id = &"sejong"
	GameSettings.hero_picked = true
	await _scene()
	assert_bool(HeroUnlock.enforcing()).is_true()
	assert_bool(main.hero_select.is_open()).is_false()
	assert_bool(main.waiting_pick).is_false()


## 사면 바로 넷. 이기기 전에 환불하면 다시 순신만, 산 채로 이겼으면 환불 뒤에도 넷 (연출 없음).
func test_buying_opens_at_once_and_a_refund_keeps_what_was_won() -> void:
	_new_save()
	var hs := LockRig.heroes()
	GameSettings.full_unlocked = true
	assert_int(_open().size()).is_equal(4)
	assert_bool(HeroUnlock.locks(hs, LockRig.stages()).is_empty()).is_true()
	GameSettings.full_unlocked = false
	assert_array(_open()).is_equal(ONLY_YI)
	GameSettings.full_unlocked = true
	var before := HeroUnlock.open_ids(hs)
	LockRig.win(hs[YI], hs[YI].campaign.ids()[0])
	assert_object(HeroUnlock.after_record(before, hs)).is_null()
	GameSettings.full_unlocked = false
	assert_bool(GameSettings.heroes_all_open).is_true()
	assert_int(_open().size()).is_equal(4)
	assert_bool(HeroUnlock.reveals(hs).is_empty()).is_true()


## 다른 영웅으로 이겼지만 '다 열림'이 안 적힌 저장: 메뉴를 여는 순간 적힌다 (구매 창이 이미 가진 것을 팔지 않는다).
func test_opened_save_is_settled_on_launch() -> void:
	LockRig.win(LockRig.hero("sejong"), LockRig.hero("sejong").campaign.ids()[0])
	GameSettings.hero_id = &"sejong"
	GameSettings.intro_seen = true
	GameSettings.heroes_all_open = false
	GameSettings.save_settings()
	await _launch()
	assert_bool(GameSettings.heroes_all_open).is_true()
	assert_int(PurchasePanel.lines_now().size()).is_equal(4)


## 마지막에 하던 영웅이 잠긴 저장 (이긴 적 없음): 그 영웅의 목록이 아니라 영웅 고르기로.
func test_a_locked_last_hero_goes_to_hero_select() -> void:
	GameSettings.hero_id = &"sejong"
	GameSettings.intro_seen = true
	GameSettings.save_settings()
	await _launch()
	assert_bool(main.hero_select.is_open()).is_true()
	assert_bool(_sel().is_open()).is_false()


## 함께 싸우기의 돕는 영웅은 잠겨 있어도 나온다 (전장 주인).
func test_a_locked_hero_still_helps() -> void:
	_new_save()
	var hs := LockRig.heroes()
	var rules := HomeSummonRules.new()
	assert_bool(rules.begin(hs, hs[YI], hs[SE].campaign.ids()[0])).is_true()


func test_first_hint_on_yi_card_until_the_first_win() -> void:
	var hs := LockRig.heroes()
	for i in [YI, GW, SA, SE]:
		_new_save()
		var sel: HeroSelect = auto_free(HeroSelect.new())
		sel.size = Vector2(720, 1280)
		add_child(sel)
		sel.open(hs)
		assert_array(Array(sel.tag_lines(hs[YI], 303.0))).contains([HINT])
		LockRig.win(hs[i], hs[i].campaign.ids()[0])  # 어느 영웅으로 이겨도
		assert_array(Array(sel.tag_lines(hs[YI], 303.0))).not_contains([HINT])


## 셋이 열린 뒤: 첫 전장은 무료, 이기면 2장은 구매 창.
func test_first_stages_are_free_and_the_second_meets_the_shop() -> void:
	for i in [GW, SA, SE]:
		LockRig.fresh_memory()
		LockRig.win(LockRig.hero("yi_sun_sin"), &"hansan_1592")
		GameSettings.intro_seen = true
		GameSettings.save_settings()
		await _launch()
		_stories()
		if _sel().is_open():
			_to_heroes()
		await _pick_hero(i)
		if _sel().is_open():
			await _card(0)
		assert_str(String(main.run_config.stage.id)).is_equal(String(main.player.hero.campaign.ids()[0]))
		await _win_to_list()
		assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.PAID)
		await _card(1)
		assert_bool(_panel().visible).is_true()
		_press_panel(PurchasePanel.CLOSE)
