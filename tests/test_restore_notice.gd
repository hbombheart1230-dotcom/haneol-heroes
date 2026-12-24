extends GdUnitTestSuite
## 구매 복원·사기 실패의 안내 (S20 12-24: [구매 복원]을 눌러도 창에 아무 글도 없었다).
## 누르면 바로 '찾는 중' → 되찾음 · 이 계정에 없음 · 닿지 못함 · 시간 끝. 기다리는 동안 다시 눌러도 조회 하나.
## 진짜 Play 창구(PlayPurchaseBackend)에 가짜 플러그인을 끼워 본다.

const PRODUCT := "full_unlock"

var _old: Array


class StubClient extends Node:
	var queried := 0
	var started := 0
	var buy_reply := {"response_code": 0}

	func query_purchases(_type: int, _subs: bool = false) -> void:
		queried += 1

	func query_product_details(_ids: PackedStringArray, _type: int) -> void:
		pass

	func acknowledge_purchase(_token: String) -> void:
		pass

	func start_connection() -> void:
		started += 1

	func purchase(_id: String) -> Dictionary:
		return buy_reply


func before_test() -> void:
	_old = [GameSettings.full_unlocked, GameSettings.settings_path, PurchaseStore.source, PurchaseStore.unacked, Loc.english, HitRecordLog.force]
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	PurchaseLockTest.clear()
	GameSettings.full_unlocked = false
	PurchaseStore.source = ""
	PurchaseStore.unacked = PackedStringArray()
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	Loc.apply(Loc.KO)


func after_test() -> void:
	PurchaseLockTest.clear()
	GameSettings.remove_save_files()
	GameSettings.full_unlocked = _old[0]
	GameSettings.settings_path = _old[1]
	PurchaseStore.source = _old[2]
	PurchaseStore.unacked = _old[3]
	Loc.apply("en" if _old[4] else Loc.KO)
	HitRecordLog.force = _old[5]
	FullUnlock.rules_override = null


## [서비스, 창구, 가짜 플러그인, 구매 창]: 연결돼 살 수 있는 상태로 창을 연다.
func _ready_panel() -> Array:
	var b := PlayPurchaseBackend.new()
	var stub: StubClient = StubClient.new()
	b._client = stub
	b._product = PRODUCT
	b.ledger.product = PRODUCT
	b.schedule = func(_d: float, _cb: Callable) -> void: pass
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = b
	add_child(svc)
	svc.start()  # 연결 시작 (가짜 플러그인은 나무에 붙는다)
	b._on_connected()
	b._on_details({"response_code": 0, "product_details": [{"product_id": PRODUCT, "formatted_price": "₩4,900"}]})
	b._on_query({"response_code": 0, "purchases": []})
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	var panel: PurchasePanel = auto_free(PurchasePanel.new())
	add_child(panel)
	panel.service = svc
	panel.open("시험")
	stub.queried = 0
	stub.started = 0
	return [svc, b, stub, panel]


func _tap(panel: PurchasePanel, which: int) -> void:
	var at := panel.button_rect(which).get_center()
	panel.handle_touch(0, at, true)
	panel.handle_touch(0, at, false)


func _bought() -> Dictionary:
	return {"response_code": 0, "purchases": [{"product_ids": [PRODUCT], "purchase_state": 1, "is_acknowledged": true, "purchase_token": "tok"}]}


func test_press_says_finding_and_asks_once() -> void:
	var p := _ready_panel()
	assert_str(p[3].status_line()).is_empty()
	_tap(p[3], PurchasePanel.RESTORE)
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	_tap(p[3], PurchasePanel.RESTORE)
	assert_int(p[2].queried).is_equal(1)
	p[1]._on_query({"response_code": 0, "purchases": []})
	assert_str(p[3].status_line()).is_equal(PurchaseService.NOT_FOUND)
	_tap(p[3], PurchasePanel.RESTORE)  # 끝난 뒤에는 다시 물을 수 있다
	assert_int(p[2].queried).is_equal(2)


func test_found() -> void:
	var p := _ready_panel()
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_query(_bought())
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_str(p[3].status_line()).is_equal(PurchaseService.FOUND)


func test_pending_payment_is_not_called_missing() -> void:
	var p := _ready_panel()
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_query({"response_code": 0, "purchases": [{"product_ids": [PRODUCT], "purchase_state": 2, "purchase_token": "tok"}]})
	assert_str(p[3].status_line()).is_equal(PurchaseService.PENDING)


func test_query_error_says_unreached() -> void:
	var p := _ready_panel()
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_query({"response_code": 12})
	assert_str(p[3].status_line()).is_equal(PurchaseService.UNREACHED)
	assert_bool(p[0].restoring).is_false()


## 끊겨 있으면 다시 연결한다: 연결까지 실패하면 닿지 못함, 연결되면 조회 답을 말한다.
func test_disconnected_then_unreached_or_answer() -> void:
	var p := _ready_panel()
	p[1]._on_disconnected()
	_tap(p[3], PurchasePanel.RESTORE)
	assert_int(p[2].started).is_equal(1)
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	p[1]._on_connect_error(3, "Billing service unavailable on device.")
	assert_str(p[3].status_line()).is_equal(PurchaseService.UNREACHED)  # Play의 영어 글을 내지 않는다
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_connected()
	p[1]._on_details({"response_code": 4})  # 상품은 못 받아도 구매 조회의 답을 말한다
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	p[1]._on_query({"response_code": 0, "purchases": []})
	assert_str(p[3].status_line()).is_equal(PurchaseService.NOT_FOUND)


func test_no_answer_ends_with_unreached_and_late_answer_still_opens() -> void:
	var p := _ready_panel()
	_tap(p[3], PurchasePanel.RESTORE)
	assert_float(p[0]._restore_timer.time_left).is_greater(1.0)
	p[0]._restore_timer.timeout.emit()
	assert_str(p[3].status_line()).is_equal(PurchaseService.UNREACHED)
	p[1]._on_query(_bought())  # 늦은 답
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_str(p[3].status_line()).is_equal("전체판이 열려 있습니다")


## 사기 실패의 까닭은 우리 창으로 돌아온 뒤 다시 조회·연결해도 남는다.
func test_buy_failure_stays_after_coming_back() -> void:
	for code: int in [5, 3, 4]:  # Play "이 버전의 앱에서는 결제를 쓸 수 없습니다" 등
		var p := _ready_panel()
		_tap(p[3], PurchasePanel.BUY)
		p[1]._on_update({"response_code": code})
		p[0].on_resumed()
		p[1]._on_query({"response_code": 0, "purchases": []})
		assert_str(p[3].status_line()).contains("지금은 살 수 없습니다")
		p[1]._on_disconnected()
		p[0].reconnect()
		assert_str(p[3].status_line()).contains("지금은 살 수 없습니다")


func test_buy_window_closed_without_an_answer() -> void:
	var p := _ready_panel()
	_tap(p[3], PurchasePanel.BUY)
	p[0].on_resumed()
	p[1]._on_query({"response_code": 0, "purchases": []})
	assert_str(p[3].status_line()).is_equal(PurchaseService.NOT_DONE)
	assert_int(p[0].status).is_equal(PurchaseService.Status.READY)
	p[1]._on_update({"response_code": 1})  # 취소 알림이 늦게 옴
	assert_str(p[3].status_line()).is_equal("구매를 취소했습니다")
	_tap(p[3], PurchasePanel.BUY)
	p[1]._on_update(_bought())
	assert_str(p[3].status_line()).is_equal("전체판이 열려 있습니다")


func test_buy_refused_at_once() -> void:
	var p := _ready_panel()
	p[2].buy_reply = {"response_code": 12}
	_tap(p[3], PurchasePanel.BUY)
	assert_str(p[3].status_line()).is_equal(PurchaseService.UNREACHED)


func test_reopening_the_panel_clears_the_old_result() -> void:
	var p := _ready_panel()
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_query({"response_code": 0, "purchases": []})
	p[3].close()
	p[3].open("시험")
	assert_str(p[3].status_line()).is_empty()


func test_english_and_width() -> void:
	var texts: Array[String] = [PurchaseService.FINDING, PurchaseService.FOUND, PurchaseService.NOT_FOUND, PurchaseService.UNREACHED,
		PurchaseService.PENDING, PurchaseService.NOT_DONE, PlayPurchaseBackend.fail_text(5, "")]
	var p := _ready_panel()
	var w: float = p[3].panel_rect().size.x - 32.0
	for lang: String in [Loc.KO, "en"]:
		Loc.apply(lang)
		for t in texts:
			p[0].notice = t
			var s: String = p[3].status_line()
			if lang == "en":
				assert_object(RegEx.create_from_string("[가-힣]").search(s)).override_failure_message(s).is_null()
			assert_float(UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, p[3].status_px(w)).x).override_failure_message(s).is_less_equal(w)


# --- 상품(값) 조회와 구매 조회는 따로 · '없다'고 잘못 말하지 않는다 (12-24 검토) ---

func _none() -> Dictionary:
	return {"response_code": 0, "purchases": []}


## 값을 못 받은 상태에서 복원: 구매 조회만 하나 나가고, 그 답을 곧바로 말한다. 값이 없는 채여도.
func test_details_failure_does_not_touch_restore() -> void:
	for bad: Dictionary in [{"response_code": 4}, {"response_code": 0, "product_details": []},
			{"response_code": 0, "product_details": [{"product_id": PRODUCT}]}]:
		var p := _ready_panel()
		p[1]._on_details(bad)
		assert_int(p[0].status).is_equal(PurchaseService.Status.UNAVAILABLE)
		assert_str(p[0].price_text).is_empty()
		_tap(p[3], PurchasePanel.RESTORE)
		assert_int(p[2].queried).is_equal(1)
		p[1]._on_details(bad)  # 기다리는 중에 또 실패해도
		assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
		p[1]._on_query(_bought())
		assert_str(p[3].status_line()).is_equal(PurchaseService.FOUND)
		assert_bool(GameSettings.full_unlocked).is_true()
		GameSettings.full_unlocked = false
		PurchaseStore.source = ""


## 값의 답이 아예 안 와도 구매 조회의 답으로 끝난다.
func test_missing_details_answer_does_not_delay_restore() -> void:
	var p := _ready_panel()
	p[1]._on_disconnected()
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_connected()
	assert_int(p[2].queried).is_equal(1)
	p[1]._on_query(_bought())  # 상품 조회는 답 없음
	assert_str(p[3].status_line()).is_equal(PurchaseService.FOUND)


## 누르기 전에 나간 옛 조회의 '없음'은 믿지 않고 다시 묻는다: 그사이 산 사람에게 없다고 하지 않게.
func test_old_none_is_not_taken_as_the_answer() -> void:
	var p := _ready_panel()
	p[0].on_resumed()  # 옛 조회 하나가 날고 있다
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_query(_none())  # 옛 답
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	p[1]._on_query(_bought())  # '없음' 바로 뒤의 '가짐'은 환불 전 옛 답일 수 있어 한 번 더 확인한다 (PurchaseLedger 담장)
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	p[1]._on_query(_bought())
	assert_str(p[3].status_line()).is_equal(PurchaseService.FOUND)


## 옛 조회의 실패도 마찬가지, 그리고 실패가 섞이면 '없음'을 서둘러 말하지 않는다.
func test_old_error_and_mixed_answers() -> void:
	var p := _ready_panel()
	p[0].on_resumed()
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_query({"response_code": 12})
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	p[1]._on_query(_none())  # 이것이 옛 답일 수 있다
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	p[1]._on_query(_none())
	assert_str(p[3].status_line()).is_equal(PurchaseService.NOT_FOUND)


## 잃은 옛 답이 있어도 진짜 '없음'은 한 번 더 묻고 끝난다 (시간 끝까지 기다리지 않는다).
func test_lost_old_answer_still_ends() -> void:
	var p := _ready_panel()
	p[0].on_resumed()  # 이 답은 끝내 안 온다
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_query(_none())
	p[1]._on_query(_none())
	assert_str(p[3].status_line()).is_equal(PurchaseService.NOT_FOUND)
	assert_int(p[2].queried).is_equal(3)  # 옛것 · 누른 것 · 한 번 더


## '없다'가 아니라 '모른다'인 답: 오류·모양 틀림·모르는 상태·찾는 상품을 모름 → 닿지 못함.
func test_unclear_answers_never_say_not_found() -> void:
	var item := {"product_ids": [PRODUCT], "purchase_state": 0, "purchase_token": "tok"}
	for r: Dictionary in [{}, {"response_code": -1, "purchases": []}, {"response_code": 2}, {"response_code": 0},
			{"response_code": 0, "purchases": ["x"]}, {"response_code": 0, "purchases": [{"purchase_state": 1}]},
			{"response_code": 0, "purchases": [item]}, {"response_code": 0, "purchases": [{"product_ids": [PRODUCT], "purchase_state": 1}]}]:
		var p := _ready_panel()
		_tap(p[3], PurchasePanel.RESTORE)
		p[1]._on_query(r)
		assert_str(p[3].status_line()).override_failure_message(str(r)).is_equal(PurchaseService.UNREACHED)
	var q := _ready_panel()
	q[1].ledger.product = ""
	_tap(q[3], PurchasePanel.RESTORE)
	q[1]._on_query(_bought())
	assert_str(q[3].status_line()).is_equal(PurchaseService.UNREACHED)


## 산 것을 알고 있는데 바로 앞 조회의 '없음'이 늦게 옴: 다시 물어 되찾음.
func test_stale_none_after_buying_during_restore() -> void:
	var p := _ready_panel()
	_tap(p[3], PurchasePanel.RESTORE)
	p[1]._on_update(_bought())  # 기다리는 중 결제가 끝남
	p[1]._on_query(_none())  # 결제 전에 보낸 조회의 답
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_str(p[3].status_line()).is_equal(PurchaseService.FINDING)
	p[1]._on_query(_bought())
	assert_str(p[3].status_line()).is_equal(PurchaseService.FOUND)


## 시험 구매 창은 시험 기록만 본다: '이 계정에는 없다'고 하지 않는다.
func test_trial_window_does_not_speak_for_the_account() -> void:
	var t: TrialPurchaseService = auto_free(TrialPurchaseService.new())
	add_child(t)
	t.start()
	PurchaseLockTest.set_bought(false)
	t.restore()
	assert_str(t.notice).is_equal("시험 기록에는 산 것이 없습니다")
