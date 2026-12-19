extends GdUnitTestSuite
## 외부 검토 12-19 (출시 전 결제): 상품 조회가 비면 살 수 없음·다시 조회, 확인(acknowledge) 실패 다시 하기·토큰 보존,
## 앞으로 돌아오면 다시 조회, 이미 가짐·보류 중엔 다시 사지 않음, 통신 오류는 소유를 바꾸지 않음.

const PRODUCT := "full_unlock"

var _old: Array


class StubClient extends Node:
	var acked: Array = []
	var queried: int = 0
	var started: int = 0
	var details: int = 0
	var bought_ids: Array = []

	func acknowledge_purchase(token: String) -> void:
		acked.append(token)

	func query_purchases(_type: int, _subs: bool = false) -> void:
		queried += 1

	func query_product_details(_ids: PackedStringArray, _type: int) -> void:
		details += 1

	func start_connection() -> void:
		started += 1

	func purchase(id: String) -> Dictionary:
		bought_ids.append(id)
		return {"response_code": 0}


## 서비스 시험용: 부른 것만 센다.
class CountingBackend extends PurchaseBackend:
	var buys := 0
	var restores := 0
	var starts := 0

	func start(_id: String) -> void:
		starts += 1
		connected.emit("₩4,900")

	func buy() -> void:
		buys += 1

	func restore() -> void:
		restores += 1


func before_test() -> void:
	_old = [GameSettings.full_unlocked, GameSettings.settings_path, PurchaseStore.source, PurchaseStore.unacked]
	GameSettings.settings_path = GameSettings.test_path()
	SafeConfig.remove_all(GameSettings.settings_path)
	SafeConfig.remove_all(PurchaseStore.path(GameSettings.settings_path))
	GameSettings.full_unlocked = false
	PurchaseStore.source = ""
	PurchaseStore.unacked = PackedStringArray()
	FullUnlock.rules_override = _rules()


func after_test() -> void:
	SafeConfig.remove_all(GameSettings.settings_path)
	SafeConfig.remove_all(PurchaseStore.path(GameSettings.settings_path))
	GameSettings.full_unlocked = _old[0]
	GameSettings.settings_path = _old[1]
	PurchaseStore.source = _old[2]
	PurchaseStore.unacked = _old[3]
	FullUnlock.rules_override = null


func _rules() -> FullUnlockRules:
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = true
	return r


func _play() -> Array:  # [backend, stub, events, scheduled]
	var b := PlayPurchaseBackend.new()
	var stub: StubClient = auto_free(StubClient.new())
	b._client = stub
	b._product = PRODUCT
	b._connected = true
	var scheduled: Array = []
	b.schedule = func(delay: float, cb: Callable) -> void: scheduled.append([delay, cb])
	var ev := {"connected": [], "failed_conn": [], "bought": 0, "failed": [], "owned": [], "pending": [], "unacked": []}
	b.connected.connect(func(p: String) -> void: ev["connected"].append(p))
	b.connect_failed.connect(func(m: String) -> void: ev["failed_conn"].append(m))
	b.bought.connect(func() -> void: ev["bought"] += 1)
	b.buy_failed.connect(func(m: String) -> void: ev["failed"].append(m))
	b.ownership.connect(func(o: bool) -> void: ev["owned"].append(o))
	b.pending.connect(func(o: bool) -> void: ev["pending"].append(o))
	b.unacked_changed.connect(func(t: PackedStringArray) -> void: ev["unacked"].append(t))
	return [b, stub, ev, scheduled]


## 조회를 보내고 그 답을 받는다 (하나뿐인 조회의 답이라 믿는다).
func _answer(b: PlayPurchaseBackend, r: Dictionary) -> void:
	b.restore()
	b._on_purchases(r, true)


func _purchase(state: int, acked: bool = false, tok: String = "tok") -> Dictionary:
	return {"product_ids": [PRODUCT], "purchase_state": state, "is_acknowledged": acked, "purchase_token": tok}


# --- 상품 조회 ---

func test_empty_or_foreign_product_list_is_not_a_connection() -> void:
	var p := _play()
	p[0]._on_details({"response_code": 0, "product_details": []})
	p[0]._on_details({"response_code": 0, "product_details": [{"product_id": "other", "formatted_price": "₩1"}]})
	p[0]._on_details({"response_code": 0, "product_details": [{"product_id": PRODUCT}]})  # 가격 없음
	p[0]._on_details({"response_code": 2})  # SERVICE_UNAVAILABLE
	assert_array(p[2]["connected"]).is_empty()
	assert_int(p[2]["failed_conn"].size()).is_equal(4)


func test_product_with_price_connects() -> void:
	var p := _play()
	p[0]._on_details({"response_code": 0, "product_details": [
		{"product_id": PRODUCT, "one_time_purchase_offer_details": {"formatted_price": "₩4,900"}}]})
	assert_array(p[2]["connected"]).contains_exactly(["₩4,900"])


func test_service_disables_buying_and_retries_when_product_lookup_fails() -> void:
	var b := CountingBackend.new()
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = b
	add_child(svc)
	svc.start()
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	b.connect_failed.emit("상품을 찾지 못했습니다")
	assert_int(svc.status).is_equal(PurchaseService.Status.UNAVAILABLE)
	assert_str(svc.price_text).is_empty()
	assert_str(svc.message).is_equal("상품을 찾지 못했습니다")  # 안내 글
	svc.buy()  # 사기 단추: 사지 않고 다시 연결
	assert_int(b.buys).is_equal(0)
	assert_int(b.starts).is_equal(2)
	assert_bool(svc._retry_timer != null).is_true()  # 첫 실패 때 다시 조회를 걸어 둠
	assert_float(PurchaseService.retry_delay(0)).is_less(PurchaseService.retry_delay(3))
	assert_float(PurchaseService.retry_delay(99)).is_equal(PurchaseService.retry_delay(3))


# --- 확인 (acknowledge) ---

func test_ack_failure_retries_then_keeps_the_token() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)
	assert_int(p[2]["bought"]).is_equal(1)
	assert_array(p[1].acked).contains_exactly(["tok"])
	for i in PlayPurchaseBackend.ACK_RETRY_DELAYS.size():
		p[0]._on_ack({"response_code": 6, "purchase_token": "tok"})
		assert_int(p[3].size()).is_equal(i + 1)
		(p[3][i][1] as Callable).call()  # 기다린 뒤 다시 확인
	p[0]._on_ack({"response_code": 6, "purchase_token": "tok"})  # 다 씀: 더 걸지 않는다
	assert_int(p[3].size()).is_equal(PlayPurchaseBackend.ACK_RETRY_DELAYS.size())
	assert_array(p[1].acked).has_size(PlayPurchaseBackend.ACK_RETRY_DELAYS.size() + 1)
	assert_array(Array(p[0].unacked_tokens())).contains_exactly(["tok"])  # 남겨 둔다 (다음 조회에서 다시)
	p[0]._on_ack({"response_code": 0, "purchase_token": "tok"})
	assert_array(Array(p[0].unacked_tokens())).is_empty()


func test_remembered_token_is_acked_on_next_query_and_old_ones_dropped() -> void:
	var p := _play()
	p[0].remember_unacked(PackedStringArray(["tok", "gone"]))
	_answer(p[0], {"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]})
	assert_array(p[1].acked).contains_exactly(["tok"])
	assert_array(Array(p[0].unacked_tokens())).contains_exactly(["tok"])  # 조회에 없던 'gone'은 지움
	assert_array(p[2]["owned"]).contains_exactly([true])


func test_service_saves_unacked_tokens_with_the_purchase() -> void:
	var p := _play()
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = p[0]
	svc._hook()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_str(PurchaseStore.source).is_equal(PurchaseStore.SOURCE_PLAY)
	assert_array(Array(PurchaseStore.unacked)).contains_exactly(["tok"])
	PurchaseStore.unacked = PackedStringArray()
	GameSettings.full_unlocked = false
	GameSettings.load_settings()  # 앱을 다시 켠 것처럼
	assert_bool(GameSettings.full_unlocked).is_true()
	assert_array(Array(PurchaseStore.unacked)).contains_exactly(["tok"])


# --- 다시 조회·중복 구매·보류·통신 오류 ---

func test_resume_queries_again() -> void:
	var b := CountingBackend.new()
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = b
	add_child(svc)
	svc.start()
	svc._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_int(b.restores).is_equal(1)
	b.connect_failed.emit("연결이 끊겼습니다")
	svc.on_resumed()  # 끊겨 있었으면 다시 연결
	assert_int(b.starts).is_equal(2)


func test_restore_reconnects_when_disconnected() -> void:
	var p := _play()
	p[0]._connected = false
	p[0].restore()
	assert_int(p[1].started).is_equal(1)
	assert_int(p[1].queried).is_equal(0)
	p[0]._on_connected()  # 연결되면 상품·구매를 다시 조회
	assert_int(p[1].details).is_equal(1)
	assert_int(p[1].queried).is_equal(1)


func test_no_second_purchase_when_owned_or_pending() -> void:
	var b := CountingBackend.new()
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = b
	add_child(svc)
	svc.start()
	GameSettings.full_unlocked = true
	svc.buy()
	assert_int(b.buys).is_equal(0)
	GameSettings.full_unlocked = false
	b.pending.emit(true)
	svc.buy()
	assert_int(b.buys).is_equal(0)
	assert_str(svc.message).contains("대기")
	b.pending.emit(false)
	svc.buy()
	assert_int(b.buys).is_equal(1)


func test_pending_finishes_later_through_query() -> void:
	var p := _play()
	_answer(p[0], {"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PENDING)]})
	assert_array(p[2]["pending"]).contains_exactly([true])
	assert_array(p[2]["owned"]).contains_exactly([false])
	_answer(p[0], {"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]})  # 앱을 다시 켜 조회
	assert_array(p[2]["pending"]).contains_exactly([true, false])
	assert_array(p[2]["owned"]).contains_exactly([false, true])
	assert_array(p[1].acked).contains_exactly(["tok"])


func test_late_query_answer_does_not_undo_a_new_purchase() -> void:
	var p := _play()
	p[0].restore()  # 연결 때 보낸 조회 (답이 늦음)
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)  # 그사이 삼
	p[0]._on_purchases({"response_code": 0, "purchases": []}, true)  # 산 것 전의 늦은 답
	assert_array(p[2]["owned"]).is_empty()  # 소유를 되돌리지 않는다
	assert_array(Array(p[0].unacked_tokens())).contains_exactly(["tok"])
	assert_int(p[1].queried).is_equal(2)  # 버린 답 대신 다시 물었다
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED, true)]}, true)  # 새 조회의 답
	assert_array(p[2]["owned"]).contains_exactly([true])


func test_refund_in_the_same_session_is_recognised() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)  # 삼
	_answer(p[0], {"response_code": 0, "purchases": []})  # 산 뒤에 보낸 조회가 "없음" = 환불
	assert_array(p[2]["owned"]).contains_exactly([false])


func test_only_one_query_in_flight_and_overlapping_requests_requery() -> void:
	var p := _play()
	p[0].restore()
	p[0].restore()  # 답 전에 또 바람: 보내지 않고 표시만
	assert_int(p[1].queried).is_equal(1)
	p[0]._on_purchases({"response_code": 0, "purchases": []}, true)  # 첫 답은 버리고 다시 묻는다
	assert_array(p[2]["owned"]).is_empty()
	assert_int(p[1].queried).is_equal(2)
	p[0]._on_purchases({"response_code": 0, "purchases": []}, true)
	assert_array(p[2]["owned"]).contains_exactly([false])


func test_out_of_order_old_answer_does_not_undo_a_purchase_or_revive_a_token() -> void:
	var p := _play()
	p[0].restore()  # 조회 A (산 것 전)
	(p[3][0][1] as Callable).call()  # A의 답이 늦음 → 조회 B를 더 보냄
	assert_int(p[1].queried).is_equal(2)
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)  # 삼
	p[0]._on_ack({"response_code": 0, "purchase_token": "tok"})  # 확인 성공
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED, true)]}, true)  # B가 먼저 옴
	p[0]._on_purchases({"response_code": 0, "purchases": []}, true)  # A가 나중에 옴 (옛 상태)
	assert_array(p[2]["owned"]).is_empty()  # 둘 다 산 것 전에 보낸 조회: 믿지 않는다
	assert_int(p[1].queried).is_equal(3)  # 다시 물었다
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, true)  # 확인 전 모습의 답
	assert_array(p[2]["owned"]).contains_exactly([true])
	assert_array(Array(p[0].unacked_tokens())).is_empty()  # 확인된 토큰을 되살리지 않는다
	assert_array(p[1].acked).has_size(1)


func test_reconnect_drops_answers_of_the_old_connection() -> void:
	var p := _play()
	p[0].restore()
	p[0]._on_disconnected()
	p[0]._on_connected()  # 새 연결: 다시 조회
	p[0]._on_purchases({"response_code": 0, "purchases": []}, true)  # 이 답이 새 조회의 답
	assert_array(p[2]["owned"]).contains_exactly([false])


func test_retry_does_not_revive_a_resolved_token() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)
	p[0]._on_ack({"response_code": 6, "purchase_token": "tok"})  # 실패 → 다시 하기 걸림
	p[0].restore()
	_answer(p[0], {"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED, true)]})  # 그사이 확인됨
	(p[3][0][1] as Callable).call()
	assert_array(Array(p[0].unacked_tokens())).is_empty()
	assert_array(p[1].acked).has_size(1)


func test_resume_while_buying_still_queries() -> void:
	var b := CountingBackend.new()
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = b
	add_child(svc)
	svc.start()
	svc.buy()
	assert_int(svc.status).is_equal(PurchaseService.Status.BUYING)
	svc.on_resumed()  # 구매 창이 답 없이 닫힘
	assert_int(b.restores).is_equal(1)
	b.ownership.emit(false)
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)


func test_network_error_does_not_change_ownership() -> void:
	var p := _play()
	_answer(p[0], {"response_code": 12})  # NETWORK_ERROR
	_answer(p[0], {"response_code": -1})  # SERVICE_DISCONNECTED
	assert_array(p[2]["owned"]).is_empty()  # 안 가진 것으로 보지 않는다
	assert_int(p[2]["failed"].size()).is_equal(2)
	GameSettings.full_unlocked = true
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = p[0]
	svc._hook()
	_answer(p[0], {"response_code": 12})
	assert_bool(GameSettings.full_unlocked).is_true()
	_answer(p[0], {"response_code": 0, "purchases": []})  # 실제로 안 가짐 (환불)
	assert_bool(GameSettings.full_unlocked).is_false()
