class_name PlayPurchaseBackend
extends PurchaseBackend
## Google Play 결제 (Godot 공식 Google Play Billing 플러그인 3.x의 BillingClient, addons/GodotGooglePlayBilling).
## 플러그인이 없으면 available()이 false라 만들지 않는다. 플러그인 이름·신호는 그 저장소 문서에서 읽은 것이고
## (godot-sdk-integrations/godot-google-play-billing 3.3.0), 응답 칸 이름(product_details·product_id·formatted_price·
## purchase_token·is_acknowledged)은 그 aar 안의 글에서 확인했다 (2026-12-20).
## 상품 조회가 성공해도 우리 상품·가격이 없으면 연결 실패로 본다 (사기 단추를 끄고 PurchaseService가 다시 조회).
## 산 것의 확인(acknowledge)이 실패하면 몇 번 다시 하고, 그래도 안 되면 토큰을 남겨 다음 조회(앱 시작·앞으로 돌아옴) 때 다시 한다.

const SCRIPT_PATH := "res://addons/GodotGooglePlayBilling/BillingClient.gd"
const SINGLETON := "GodotGooglePlayBilling"
const OK := 0  # BillingResponseCode.OK
const USER_CANCELED := 1  # BillingResponseCode.USER_CANCELED
const PURCHASED := 1  # PurchaseState.PURCHASED
const PENDING := 2  # PurchaseState.PENDING
const ALREADY_OWNED := 7  # BillingResponseCode.ITEM_ALREADY_OWNED
## 확인 실패 뒤 다시 하기까지 (초). 다 쓰면 다음 조회 때.
const ACK_RETRY_DELAYS: Array[float] = [2.0, 8.0, 30.0]

var _client: Object
var _product: String = ""
var _inapp: int = 0
var _connected: bool = false
var _waiting: bool = false
## 확인 안 된 구매 토큰 → 이번 실행에서 확인을 시도한 횟수.
var _unacked: Dictionary = {}
## 구매 조회는 한 번에 하나만 보낸다 (답에 요청 번호가 없어 어느 요청의 답인지 가릴 수 없다).
## _outstanding: 보냈는데 답이 아직 안 온 조회 수. _dirty: 그 조회를 보낸 뒤 구매 갱신이 왔거나 새 조회를 바랐다.
## 답은 _outstanding이 1이고 _dirty가 아닐 때만 믿는다 (보낸 뒤 바뀐 것이 없는, 하나뿐인 조회의 답 = 지금 상태).
## 아니면 그 답은 버리고, 남은 답이 없으면 새로 조회한다. 그래서 늦게 온 옛 답이 새 소유를 덮지 않고,
## 믿을 수 있는 답이 "없음"이면 이번 실행에 산 것이라도 환불로 닫는다.
var _outstanding: int = 0
var _dirty: bool = false
## 조회 답이 이만큼(초) 안 오면 잃은 것으로 보고 하나 더 보낸다 (그 뒤 답은 둘 다 올 때까지 믿지 않는다).
const QUERY_TIMEOUT := 30.0
var _query_serial: int = 0
## 이번 실행에서 확인에 성공한 토큰 (늦은 조회 답이 다시 넣지 않게).
var _acked_ok: Dictionary = {}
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
	var script: GDScript = load(SCRIPT_PATH)
	_client = script.new()
	var types: Variant = script.get_script_constant_map().get("ProductType", {})
	_inapp = int(types.get("INAPP", 0)) if types is Dictionary else 0
	_client.connect("connected", _on_connected)
	_client.connect("connect_error", _on_connect_error)
	_client.connect("query_product_details_response", _on_details)
	_client.connect("query_purchases_response", _on_purchases.bind(true))
	_client.connect("on_purchase_updated", _on_purchases.bind(false))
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


## 이전에 확인 못 한 구매 토큰 (구매 저장에서). 다음 조회에서 확인 안 된 채로 나오면 다시 확인한다.
func remember_unacked(tokens: PackedStringArray) -> void:
	for t in tokens:
		if t != "" and not _unacked.has(t):
			_unacked[t] = 0


func _on_connected() -> void:
	_connected = true
	_outstanding = 0  # 새 연결: 옛 연결의 답은 오지 않는 것으로 본다 (와도 _outstanding이 0이라 버린다)
	_dirty = false
	_query_all()


func _on_connect_error(code: int, msg: String) -> void:
	_connected = false
	_outstanding = 0
	connect_failed.emit(Loc.t("연결 실패 %d %s") % [code, msg])


func _on_disconnected() -> void:
	_connected = false
	_outstanding = 0
	connect_failed.emit("연결이 끊겼습니다")


func _query_all() -> void:
	_client.call("query_product_details", PackedStringArray([_product]), _inapp)
	restore()


## 구매 조회. 연결이 끊겨 있으면 다시 연결한다 (연결되면 조회까지 한다).
func restore() -> void:
	if _client == null:
		return
	if not _connected:
		_client.call("start_connection")
	elif _outstanding > 0:
		_dirty = true  # 이미 보낸 조회의 답은 버리고, 답이 다 오면 새로 조회한다
	else:
		_send_query()


func _send_query() -> void:
	_outstanding += 1
	_dirty = false
	_query_serial += 1
	_client.call("query_purchases", _inapp)
	schedule.call(QUERY_TIMEOUT, _on_query_timeout.bind(_query_serial))


## 답이 안 옴: 하나 더 보낸다 (_outstanding이 2가 되어 둘 다 올 때까지는 믿지 않는다. 연결이 새로 되면 0으로).
func _on_query_timeout(serial: int) -> void:
	if serial == _query_serial and _outstanding > 0 and _connected:
		_dirty = true
		_send_query()


func buy() -> void:
	var r: Variant = _client.call("purchase", _product) if _client else {}
	if r is Dictionary and int(r.get("response_code", OK)) != OK:
		if int(r["response_code"]) == ALREADY_OWNED:
			restore()
		else:
			buy_failed.emit("구매를 시작하지 못했습니다")


## 상품 조회 응답: 성공이어도 우리 상품 id가 목록에 있고 가격 글이 있어야 살 수 있다.
func _on_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != OK:
		connect_failed.emit("상품 정보를 받지 못했습니다")
		return
	var d := _detail_of(r.get("product_details", []), _product)
	if d.is_empty():
		connect_failed.emit("상품을 찾지 못했습니다")
		return
	var price := _find_price(d)
	if price == "":
		connect_failed.emit("가격을 받지 못했습니다")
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


## 구매 갱신·조회 응답. 조회(is_query)에 성공했을 때만 소유 여부를 알린다 (통신 오류는 소유를 바꾸지 않는다).
## 샀으면 확인(acknowledge)을 3일 안에 한다. 보류(PENDING)는 소유가 아니고, 나중에 끝나면 갱신·조회에서 PURCHASED로 온다.
func _on_purchases(r: Dictionary, is_query: bool) -> void:
	var code := int(r.get("response_code", -1))
	if is_query:
		var stale := _outstanding != 1 or _dirty  # 하나뿐인, 보낸 뒤 바뀐 것 없는 조회의 답만 믿는다
		_outstanding = maxi(_outstanding - 1, 0)
		if stale:  # 옛 상태일 수 있는 답: 소유·보류·토큰·확인 모두 그대로
			if _outstanding == 0 and _connected:
				_send_query()  # 버린 답 대신 지금 상태를 다시 묻는다
			return
	elif _outstanding > 0:
		_dirty = true  # 보낸 조회의 답은 이 갱신보다 옛 상태일 수 있다
	if not is_query and code == ALREADY_OWNED:  # 이미 산 것을 다시 사려 함: 조회로 소유를 맞춘다
		restore()
		return
	if not is_query and code == USER_CANCELED:
		buy_failed.emit("구매를 취소했습니다")
		return
	if code != OK:
		buy_failed.emit("구매하지 못했습니다" if not is_query else "구매 정보를 확인하지 못했습니다")
		return
	var have := false
	var waiting := false
	var seen_unacked := {}
	for p in r.get("purchases", []):
		if not (p is Dictionary) or not (_product in p.get("product_ids", [])):
			continue
		match int(p.get("purchase_state", 0)):
			PURCHASED:
				have = true
				var tok := str(p.get("purchase_token", ""))
				if not bool(p.get("is_acknowledged", false)) and not _acked_ok.has(tok):
					seen_unacked[tok] = true
			PENDING:
				waiting = true
	for tok in seen_unacked:
		_ack(tok)
	if is_query:  # 조회에 안 나온(이미 확인됐거나 환불된) 옛 토큰은 지운다
		for t in _unacked.keys():
			if not seen_unacked.has(t):
				_unacked.erase(t)
		unacked_changed.emit(PackedStringArray(_unacked.keys()))
	_set_waiting(waiting and not have)
	if have and not is_query:
		bought.emit()
	elif waiting and not have and not is_query:
		buy_failed.emit("결제 대기 중입니다. 끝나면 구매 복원을 눌러 주세요")
	elif not is_query and not have:
		buy_failed.emit("구매하지 못했습니다")
	if is_query:
		ownership.emit(have)


func _set_waiting(on: bool) -> void:
	if on != _waiting:
		_waiting = on
		pending.emit(on)


func _ack(token: String) -> void:
	if token == "" or _client == null:
		return
	_unacked[token] = int(_unacked.get(token, 0)) + 1
	unacked_changed.emit(PackedStringArray(_unacked.keys()))
	_client.call("acknowledge_purchase", token)


## 확인 응답. 성공하면 토큰을 지우고, 실패하면 정해 둔 간격으로 다시 한다 (다 쓰면 토큰을 남겨 다음 조회 때).
func _on_ack(r: Dictionary) -> void:
	var tok := str(r.get("purchase_token", r.get("token", "")))
	var toks: Array = [tok] if tok != "" else _unacked.keys()  # 응답에 토큰이 없으면 남은 것 모두
	if int(r.get("response_code", -1)) == OK:
		for t in toks:
			_unacked.erase(t)
			_acked_ok[t] = true
		unacked_changed.emit(PackedStringArray(_unacked.keys()))
		return
	for t in toks:
		var tries := int(_unacked.get(t, 1))
		if _unacked.has(t) and tries <= ACK_RETRY_DELAYS.size():
			schedule.call(ACK_RETRY_DELAYS[tries - 1], _retry_ack.bind(t))


## 기다린 뒤 다시 확인: 그사이 확인됐거나 조회에서 빠진 토큰은 되살리지 않는다.
func _retry_ack(token: String) -> void:
	if _unacked.has(token):
		_ack(token)


func unacked_tokens() -> PackedStringArray:
	return PackedStringArray(_unacked.keys())


func _schedule_on_tree(delay: float, cb: Callable) -> void:
	var n := host_node()
	if n and n.is_inside_tree():
		n.get_tree().create_timer(delay).timeout.connect(cb)
