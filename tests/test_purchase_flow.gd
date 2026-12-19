extends GdUnitTestSuite
## 결제 시험판 (메인 12-08): Play 결제 흐름 — 산 즉시 열림·다시 켜면 복원·취소·실패·대기·이미 삼, 그리고 잠금이 꺼져 있어도
## query_on_start면 시작 때 연결. Play 응답 해석은 PlayPurchaseBackend에 가짜 BillingClient를 끼워 본다.

const PRODUCT := "full_unlock"

var _old_owned: bool
var _old_fake: bool
var _old_path: String
var _old_shared: PurchaseService


## Play 플러그인 BillingClient 대신: 부른 것만 적어 둔다.
class StubClient extends RefCounted:
	var acked: Array = []
	var queried: int = 0
	var bought_ids: Array = []
	var buy_reply: Dictionary = {"response_code": 0}

	func acknowledge_purchase(token: String) -> void:
		acked.append(token)

	func query_purchases(_type: int, _subs: bool = false) -> void:
		queried += 1

	func purchase(id: String) -> Dictionary:
		bought_ids.append(id)
		return buy_reply


## 서비스 흐름용 창구: 서버에 산 기록이 있는지(owned_on_server)와 사기 결과(mode)를 정한다.
class ScriptedBackend extends PurchaseBackend:
	var owned_on_server := false
	var mode := "ok"  # ok · cancel · fail · pending · owned

	func start(_id: String) -> void:
		connected.emit("₩4,900")
		ownership.emit(owned_on_server)

	func buy() -> void:
		match mode:
			"ok":
				owned_on_server = true
				bought.emit()
			"cancel":
				buy_failed.emit("구매를 취소했습니다")
			"fail":
				buy_failed.emit("구매하지 못했습니다")
			"pending":
				buy_failed.emit("결제 대기 중입니다. 끝나면 구매 복원을 눌러 주세요")
			"owned":
				owned_on_server = true
				ownership.emit(true)

	func restore() -> void:
		ownership.emit(owned_on_server)


func before_test() -> void:
	_old_owned = GameSettings.full_unlocked
	_old_fake = GameSettings.fake_store
	_old_path = GameSettings.settings_path
	_old_shared = PurchaseService._shared
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.full_unlocked = false
	GameSettings.fake_store = false


func after_test() -> void:
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.settings_path = _old_path
	GameSettings.full_unlocked = _old_owned
	GameSettings.fake_store = _old_fake
	PurchaseService._shared = _old_shared
	FullUnlock.rules_override = null


func _rules(enabled: bool, query: bool) -> FullUnlockRules:
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = enabled
	r.query_on_start = query
	return r


func _service(b: PurchaseBackend) -> PurchaseService:
	var svc: PurchaseService = auto_free(PurchaseService.new())
	svc.backend = b
	add_child(svc)
	svc.start()
	return svc


func _play() -> Array:  # [backend, stub, events]
	var b := PlayPurchaseBackend.new()
	var stub := StubClient.new()
	b._client = stub
	b._product = PRODUCT
	b._connected = true
	var ev := {"bought": 0, "failed": [], "owned": []}
	b.bought.connect(func() -> void: ev["bought"] += 1)
	b.buy_failed.connect(func(m: String) -> void: ev["failed"].append(m))
	b.ownership.connect(func(o: bool) -> void: ev["owned"].append(o))
	return [b, stub, ev]


## 조회를 보내고 그 답을 받는다 (하나뿐인 조회의 답이라 믿는다).
func _answer(b: PlayPurchaseBackend, r: Dictionary) -> void:
	b.restore()
	b._on_purchases(r, true)


func _purchase(state: int, acked: bool = false) -> Dictionary:
	return {"product_ids": [PRODUCT], "purchase_state": state, "is_acknowledged": acked, "purchase_token": "tok"}


# --- Play 응답 해석 ---

func test_play_bought_is_acknowledged_and_reported() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)
	assert_int(p[2]["bought"]).is_equal(1)
	assert_array(p[1].acked).contains_exactly(["tok"])
	assert_array(p[2]["failed"]).is_empty()


func test_play_pending_is_not_owned_and_says_wait() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(2)]}, false)  # PurchaseState.PENDING
	assert_int(p[2]["bought"]).is_equal(0)
	assert_array(p[1].acked).is_empty()
	assert_str(p[2]["failed"][0]).contains("대기")
	_answer(p[0], {"response_code": 0, "purchases": [_purchase(2)]})  # 대기 중인 것은 조회해도 소유 아님
	assert_array(p[2]["owned"]).contains_exactly([false])


func test_play_user_cancel_says_canceled() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": PlayPurchaseBackend.USER_CANCELED}, false)
	assert_array(p[2]["failed"]).contains_exactly(["구매를 취소했습니다"])
	assert_int(p[2]["bought"]).is_equal(0)


func test_play_other_errors_say_failed() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": 6}, false)  # ERROR
	assert_array(p[2]["failed"]).contains_exactly(["구매하지 못했습니다"])


func test_play_already_owned_queries_instead_of_failing() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": PlayPurchaseBackend.ALREADY_OWNED}, false)
	assert_int(p[1].queried).is_equal(1)
	assert_array(p[2]["failed"]).is_empty()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED, true)]}, true)  # 그 조회의 답
	p[1].buy_reply = {"response_code": PlayPurchaseBackend.ALREADY_OWNED}  # 사기 창을 열 때 바로 '이미 삼'이 와도 조회
	p[0].buy()
	assert_int(p[1].queried).is_equal(2)


func test_play_query_reports_ownership_both_ways() -> void:
	var p := _play()
	_answer(p[0], {"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED, true)]})
	_answer(p[0], {"response_code": 0, "purchases": []})
	assert_array(p[2]["owned"]).contains_exactly([true, false])
	assert_array(p[1].acked).is_empty()  # 이미 확인된 구매는 다시 확인하지 않는다


func test_play_pending_then_purchased_unlocks_and_acknowledges() -> void:
	var p := _play()
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(2)]}, false)  # 대기
	p[0]._on_purchases({"response_code": 0, "purchases": [_purchase(PlayPurchaseBackend.PURCHASED)]}, false)  # 나중에 끝남
	assert_int(p[2]["bought"]).is_equal(1)
	assert_array(p[1].acked).contains_exactly(["tok"])


# --- 서비스 흐름 ---

func test_buy_unlocks_now_and_survives_restart() -> void:
	FullUnlock.rules_override = _rules(true, false)
	var svc := _service(ScriptedBackend.new())
	assert_bool(FullUnlock.owned()).is_false()
	svc.buy()
	assert_bool(FullUnlock.owned()).is_true()
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	GameSettings.full_unlocked = false  # 앱을 다시 켠 것처럼: 저장 파일에서 읽는다
	GameSettings.load_settings()
	assert_bool(FullUnlock.owned()).is_true()


func test_restart_restores_from_play_when_the_save_lost_it() -> void:
	FullUnlock.rules_override = _rules(true, false)
	var b := ScriptedBackend.new()
	b.owned_on_server = true
	_service(b)
	assert_bool(FullUnlock.owned()).is_true()


func test_cancel_and_fail_keep_it_locked_and_buyable_again() -> void:
	FullUnlock.rules_override = _rules(true, false)
	for mode in ["cancel", "fail"]:
		var b := ScriptedBackend.new()
		b.mode = mode
		var svc := _service(b)
		svc.buy()
		assert_bool(FullUnlock.owned()).override_failure_message(mode).is_false()
		assert_int(svc.status).override_failure_message(mode).is_equal(PurchaseService.Status.READY)
		assert_str(svc.message).override_failure_message(mode).is_not_empty()


func test_pending_then_completed_unlocks() -> void:
	FullUnlock.rules_override = _rules(true, false)
	var b := ScriptedBackend.new()
	b.mode = "pending"
	var svc := _service(b)
	svc.buy()
	assert_bool(FullUnlock.owned()).is_false()
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)
	b.bought.emit()  # 나중에 결제가 끝나 Play가 구매 갱신을 보냄
	assert_bool(FullUnlock.owned()).is_true()


func test_already_owned_while_buying_unlocks_and_frees_the_button() -> void:
	FullUnlock.rules_override = _rules(true, false)
	var b := ScriptedBackend.new()
	b.mode = "owned"
	var svc := _service(b)
	svc.buy()
	assert_bool(FullUnlock.owned()).is_true()
	assert_int(svc.status).is_equal(PurchaseService.Status.READY)


func test_query_on_start_connects_even_with_locks_off() -> void:
	FullUnlock.rules_override = _rules(false, true)
	PurchaseService._shared = null
	var svc := PurchaseService.shared(get_tree())
	await get_tree().process_frame
	await get_tree().process_frame
	var st := svc.status
	svc.queue_free()  # 단언 전에 치워 실패해도 다음 스위트에 남지 않게
	assert_int(st).is_equal(PurchaseService.Status.READY)  # 기기·플러그인 없는 시험이라 가짜 창구로 연결


func test_no_query_when_locks_off_and_flag_off() -> void:
	FullUnlock.rules_override = _rules(false, false)
	PurchaseService._shared = null
	var svc := PurchaseService.shared(get_tree())
	await get_tree().process_frame
	await get_tree().process_frame
	var st := svc.status
	svc.queue_free()
	assert_int(st).is_equal(PurchaseService.Status.IDLE)


func test_shipped_rules_keep_query_off() -> void:
	var r := load(FullUnlock.RULES_PATH) as FullUnlockRules
	assert_bool(r.query_on_start).is_false()  # 출시 기본은 끔 (결제 시험판 가지 release/*-billingtest에서만 켬)
