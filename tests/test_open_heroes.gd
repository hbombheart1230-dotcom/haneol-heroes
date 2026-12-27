extends "res://tests/lock_app.gd"
## 네 영웅 처음부터 (사용자 12-27): 새 저장에서 넷 다 고를 수 있고, 순서대로 열기의 흔적(여는 조건·부름 줄·새 영웅 줄)은 없다.
## 순신 카드의 "처음이면 순신부터"는 첫 승리까지만. 유료 잠금은 그대로: 네 영웅의 첫 전장은 무료, 광개토·사임당·세종 2장은 구매 창.

const HINT := "처음이면 순신부터"


## 저장 파일이 없는 새 앱의 값.
func _new_save() -> void:
	LockRig.fresh_memory()
	GameSettings.remove_save_files()
	GameSettings.load_settings()


func test_new_save_opens_all_four_with_no_trace() -> void:
	_new_save()
	var hs := LockRig.heroes()
	assert_bool(HeroUnlock.rules().enabled).is_false()
	assert_int(HeroUnlock.open_heroes(hs).size()).is_equal(4)
	assert_bool(HeroUnlock.locks(hs, LockRig.stages()).is_empty()).is_true()
	var before := HeroUnlock.open_ids(hs)
	LockRig.win(hs[YI], hs[YI].campaign.ids()[0])
	assert_object(HeroUnlock.after_record(before, hs)).is_null()  # 결과 화면 부름 줄·소리 없음
	assert_str(GameSettings.hero_unlock_pending).is_empty()
	assert_str(String(HeroUnlock.pending_reveal(hs))).is_empty()
	assert_str(HeroUnlock.waiting_line(hs)).is_empty()


## 순서대로 하던 저장 (새 영웅을 아직 못 만남): 바로 다 열리고, 남은 표시는 화면에 안 나온다.
func test_save_midway_through_the_order_opens_all() -> void:
	var hs := LockRig.heroes()
	GameSettings.heroes_all_open = false
	GameSettings.hero_unlock_pending = "gwanggaeto"
	GameSettings.hero_id = &"yi_sun_sin"
	LockRig.win(hs[YI], hs[YI].campaign.ids()[0])
	assert_int(GameSettings.save_settings()).is_equal(OK)
	LockRig.fresh_memory()
	GameSettings.load_settings()
	assert_int(HeroUnlock.open_heroes(hs).size()).is_equal(4)
	assert_str(String(HeroUnlock.pending_reveal(hs))).is_empty()
	assert_str(HeroUnlock.waiting_line(hs)).is_empty()


func test_first_hint_on_yi_card_until_the_first_win() -> void:
	var hs := LockRig.heroes()
	for i in [YI, GW, SA, SE]:
		_new_save()
		var sel: HeroSelect = auto_free(HeroSelect.new())
		sel.size = Vector2(720, 1280)
		add_child(sel)
		sel.open(hs)
		assert_array(Array(sel.tag_lines(hs[YI], 303.0))).contains([HINT])
		for other in [GW, SA, SE]:
			assert_array(Array(sel.tag_lines(hs[other], 303.0))).not_contains([HINT])
		LockRig.win(hs[i], hs[i].campaign.ids()[0])  # 어느 영웅으로 이겨도
		assert_array(Array(sel.tag_lines(hs[YI], 303.0))).not_contains([HINT])


func test_paid_lock_is_unchanged_for_a_new_player() -> void:
	await _launch()
	_stories()
	assert_bool(main.hero_select.locks.is_empty()).is_true()
	assert_bool(FullUnlock.enforcing()).is_true()
	for h in LockRig.heroes():
		assert_bool(FullUnlock.slot_locked(h.id, 0)).is_false()
		for slot in [1, 2]:
			assert_bool(FullUnlock.slot_locked(h.id, slot)).is_equal(h.id != &"yi_sun_sin")


## 새 앱에서 광개토·사임당·세종을 바로 골라 첫 전장, 이기면 2장은 구매 창.
func test_new_player_plays_each_first_stage_and_meets_the_shop_on_the_second() -> void:
	for i in [GW, SA, SE]:
		GameSettings.remove_save_files()
		await _launch()
		_stories()
		await _pick_hero(i)
		if _sel().is_open():
			await _card(0)
		assert_str(String(main.run_config.stage.id)).is_equal(String(main.player.hero.campaign.ids()[0]))
		assert_str(String(main.player.hero.id)).is_equal(LockRig.HEROES[i])
		await _win_to_list()
		assert_int(_sel().state_of(1)).is_equal(CampaignProgress.State.PAID)
		await _card(1)
		assert_bool(_panel().visible).is_true()
		assert_bool(main.waiting_pick).is_true()
		_press_panel(PurchasePanel.CLOSE)
