class_name PlayPurchaseBackend
extends PurchaseBackend
## Google Play 결제 (Godot 공식 Google Play Billing 플러그인 3.x의 BillingClient, addons/GodotGooglePlayBilling).
## 플러그인이 없으면 available()이 false라 만들지 않는다. 플러그인 이름·신호는 그 저장소 문서에서 읽은 것이고
## (godot-sdk-integrations/godot-google-play-billing 3.3.0), 가격 글을 꺼내는 칸 이름은 확인하지 못해 여러 이름을 찾아본다.

const SCRIPT_PATH := "res://addons/GodotGooglePlayBilling/BillingClient.gd"
const SINGLETON := "GodotGooglePlayBilling"
const OK := 0  # BillingResponseCode.OK
const USER_CANCELED := 1  # BillingResponseCode.USER_CANCELED
const PURCHASED := 1  # PurchaseState.PURCHASED
const ALREADY_OWNED := 7  # BillingResponseCode.ITEM_ALREADY_OWNED

var _client: Object
var _product: String = ""
var _inapp: int = 0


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
	_client.connect("connect_error", func(code: int, msg: String) -> void: connect_failed.emit(Loc.t("연결 실패 %d %s") % [code, msg]))
	_client.connect("query_product_details_response", _on_details)
	_client.connect("query_purchases_response", _on_purchases.bind(true))
	_client.connect("on_purchase_updated", _on_purchases.bind(false))
	_client.connect("acknowledge_purchase_response", func(_r: Dictionary) -> void: pass)  # 실패하면 다음 시작 때 조회에서 다시 나온다
	_client.connect("disconnected", func() -> void: connect_failed.emit("연결이 끊겼습니다"))


## 연결 시작 (실패한 뒤 다시 부를 수 있다: 같은 클라이언트로 다시 연결).
func start(product_id: String) -> void:
	if _client == null:
		prepare(product_id)
	_client.call("start_connection")


func _on_connected() -> void:
	_client.call("query_product_details", PackedStringArray([_product]), _inapp)
	restore()


func restore() -> void:
	if _client:
		_client.call("query_purchases", _inapp)


func buy() -> void:
	var r: Variant = _client.call("purchase", _product) if _client else {}
	if r is Dictionary and int(r.get("response_code", OK)) != OK:
		if int(r["response_code"]) == ALREADY_OWNED:
			restore()
		else:
			buy_failed.emit("구매를 시작하지 못했습니다")


func _on_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != OK:
		connect_failed.emit("상품을 찾지 못했습니다")
		return
	connected.emit(_find_price(r.get("product_details", [])))


## 상품 정보 어딘가의 가격 글 ("formatted_price" 또는 "price"). 못 찾으면 "" (화면은 대체 글을 쓴다).
static func _find_price(v: Variant) -> String:
	if v is Dictionary:
		for k in ["formatted_price", "price"]:
			if v.has(k) and v[k] is String:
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


## 구매 갱신·조회 응답. 조회(is_query)에서 성공하면 소유 여부를 알린다. 샀으면 확인(acknowledge)을 3일 안에 한다.
func _on_purchases(r: Dictionary, is_query: bool) -> void:
	var code := int(r.get("response_code", -1))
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
	for p in r.get("purchases", []):
		if _product in p.get("product_ids", []) and int(p.get("purchase_state", 0)) == PURCHASED:
			have = true
			if not bool(p.get("is_acknowledged", false)):
				_client.call("acknowledge_purchase", p.get("purchase_token", ""))
	if have and not is_query:
		bought.emit()
	elif not have and not is_query:
		buy_failed.emit("결제 대기 중입니다. 끝나면 구매 복원을 눌러 주세요")  # 보류된 결제 (통신사·현금 결제 등)
	if is_query:
		ownership.emit(have)
