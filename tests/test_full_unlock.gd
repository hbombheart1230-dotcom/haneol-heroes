extends GdUnitTestSuite
## 한 번 사면 전체판 (사용자 결정 2026-12-02): 무료 = 네 영웅 1칸 + 순신 2·3칸 (보통만), 사면 = 나머지 영웅 2·3칸·원정·어려움·지옥.
## 규칙은 데이터 (data/monetization/full_unlock_rules.tres), 잠금 판정은 FullUnlock, 구매는 PurchaseService (+가짜 구매).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _old_owned: bool
var _old_fake: bool
var _old_path: String
var _old_level_cleared: Dictionary
var _old_diff: StringName
var _old_open_all: bool
var _old_force: bool
var _old_hero_cleared: Dictionary


func before_test() -> void:
	_old_owned = GameSettings.full_unlocked
	_old_fake = GameSettings.fake_store
	_old_path = GameSettings.settings_path
	_old_level_cleared = GameSettings.level_cleared
	_old_diff = GameSettings.difficulty_id
	_old_open_all = GameSettings.test_open_all
	_old_force = HitRecordLog.force
	_old_hero_cleared = GameSettings.hero_cleared
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.full_unlocked = false
	GameSettings.level_cleared = {}
	GameSettings.hero_cleared = {}  # 보통 깸으로 센다: 전체 시험에서 앞 스위트가 남긴 깸이 난이도를 열지 않게
	GameSettings.test_open_all = false
	FullUnlock.rules_override = _on_rules()


func after_test() -> void:
	GameSettings.remove_save_files()
	GameSettings.settings_path = _old_path
	GameSettings.full_unlocked = _old_owned
	GameSettings.fake_store = _old_fake
	GameSettings.level_cleared = _old_level_cleared
	GameSettings.difficulty_id = _old_diff
	GameSettings.test_open_all = _old_open_all
	HitRecordLog.force = _old_force
	GameSettings.hero_cleared = _old_hero_cleared
	FullUnlock.rules_override = null


## 파일 규칙을 복사해 켠 것 (시험판 규칙은 꺼져 있다).
func _on_rules() -> FullUnlockRules:
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	return r


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


## 모든 영웅의 모든 칸이 만들어진 것으로 (칸 상태가 곧 열림이 아니게).
func _progress(cleared: Dictionary = {}) -> CampaignProgress:
	var stages: Array[StageTheme] = []
	for h in HEROES:
		for sid in _hero(h).campaign.ids():
			var st := StageTheme.new()
			st.id = sid
			stages.append(st)
	return CampaignProgress.new(stages, cleared)


func test_shipped_rules_are_off_and_describe_the_free_part() -> void:
	var r := load(FullUnlock.RULES_PATH) as FullUnlockRules
	assert_bool(r.enabled).is_false()  # 시험판에서는 아무것도 안 잠긴다
	assert_str(r.product_id).is_equal("full_unlock")
	for h in ["gwanggaeto", "sejong", "shin_saimdang"]:
		assert_bool(r.is_slot_free(StringName(h), 0)).is_true()
		assert_bool(r.is_slot_free(StringName(h), 1)).is_false()
		assert_bool(r.is_slot_free(StringName(h), 2)).is_false()
	for i in 3:
		assert_bool(r.is_slot_free(&"yi_sun_sin", i)).is_true()
	assert_bool(r.is_difficulty_free(0)).is_true()
	assert_bool(r.is_difficulty_free(1)).is_false()
	assert_bool(r.is_difficulty_free(2)).is_false()
	assert_bool(r.expedition_free).is_false()


func test_rules_off_locks_nothing() -> void:
	FullUnlock.rules_override = null  # 파일 규칙 (꺼짐)
	assert_bool(FullUnlock.enforcing()).is_false()
	assert_bool(FullUnlock.slot_locked(&"sejong", 2)).is_false()
	assert_bool(FullUnlock.difficulty_locked(2)).is_false()
	assert_bool(FullUnlock.expedition_locked()).is_false()


func test_slot_states_when_not_bought() -> void:
	var p := _progress()
	for h in ["gwanggaeto", "sejong", "shin_saimdang"]:
		var hero := _hero(h)
		assert_int(p.state(hero, 0)).is_equal(CampaignProgress.State.OPEN)
		assert_int(p.state(hero, 1)).is_equal(CampaignProgress.State.LOCKED)  # 앞 전장부터 (메인 12-07 (가): 구매 안내는 열릴 차례에)
		assert_int(p.state(hero, 2)).is_equal(CampaignProgress.State.LOCKED)
		var won := _progress({h: PackedStringArray([String(hero.campaign.slots[0].id)])})
		assert_int(won.state(hero, 1)).is_equal(CampaignProgress.State.PAID)  # 1장을 이기면 2장이 '전체판에서 열림'
		assert_int(won.state(hero, 2)).is_equal(CampaignProgress.State.LOCKED)
	var yi := _hero("yi_sun_sin")
	assert_int(p.state(yi, 1)).is_equal(CampaignProgress.State.LOCKED)  # 순신 2칸은 무료지만 앞 칸을 이겨야
	var q := _progress({"yi_sun_sin": PackedStringArray([String(yi.campaign.slots[0].id)])})
	assert_int(q.state(yi, 1)).is_equal(CampaignProgress.State.OPEN)
	assert_int(q.state(yi, 0)).is_equal(CampaignProgress.State.CLEARED)


func test_bought_opens_everything_in_order() -> void:
	GameSettings.full_unlocked = true
	var p := _progress()
	var sj := _hero("sejong")
	assert_int(p.state(sj, 1)).is_equal(CampaignProgress.State.LOCKED)  # 사도 앞 칸을 이겨야 열림 (순서는 그대로)
	var q := _progress({"sejong": PackedStringArray([String(sj.campaign.slots[0].id)])})
	assert_int(q.state(sj, 1)).is_equal(CampaignProgress.State.OPEN)
	assert_bool(FullUnlock.difficulty_locked(2)).is_false()
	assert_bool(FullUnlock.expedition_locked()).is_false()


## 시험 기준 변경 (외부 검토 12-19, 메인 12-20): 이긴 기록은 남지만 열림은 지금 권한으로 — 시험판에서 깬 유료 칸도 사기 전엔 잠김.
func test_a_cleared_paid_slot_keeps_its_record_but_needs_the_purchase() -> void:
	var sj := _hero("sejong")
	var q := _progress({"sejong": PackedStringArray([String(sj.campaign.slots[1].id)])})  # 시험판에서 이미 깬 칸
	assert_int(q.state(sj, 1)).is_equal(CampaignProgress.State.PAID)
	assert_bool(q.has_cleared(sj, sj.campaign.slots[1].id)).is_true()  # 기록은 그대로
	GameSettings.full_unlocked = true
	assert_int(q.state(sj, 1)).is_equal(CampaignProgress.State.CLEARED)  # 사면 이김으로 돌아온다


func test_expedition_is_locked_with_the_lock_label() -> void:
	var yi := _hero("yi_sun_sin")
	var p := _progress({"yi_sun_sin": PackedStringArray([String(yi.campaign.slots[0].id)])})
	assert_bool(p.expedition_open(yi)).is_false()
	assert_str(p.expedition_reason(yi)).is_equal(FullUnlock.LOCK_LABEL)
	GameSettings.full_unlocked = true
	assert_bool(FullUnlock.expedition_locked()).is_false()


func test_hard_and_hell_need_the_purchase_even_after_clearing_normal() -> void:
	var yi := _hero("yi_sun_sin")
	var list := DifficultyList.get_default()
	var p := _progress()
	for sid in yi.campaign.ids():
		DifficultyUnlock.mark(yi.id, 0, sid)
	assert_bool(DifficultyUnlock.is_open(list.entry(&"hard"), yi, yi, p, list)).is_false()
	assert_bool(DifficultyUnlock.is_open(list.entry(&"normal"), yi, yi, p, list)).is_true()
	GameSettings.difficulty_id = &"hard"
	assert_str(String(DifficultyUnlock.effective_id(&"hard", yi, yi, p, list))).is_equal("normal")  # 산 적 없으면 보통으로
	GameSettings.full_unlocked = true
	assert_bool(DifficultyUnlock.is_open(list.entry(&"hard"), yi, yi, p, list)).is_true()  # 사면 원래 조건(보통을 다 깸)만 본다


func test_fake_store_buy_refund_and_restore() -> void:
	GameSettings.fake_store = true
	var svc: PurchaseService = auto_free(PurchaseService.new())
	add_child(svc)
	svc.start()
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	assert_str(svc.price_text).is_not_empty()
	assert_bool(GameSettings.full_unlocked).is_false()
	svc.buy()
	assert_bool(GameSettings.full_unlocked).is_true()
	svc.restore()  # 복원은 소유를 그대로 확인
	assert_bool(GameSettings.full_unlocked).is_true()
	svc.fake_refund()
	assert_bool(GameSettings.full_unlocked).is_false()
	# 저장·복원: 샀다는 기록이 설정 파일에 남아 다시 켜도 그대로
	svc.buy()
	GameSettings.full_unlocked = false
	GameSettings.load_settings()
	assert_bool(GameSettings.full_unlocked).is_true()


func test_service_without_a_backend_says_unavailable() -> void:
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = PurchaseBackend.new()  # 아무것도 못 하는 창구
	add_child(svc)
	svc.start()
	assert_int(svc.status).is_equal(PurchaseService.Status.UNAVAILABLE)
	svc.buy()  # 살 수 없는 상태에서는 아무 일도 없다
	assert_bool(GameSettings.full_unlocked).is_false()


func test_tapping_a_paid_card_opens_the_purchase_panel_and_buying_unlocks() -> void:
	GameSettings.fake_store = true
	var svc: PurchaseService = auto_free(PurchaseService.new())
	add_child(svc)
	svc.start()
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	sel.purchase_service = svc
	add_child(sel)
	var sj := _hero("sejong")
	var all: Array[HeroData] = []
	for h in HEROES:
		all.append(_hero(h))
	sel.open(sj, _progress({"sejong": PackedStringArray([String(sj.campaign.slots[0].id)])}), all)  # 1장을 이김
	assert_int(sel.state_of(1)).is_equal(CampaignProgress.State.PAID)
	assert_bool(sel.press(1)).is_false()  # 전장으로 못 들어감
	assert_bool(sel.purchase_panel.visible).is_true()
	# 사기 단추를 누르면 열린다
	var b := sel.purchase_panel.button_rect(PurchasePanel.BUY).get_center()
	sel.handle_touch(0, b, true)
	sel.handle_touch(0, b, false)
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_int(sel.state_of(1)).is_equal(CampaignProgress.State.OPEN)  # 사고 나면 바로 열림 (1장은 이김)
	assert_int(sel.state_of(2)).is_equal(CampaignProgress.State.LOCKED)  # 3장은 순서(2장을 이겨야)만 남는다
	# 닫기 단추
	var c := sel.purchase_panel.button_rect(PurchasePanel.CLOSE).get_center()
	sel.handle_touch(0, c, true)
	sel.handle_touch(0, c, false)
	assert_bool(sel.purchase_panel.visible).is_false()


func test_locked_expedition_and_difficulty_buttons_also_ask_to_buy() -> void:
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var yi := _hero("yi_sun_sin")
	var all: Array[HeroData] = [yi, _hero("sejong")]
	var won := PackedStringArray()
	for sid in yi.campaign.ids():  # 18.2 규칙: 어려움은 그 영웅의 만든 칸을 보통으로 모두 이기면 열림 (사면 바로 열리게)
		won.append(String(sid))
		DifficultyUnlock.mark(yi.id, 0, sid)
	sel.open(yi, _progress({"yi_sun_sin": won}), all)
	assert_bool(sel.press(-2)).is_false()
	assert_bool(sel.purchase_panel.visible).is_true()
	sel.purchase_panel.close()
	sel.press(-4)  # 난이도 단추: 어려움은 사야 열림
	assert_bool(sel.purchase_panel.visible).is_true()


## 시험판 '모두 열기'는 전체판 잠금보다 먼저: 원정 단추가 구매 창이 아니라 원정을 연다 (독립 검토).
func test_open_all_beats_the_paid_expedition_lock() -> void:
	GameSettings.test_open_all = true  # after_test가 되돌림
	HitRecordLog.force = true  # 시험 스위치는 헤드리스에서 꺼져 있다 (TestToggles.enabled)
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var yi := _hero("yi_sun_sin")
	var all: Array[HeroData] = [yi, _hero("sejong")]
	sel.open(yi, _progress(), all)
	assert_bool(OpenAll.on()).is_true()
	assert_bool(sel.press(-2)).is_true()
	assert_bool(sel.purchase_panel.visible).is_false()
	assert_str(sel.progress.expedition_reason(yi)).is_empty()


func test_panel_price_line_uses_play_price_and_never_invents_one() -> void:
	var panel: PurchasePanel = auto_free(PurchasePanel.new())
	assert_str(panel.price_line()).not_contains("3,900").not_contains("4,900").not_contains("원래")  # Play 응답이 없으면 값 글 없음 (지어낸 출시 기념가 금지)
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.price_text = "₩4,900"
	panel.service = svc
	assert_str(panel.price_line()).contains("₩4,900")


## 시험용 창구: 연결은 즉시 성공, 사기는 아무 것도 보내지 않거나(보류된 결제) 조회 결과만 보낸다.
class StubBackend extends PurchaseBackend:
	var fail_first_start: bool = false
	var starts: int = 0
	var on_buy: Callable = Callable()

	func start(_id: String) -> void:
		starts += 1
		if fail_first_start and starts == 1:
			connect_failed.emit("연결 실패")
		else:
			connected.emit("4,900원")

	func buy() -> void:
		if on_buy.is_valid():
			on_buy.call(self)


func test_buying_state_does_not_get_stuck() -> void:
	var stub := StubBackend.new()
	stub.on_buy = func(b: StubBackend) -> void: b.ownership.emit(false)  # 이미 가졌다고 해서 조회했더니 아니라는 답
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = stub
	add_child(svc)
	svc.start()
	svc.buy()
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)  # 사기 단추가 다시 눌린다
	stub.on_buy = func(b: StubBackend) -> void: b.buy_failed.emit("결제 대기 중입니다")  # 보류된 결제
	svc.buy()
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	assert_str(svc.message).contains("대기")
	stub.on_buy = Callable()  # 아무 응답이 없으면 BUYING에 머문다 (Play가 응답할 때까지) — 그래도 복원으로 풀 수 있어야
	svc.buy()
	assert_int(svc.status).is_equal(PurchaseService.Status.BUYING)
	stub.ownership.emit(true)
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	assert_bool(GameSettings.full_unlocked).is_true()


func test_failed_connection_is_retried_when_buying_or_opening_the_panel() -> void:
	var stub := StubBackend.new()
	stub.fail_first_start = true
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = stub
	add_child(svc)
	svc.start()
	assert_int(svc.status).is_equal(PurchaseService.Status.UNAVAILABLE)
	svc.buy()  # 사기를 눌렀더니 다시 연결
	assert_int(stub.starts).is_equal(2)
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	# 구매 창을 열 때도
	var stub2 := StubBackend.new()
	stub2.fail_first_start = true
	var svc2: PurchaseService = auto_free(PurchaseService.new())
	svc2.backend = stub2
	add_child(svc2)
	svc2.start()
	var panel: PurchasePanel = auto_free(PurchasePanel.new())
	panel.service = svc2
	panel.open("시험")
	assert_int(svc2.status).is_equal(PurchaseService.Status.READY)


func test_difficulty_button_asks_to_buy_and_shows_the_condition_first() -> void:
	var sel: StageSelect = auto_free(StageSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var yi := _hero("yi_sun_sin")
	var all: Array[HeroData] = [yi]
	sel.open(yi, _progress({"sejong": PackedStringArray(["gyeongbokgung_1433"])}), all)  # 이 영웅으로는 아직 (다른 영웅으로 이겨 본 사람): 그래도 사 둘 수 있고, 사기 전에 조건이 보인다 (사용자 12-22)
	sel.press(-4)
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(sel.purchase_panel.condition).contains("보통으로 이기면")
	sel.purchase_panel.close()
	for sid in yi.campaign.ids():
		DifficultyUnlock.mark(yi.id, 0, sid)  # 보통을 다 깼다: 조건 글 없이
	sel.press(-4)
	assert_bool(sel.purchase_panel.visible).is_true()
	assert_str(sel.purchase_panel.condition).is_empty()