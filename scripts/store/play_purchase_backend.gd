class_name PlayPurchaseBackend
extends PurchaseBackend
## Google Play 결제 (Godot 공식 Google Play Billing 플러그인 3.x의 BillingClient, addons/GodotGooglePlayBilling).
## 플러그인이 없으면 available()이 false라 만들지 않는다. 플러그인 이름·신호는 그 저장소 문서에서 읽은 것이고
## (godot-sdk-integrations/godot-google-play-billing 3.3.0), 응답 칸 이름(product_details·product_id·formatted_price·
## purchase_token·is_acknowledged)은 그 aar 안의 글에서 확인했다 (2026-12-20).
## 이 파일은 플러그인과 신호를 잇기만 한다. 소유·보류·토큰·순서 바뀐 답 판정은 PurchaseLedger (설계 purchase_design_20-17.md).
## 상품 조회가 성공해도 우리 상품·가격이 없으면 연결 실패로 본다 (사기 단추를 끄고 PurchaseService가 다시 조회).

const SCRIPT_PATH := "res://addons/GodotGooglePlayBilling/BillingClient.gd"
const SINGLETON := "GodotGooglePlayBilling"
const OK := 0  # BillingResponseCode.OK
const USER_CANCELED := 1  # BillingResponseCode.USER_CANCELED
const PURCHASED := PurchaseLedger.PURCHASED  # PurchaseState.PURCHASED
const PENDING := PurchaseLedger.PENDING  # PurchaseState.PENDING
const ALREADY_OWNED := 7  # BillingResponseCode.ITEM_ALREADY_OWNED

const ANSWER_LOST: Array[int] = [2, 12, -1, -3]  # SERVICE_UNAVAILABLE · NETWORK_ERROR · SERVICE_DISCONNECTED · SERVICE_TIMEOUT
const CANNOT_BUY: Array[int] = [3, 4, 5, -2]  # BILLING_UNAVAILABLE · ITEM_UNAVAILABLE · DEVELOPER_ERROR · FEATURE_NOT_SUPPORTED (Play 밖에서 깐 앱 등)

var _client: Object
var _product: String = ""
var _inapp: int = 0
var _connected: bool = false
var ledger := PurchaseLedger.new()
## 나중에 부르기 (초, Callable). 기본은 플러그인 노드의 나무 타이머. 시험은 바꿔 끼운다.
var schedule: Callable = _schedule_on_tree


static func available() -> bool:
	return Engine.has_singleton(SINGLETON) and ResourceLoader.exists(SCRIPT_PATH)


func host_node() -> Node:
	return MetaRef.valid(_client) as Node


func prepare(product_id: String) -> void:
	if _client:
		return
	_product = product_id
	ledger.product = product_id
	var script: GDScript = load(SCRIPT_PATH)
	_client = script.new()
	var types: Variant = script.get_script_constant_map().get("ProductType", {})
	_inapp = int(types.get("INAPP", 0)) if types is Dictionary else 0
	_client.connect("connected", _on_connected)
	_client.connect("connect_error", _on_connect_error)
	_client.connect("query_product_details_response", _on_details)
	_client.connect("query_purchases_response", _on_query)
	_client.connect("on_purchase_updated", _on_update)
	_client.connect("acknowledge_purchase_response", _on_ack)
	_client.connect("disconnected", _on_disconnected)


## 연결 시작 (실패한 뒤 다시 부를 수 있다). 이미 연결돼 있으면 상품·구매만 다시 조회한다.
func start(product_id: String) -> void:
	if _client == null:
		prepare(product_id)
	if _connected:
		_query_all()
	else:
		_client.call("start_connection")


## 지난 실행까지 알던 것 (구매 저장): 소유와 확인 못 한 토큰. 연결 전에 한 번.
func remember(owned: bool, tokens: PackedStringArray) -> void:
	ledger.owned = owned
	ledger.remember_unacked(tokens)


func _on_connected() -> void:
	_connected = true
	_query_all()


func _on_connect_error(code: int, msg: String) -> void:
	_connected = false
	print("[HH billing] connect_error %d %s" % [code, msg])  # 까닭은 로그에만 (Play의 영어 글을 화면에 내지 않는다)
	connect_failed.emit(PurchaseService.UNREACHED)


func _on_disconnected() -> void:
	_connected = false
	connect_failed.emit("연결이 끊겼습니다")


func reachable() -> bool:
	return _connected


func flying() -> int:
	return ledger.in_flight


## 구매 조회를 먼저: 산 기록은 상품(값) 조회의 답을 기다리지 않는다.
func _query_all() -> void:
	restore()
	_client.call("query_product_details", PackedStringArray([_product]), _inapp)


## 구매 조회. 연결이 끊겨 있으면 다시 연결한다 (연결되면 조회까지 한다). 여러 개가 날아도 된다 (PurchaseLedger가 가린다).
func restore() -> void:
	if _client == null:
		return
	if not _connected:
		_client.call("start_connection")
		return
	ledger.query_sent()
	_client.call("query_purchases", _inapp)


func buy() -> void:
	var r: Variant = _client.call("purchase", _product) if _client else {}
	if r is Dictionary and int(r.get("response_code", OK)) != OK:
		if int(r["response_code"]) == ALREADY_OWNED:
			restore()
		else:
			buy_failed.emit(fail_text(int(r["response_code"]), "구매를 시작하지 못했습니다"))


## 사기 실패를 쉬운 말로 (Play 응답 번호, 모르는 까닭이면 other).
static func fail_text(code: int, other: String) -> String:
	if ANSWER_LOST.has(code):
		return PurchaseService.UNREACHED
	if CANNOT_BUY.has(code):
		return "지금은 살 수 없습니다. Play에서 받은 앱인지 봐 주세요"
	return other


## 상품 조회 응답: 성공이어도 우리 상품 id가 목록에 있고 가격 글이 있어야 살 수 있다.
func _on_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != OK:
		details_failed.emit("상품 정보를 받지 못했습니다")
		return
	var d := _detail_of(r.get("product_details", []), _product)
	if d.is_empty():
		details_failed.emit("상품을 찾지 못했습니다")
		return
	var price := _find_price(d)
	if price == "":
		details_failed.emit("가격을 받지 못했습니다")
		return
	connected.emit(price)


## 상품 정보 목록에서 product_id가 id인 것 (없으면 빈 사전).
static func _detail_of(list: Variant, id: String) -> Dictionary:
	if list is Array:
		for d in list:
			if d is Dictionary and str(d.get("product_id", "")) == id:
				return d
	return {}


## 상품 정보 어딘가의 가격 글 ("formatted_price" 또는 "price"). 못 찾으면 "".
static func _find_price(v: Variant) -> String:
	if v is Dictionary:
		for k in ["formatted_price", "price"]:
			if v.has(k) and v[k] is String and v[k] != "":
				return v[k]
		for x in v.values():
			var s := _find_price(x)
			if s != "":
				return s
	elif v is Array:
		for x in v:
			var s := _find_price(x)
			if s != "":
				return s
	return ""


## 조회 답: 믿을 답이면 소유를 알린다 (오류는 소유를 바꾸지 않는다). 옛 답일 수 있으면 버리고 다시 조회.
func _on_query(r: Dictionary) -> void:
	var was_waiting := ledger.waiting
	var res := ledger.on_query(r)
	match res["kind"]:
		"error":
			query_failed.emit("구매 정보를 확인하지 못했습니다")
		"stale":
			restore()
		_:
			for t in res["ack"]:
				_ack(t)
			unacked_changed.emit(ledger.tokens())
			if ledger.waiting != was_waiting:
				pending.emit(ledger.waiting)
			ownership.emit(res["owned"])


## 구매 갱신 (구매 창의 결과). 산 것은 연다 (닫지는 않는다). 보류는 소유가 아니고, 끝나면 갱신·조회에서 PURCHASED로 온다.
func _on_update(r: Dictionary) -> void:
	var code := int(r.get("response_code", -1))
	if code == ALREADY_OWNED:  # 이미 산 것을 다시 사려 함: 조회로 소유를 맞춘다
		restore()
		return
	if code == USER_CANCELED:
		buy_failed.emit("구매를 취소했습니다")
		return
	var was_waiting := ledger.waiting
	var res := ledger.on_update(r)
	if ledger.waiting != was_waiting:
		pending.emit(ledger.waiting)
	match res["kind"]:
		"bought":
			for t in res["ack"]:
				_ack(t)
			unacked_changed.emit(ledger.tokens())
			bought.emit()
		"pending":
			buy_failed.emit("결제 대기 중입니다. 끝나면 구매 복원을 눌러 주세요")
		_:
			buy_failed.emit(fail_text(code, "구매하지 못했습니다"))


## 확인을 보내고, 답이 없거나 실패해도 정해 둔 간격으로 다시 한다 (확인될 때까지, PurchaseLedger.ACK_DELAYS).
func _ack(token: String) -> void:
	if token == "" or _client == null:
		return
	var wait := ledger.ack_sent(token)
	schedule.call(wait, _ack_check.bind(token, int(ledger.unacked[token])))
	_client.call("acknowledge_purchase", token)


func _ack_check(token: String, attempt: int) -> void:
	if ledger.ack_due(token, attempt):
		_ack(token)


func _on_ack(r: Dictionary) -> void:
	ledger.on_ack(r)
	unacked_changed.emit(ledger.tokens())


func unacked_tokens() -> PackedStringArray:
	return ledger.tokens()


func _schedule_on_tree(delay: float, cb: Callable) -> void:
	var n := host_node()
	if n and n.is_inside_tree():
		n.get_tree().create_timer(delay, true, false, true).timeout.connect(cb)  # 실제 시간: 멈춤·time_scale 무시 (구매 확인 기한은 실제 3일)
