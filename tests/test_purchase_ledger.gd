extends GdUnitTestSuite
## PurchaseLedger (구매 상태 판정, 설계 purchase_design_20-17.md 2·3절): 전이표, 순서 바뀐 답·잃은 답·옛 연결의 답,
## 모양이 틀린 답, 확인 다시 하기. 플러그인 없이 답 사전만 넣는다.

const PRODUCT := "full_unlock"


func _p(state: int, acked: bool = false, tok: String = "tok") -> Dictionary:
	return {"product_ids": [PRODUCT], "purchase_state": state, "is_acknowledged": acked, "purchase_token": tok}


func _ans(list: Array) -> Dictionary:
	return {"response_code": 0, "purchases": list}


func _owned_ans(acked: bool = true) -> Dictionary:
	return _ans([_p(PurchaseLedger.PURCHASED, acked)])


func _q(l: PurchaseLedger, r: Dictionary) -> Dictionary:  # 조회 하나 보내고 그 답
	l.query_sent()
	return l.on_query(r)


# --- 전이표 ---

func test_query_answers_follow_the_table() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)
	assert_bool(_q(l, _ans([]))["owned"]).is_false()  # N → N
	assert_bool(_q(l, _ans([_p(PurchaseLedger.PENDING)]))["owned"]).is_false()  # N → P
	assert_bool(l.waiting).is_true()
	var r := _q(l, _owned_ans(false))  # P → U
	assert_bool(r["owned"]).is_true()
	assert_bool(l.waiting).is_false()
	assert_array(r["ack"]).contains_exactly(["tok"])
	l.ack_sent("tok")
	l.on_ack({"response_code": 0, "purchase_token": "tok"})  # U → O
	assert_array(Array(l.tokens())).is_empty()
	assert_bool(_q(l, _ans([]))["owned"]).is_false()  # O → R → N (환불)


func test_pending_update_while_owned_does_not_set_waiting() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	assert_str(l.on_update(_ans([_p(PurchaseLedger.PENDING)]))["kind"]).is_equal("pending")
	assert_bool(l.waiting).is_false()


func test_owned_answer_with_acked_token_in_this_run_is_not_reacked() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	l.ack_sent("tok")
	l.on_ack({"response_code": 0, "purchase_token": "tok"})
	assert_array(_q(l, _owned_ans(false))["ack"]).is_empty()  # 확인 전 모습의 늦은 답


# --- 순서 바뀐 답 ---

func test_old_answer_after_a_purchase_is_ignored_and_requeried() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)
	l.query_sent()  # A (산 것 전)
	assert_str(l.on_update(_owned_ans(false))["kind"]).is_equal("bought")
	l.query_sent()  # B (산 뒤)
	assert_bool(l.on_query(_owned_ans(false))["owned"]).is_true()  # B 먼저
	var a := l.on_query(_ans([]))  # A 나중 (옛 상태)
	assert_str(a["kind"]).is_equal("stale")
	assert_bool(a["requery"]).is_true()
	assert_bool(l.owned).is_true()


func test_old_answer_arriving_first_is_ignored_too() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)
	l.query_sent()  # A
	l.on_update(_owned_ans(false))
	l.query_sent()  # B
	assert_str(l.on_query(_ans([]))["kind"]).is_equal("stale")  # A 먼저
	assert_bool(l.on_query(_owned_ans())["owned"]).is_true()  # B


func test_refund_in_the_same_run_closes_within_fence_plus_one_queries() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)
	for i in 5:
		l.query_sent()  # 답이 영영 안 오는 조회 다섯 (잃음)
	l.on_update(_owned_ans())
	var tries := 0
	while l.owned and tries < 10:
		tries += 1
		_q(l, _ans([]))  # 환불 뒤 조회
	assert_bool(l.owned).is_false()
	assert_int(tries).is_equal(5 + 1)  # 잃은 답 수 + 1 (버릴 때마다 다시 묻는다)


func test_lost_answers_do_not_block_consistent_answers() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	for i in 4:
		l.query_sent()  # 잃음
	l.remember_unacked(PackedStringArray(["tok"]))
	var r := _q(l, _owned_ans(false))
	assert_str(r["kind"]).is_equal("ok")
	assert_array(r["ack"]).contains_exactly(["tok"])


func test_answers_of_an_old_connection_are_still_counted() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)
	l.query_sent()  # 옛 연결 A
	l.on_update(_owned_ans())  # 삼
	l.query_sent()  # 새 연결 B (끊겼다 이어짐: 수를 되돌리지 않는다)
	assert_str(l.on_query(_ans([]))["kind"]).is_equal("stale")  # A가 먼저 와도
	assert_bool(l.on_query(_owned_ans())["owned"]).is_true()


func test_old_positive_after_refund_does_not_reopen() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	l.query_sent()  # A (환불 전)
	l.query_sent()  # B (환불 뒤)
	assert_bool(l.on_query(_ans([]))["owned"]).is_false()  # B 먼저: 닫음
	assert_str(l.on_query(_owned_ans())["kind"]).is_equal("stale")  # A 나중: 다시 열지 않음
	assert_bool(l.owned).is_false()


# --- 모양이 틀린 답 ---

func test_malformed_ok_answers_change_nothing() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	l.remember_unacked(PackedStringArray(["tok"]))
	for r in [{"response_code": 0}, {"response_code": 0, "purchases": "x"}, _ans([{"product_ids": "x"}]),
			_ans([_p(0)]), _ans([_p(PurchaseLedger.PURCHASED, true, "")]), {"response_code": 12}]:
		assert_str(_q(l, r)["kind"]).is_equal("error")
	assert_bool(l.owned).is_true()
	assert_array(Array(l.tokens())).contains_exactly(["tok"])


func test_other_products_are_ignored() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)
	var other := {"product_ids": ["other"], "purchase_state": 1, "is_acknowledged": true, "purchase_token": "x"}
	assert_bool(_q(l, _ans([other]))["owned"]).is_false()


# --- 확인 ---

func test_ack_retry_covers_lost_and_failed_answers_and_keeps_going() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	var waits: Array = []
	for i in 7:
		waits.append(l.ack_sent("tok"))
		assert_bool(l.ack_due("tok", i + 1)).is_true()  # 답 없음·실패: 때가 되면 다시
	assert_float(waits[0]).is_equal(PurchaseLedger.ACK_DELAYS[0])
	assert_float(waits[6]).is_equal(PurchaseLedger.ACK_DELAYS[-1])  # 끝 값으로 계속
	assert_bool(l.ack_due("tok", 3)).is_false()  # 옛 시도의 타이머는 아무것도 안 함
	l.on_ack({"response_code": 6, "purchase_token": "tok"})
	assert_bool(l.ack_due("tok", 7)).is_true()
	l.on_ack({"response_code": 0, "purchase_token": "tok"})
	assert_bool(l.ack_due("tok", 7)).is_false()


func test_ack_ok_without_token_clears_nothing() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	l.remember_unacked(PackedStringArray(["a", "b"]))
	l.on_ack({"response_code": 0})
	assert_array(Array(l.tokens())).contains_exactly_in_any_order(["a", "b"])


# --- astra 코드 검토 (12-20) ---

## 기기에서는 product_ids가 PackedStringArray로 온다 (Java String[]).
func test_device_shaped_answer_with_packed_product_ids() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)
	var p := _p(PurchaseLedger.PURCHASED)
	p["product_ids"] = PackedStringArray([PRODUCT])
	var r := _q(l, _ans([p]))
	assert_str(r["kind"]).is_equal("ok")
	assert_bool(r["owned"]).is_true()
	assert_array(r["ack"]).contains_exactly(["tok"])
	assert_str(l.on_update(_ans([p]))["kind"]).is_equal("bought")


## 환불 전에 보낸 옛 조회가 넷 이상이어도 마지막 옛 답이 다시 열지 못한다 (fence 상한 없음).
func test_many_old_answers_cannot_reopen_after_refund() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	for i in 4:
		l.query_sent()  # 환불 전 A~D
	assert_bool(_q(l, _ans([]))["owned"]).is_false()  # 환불 뒤 E가 먼저
	for i in 3:
		assert_str(l.on_query(_owned_ans())["kind"]).is_equal("stale")  # A~C
		l.query_sent()  # 버린 답 대신 다시 물음
	for i in 3:
		assert_bool(l.on_query(_ans([]))["owned"]).is_false()  # 다시 물은 답
	assert_str(l.on_query(_owned_ans())["kind"]).is_equal("stale")  # D가 마지막에 와도
	assert_bool(l.owned).is_false()


## 이번 실행에 산 토큰은 같은 방향(가짐)의 옛 답이 지우지 않는다: 확인 다시 하기가 이어진다.
func test_old_owned_answer_does_not_drop_a_fresh_token() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)  # 이미 열려 있음 (옛 저장 등)
	l.query_sent()
	l.on_update(_ans([_p(PurchaseLedger.PURCHASED, false, "new")]))
	var n := l.ack_sent("new")
	assert_float(n).is_greater(0.0)
	l.on_query(_ans([_p(PurchaseLedger.PURCHASED, true, "old")]))  # 산 것 전의 같은 방향 답
	assert_array(Array(l.tokens())).contains_exactly(["new"])
	assert_bool(l.ack_due("new", 1)).is_true()


func test_empty_product_ids_or_pending_without_token_is_an_error() -> void:
	var l := PurchaseLedger.new(PRODUCT, true)
	var empty := _p(PurchaseLedger.PURCHASED)
	empty["product_ids"] = []
	assert_str(_q(l, _ans([empty]))["kind"]).is_equal("error")
	assert_str(_q(l, _ans([_p(PurchaseLedger.PENDING, false, "")]))["kind"]).is_equal("error")
	assert_bool(l.owned).is_true()


## astra 20.17 빌드: 이미 닫힌(owned=false) 상태에서 '없음' 답이 오면 담장을 세운다 — 그 답보다 먼저 보낸 조회의
## 옛 '가짐' 답(환불 전 상태)이 뒤늦게 와도 환불된 해금을 다시 열지 못한다. 그 뒤 다시 물은 답은 그대로 받는다.
func test_refund_answer_while_already_closed_fences_older_positive_answers() -> void:
	var l := PurchaseLedger.new(PRODUCT, false)  # 환불을 이미 반영한 닫힌 상태 (재시작 등)
	l.query_sent()  # 옛 조회 (환불 전 상태를 볼 수 있음)
	var r := _q(l, _ans([]))  # 나중 조회가 먼저 답: 없음 (owned와 같음)
	assert_bool(r["owned"]).is_false()
	assert_int(l.fence).is_equal(1)
	r = l.on_query(_owned_ans())  # 옛 '가짐' 답이 뒤늦게
	assert_str(r["kind"]).is_equal("stale")
	assert_bool(l.owned).is_false()
	assert_bool(r["requery"]).is_true()
	assert_bool(_q(l, _ans([]))["owned"]).is_false()  # 다시 물은 답
	assert_bool(_q(l, _owned_ans())["owned"]).is_true()  # 담장이 다 빠진 뒤의 진짜 '가짐'은 연다 (다른 기기에서 다시 삼 등)
