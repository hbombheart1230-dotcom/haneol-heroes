extends "res://tests/lock_app.gd"
## 정식 판의 구매 이야기 여섯 (12-25): 처음부터 끝까지 한 줄로.


## 새 사람이 순신 셋과 다른 세 영웅의 첫 전장을 다 이긴다 (무료 전부). 구매 창은 한 번도 저절로 안 뜬다.
func _play_all_free() -> void:
	await _launch()
	_stories()
	await _pick_hero(YI)
	await _win_to_list()
	for i in [1, 2]:
		await _card(i)
		await _win_to_list()
		assert_bool(_panel().visible).is_false()
	for i in [GW, SA, SE]:
		_to_heroes()
		await _pick_hero(i)
		if _sel().is_open():
			await _card(0)
		await _win_to_list()
		assert_bool(_panel().visible).is_false()


## 1. 무료를 다 깸 → 구매 창 → 삼 → 바로 열림 → 껐다 켬 → 환불 → 잠김, 기록은 남음 → 다시 삼.
func test_story_1_free_buy_restart_refund_buy_again() -> void:
	await _play_all_free()
	assert_int(HeroUnlock.open_heroes(main.playable_heroes()).size()).is_equal(4)
	assert_str(String(main.player.hero.id)).is_equal("sejong")
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.PAID)
	_tap(_sel(), StageSelectTabs.rect(_sel()._vp(), 1).get_center())
	_tap(_sel(), StageSelectSide.rect_of(_sel()._vp(), 0).get_center())  # 끝없는 싸움도 전체판
	assert_bool(_panel().visible).is_true()
	_press_panel(PurchasePanel.CLOSE)
	assert_bool(main.waiting_pick).is_true()
	_tap(_sel(), StageSelectTabs.rect(_sel()._vp(), 0).get_center())
	await _card(1)
	assert_bool(_panel().visible).is_true()
	_press_panel(PurchasePanel.BUY)
	assert_int(shop.asked_to_pay).is_equal(1)
	assert_bool(GameSettings.full_unlocked).is_true()
	_press_panel(PurchasePanel.CLOSE)
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.OPEN)
	await _card(1)
	assert_str(String(main.run_config.stage.id)).is_equal(String(main.player.hero.campaign.ids()[1]))
	await _win_to_list()
	await _launch()  # 껐다 켬
	_stories()
	assert_bool(FullUnlock.owned()).is_true()
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.CLEARED)
	assert_int(_sel().state_of(2)).is_equal(CampaignProgress.State.OPEN)
	_tap(_sel(), DifficultyPick.rect(_sel()._vp()).get_center())
	assert_str(String(GameSettings.difficulty_id)).is_equal("hard")
	shop.server = false  # 환불: 다음에 앞으로 돌아올 때 안다
	main.purchase_service.on_resumed()
	assert_bool(FullUnlock.owned()).is_false()
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.PAID)
	assert_bool(SideMode.locked(SideMode.ENDLESS)).is_true()
	assert_int(_sel().shown_level(0)).is_equal(0)
	await _launch()
	_stories()
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.PAID)
	assert_bool(_sel().progress.has_cleared(main.player.hero, main.player.hero.campaign.ids()[1])).is_true()  # 기록은 남는다
	await _card(1)
	_press_panel(PurchasePanel.BUY)
	_press_panel(PurchasePanel.CLOSE)
	assert_int(shop.asked_to_pay).is_equal(2)
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.CLEARED)
	assert_int(_sel().state_of(2)).is_equal(CampaignProgress.State.OPEN)


## 2. 산 사람이 인터넷 없이 켬: 그대로 열려 있고 구매 창도 안 뜬다. 안 산 사람이 인터넷 없이 사기를 누르면 까닭을 말한다.
func test_story_2_offline() -> void:
	_save_all_free()
	shop.server = true
	await _launch()
	assert_bool(FullUnlock.owned()).is_true()
	shop.online = false
	await _launch()
	assert_int(main.purchase_service.status).is_equal(PurchaseService.Status.UNAVAILABLE)
	assert_bool(FullUnlock.owned()).is_true()
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.OPEN)
	await _card(1)
	assert_bool(_panel().visible).is_false()
	assert_bool(main.waiting_pick).is_false()
	shop.online = true  # 환불된 뒤 다시 인터넷 없이
	shop.server = false
	await _launch()
	shop.online = false
	await _launch()
	assert_bool(FullUnlock.owned()).is_false()
	await _card(1)
	_press_panel(PurchasePanel.BUY)
	assert_int(shop.asked_to_pay).is_equal(0)
	assert_str(_panel().status_line()).is_not_empty()
	_press_panel(PurchasePanel.RESTORE)
	assert_str(_panel().status_line()).is_equal(PurchaseService.UNREACHED)
	assert_bool(FullUnlock.owned()).is_false()


## 3. 보류 결제: 안 열리고, 다시 눌러도 두 번 결제하지 않고, 끝나면 앱에 돌아올 때 열린다. 껐다 켜도 같다.
func test_story_3_pending_payment_finishes_later() -> void:
	_save_all_free()
	shop.slow = true
	await _launch()
	await _card(1)
	_press_panel(PurchasePanel.BUY)
	assert_bool(FullUnlock.owned()).is_false()
	assert_str(_panel().status_line()).is_equal(PurchaseService.PENDING)
	_press_panel(PurchasePanel.BUY)
	assert_int(shop.asked_to_pay).is_equal(1)
	_press_panel(PurchasePanel.CLOSE)
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.PAID)
	shop.server = true
	shop.pending.emit(false)
	main.purchase_service.on_resumed()
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.OPEN)
	assert_bool(_panel().visible).is_false()
	await _launch()
	assert_bool(FullUnlock.owned()).is_true()


## 4. 지웠다 다시 깜: 구글 백업으로 진행은 오고 구매 파일은 없다. 인터넷이 있으면 켜자마자, 없었으면 복원 단추로 열린다. 이긴 기록 그대로.
func test_story_4_reinstall_with_backup_and_restore() -> void:
	_save_all_free()
	shop.server = true
	await _launch()
	assert_int(GameSettings.save_settings()).is_equal(OK)
	await _quit()
	SafeConfig.remove_all(PurchaseStore.path(GameSettings.settings_path))
	shop.online = false
	await _launch()
	assert_bool(FullUnlock.owned()).is_false()
	assert_int(_sel().state_of(0)).is_equal(CampaignProgress.State.CLEARED)
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.PAID)
	await _card(1)
	shop.online = true
	_press_panel(PurchasePanel.RESTORE)
	assert_bool(FullUnlock.owned()).is_true()
	assert_str(_panel().status_line()).is_equal(PurchaseService.FOUND)
	_press_panel(PurchasePanel.CLOSE)
	assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.OPEN)
	assert_int(shop.asked_to_pay).is_equal(0)


## 5. 조작 안내 도중: 결제 소식(보류 끝남·환불·끊김)이 와도 창이 안 끼어들고 안내가 그대로 이어진다.
func test_story_5_nothing_interrupts_the_first_lesson() -> void:
	await _launch()
	_stories()
	await _pick_hero(YI)
	assert_bool(main.tutorial_director.running()).is_true()
	var svc: PurchaseService = main.purchase_service
	for news: Callable in [func() -> void: shop.pending.emit(true), func() -> void: shop.ownership.emit(true),
			func() -> void: shop.ownership.emit(false), func() -> void: shop.connect_failed.emit("끊김"), func() -> void: svc.on_resumed()]:
		news.call()
		await get_tree().process_frame
		assert_bool(_panel().is_visible_in_tree()).is_false()
		assert_bool(_sel().is_open()).is_false()
		assert_bool(main.tutorial_director.running()).is_true()
	main.tutorial_director.run.skip()
	assert_bool(_panel().is_visible_in_tree()).is_false()


## 6. 영어 화면: 구매 창을 여는 길마다, 그리고 가게의 답마다 한글이 없다.
func test_story_6_english() -> void:
	_save_all_free()
	Loc.apply(Loc.EN)
	GameSettings.language = "en"
	GameSettings.save_settings()
	await _launch()
	assert_bool(Loc.english).is_true()
	var lines: Array[String] = []
	var note := func() -> void:
		lines.append_array([_panel().reason, _panel().condition, _panel().status_line(), _panel().price_line(), _sel().notice, Loc.t(_sel().locked_line())])
	for at: Vector2 in [_sel().card_rect(1).position + Vector2(100, 60), _sel().expedition_rect().get_center(), DifficultyPick.rect(_sel()._vp()).get_center()]:
		_tap(_sel(), at)
		assert_bool(_panel().visible).is_true()
		note.call()
		_press_panel(PurchasePanel.RESTORE)
		note.call()
		shop.slow = true
		_press_panel(PurchasePanel.BUY)
		note.call()
		shop.pending.emit(false)
		_press_panel(PurchasePanel.CLOSE)
	shop.slow = false
	await _card(1)
	_press_panel(PurchasePanel.BUY)
	note.call()
	_press_panel(PurchasePanel.CLOSE)
	for s in lines:
		assert_bool(LockRig.korean(s)).override_failure_message(s).is_false()


## 산 순간 잠겼던 영웅도 원정에서 바로 돌아볼 수 있다 (목록을 나갔다 오지 않아도).
func test_buying_opens_every_expedition_hero_at_once() -> void:
	LockRig.win(LockRig.hero("yi_sun_sin"), &"hansan_1592")  # 순신 1장만: 광개토까지만 열림
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.intro_seen = true
	GameSettings.tutorial_seen_heroes = PackedStringArray(["yi_sun_sin"])
	GameSettings.save_settings()
	await _launch()
	HeroUnlock.rules_override = LockRig.ordered()
	GameSettings.heroes_all_open = false
	_sel().set_others(HeroUnlock.open_heroes(main.playable_heroes()))
	assert_int(_sel().others.size()).is_equal(1)
	_tap(_sel(), _sel().expedition_rect().get_center())
	_press_panel(PurchasePanel.BUY)
	_press_panel(PurchasePanel.CLOSE)
	assert_int(_sel().others.size()).is_equal(3)
	_tap(_sel(), _sel().expedition_rect().get_center())
	assert_bool(_sel().expedition).is_true()
