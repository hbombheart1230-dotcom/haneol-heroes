class_name PurchaseService
extends Node
## 전체판 구매 (결제 창구 PurchaseBackend를 골라 쓰고, 결과를 GameSettings.full_unlocked에 저장한다).
## 시작 때 Play에 소유를 물어 맞춘다 (환불되면 다시 잠김, 오프라인이면 저장값 그대로).
## 앱을 켠 동안 하나만 둔다 (shared): 판을 다시 시작해도 Main이 새로 만들지 않는다 (Play 연결이 쌓이지 않게).

signal changed

enum Status { IDLE, CONNECTING, READY, BUYING, UNAVAILABLE }

static var _shared: PurchaseService

var status: Status = Status.IDLE
## Play가 돌려준 가격 글 (없으면 ""). 화면은 FullUnlockRules의 대체 글을 쓴다.
var price_text: String = ""
var message: String = ""
var backend: PurchaseBackend
var _hooked: bool = false


## 앱 전체에서 하나 (루트에 붙여 장면을 다시 불러도 남는다). 규칙이 켜졌거나 query_on_start면 만들 때 Play에 연결한다.
static func shared(tree: SceneTree) -> PurchaseService:
	if _shared and is_instance_valid(_shared):
		return _shared
	_shared = PurchaseService.new()
	_shared.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_shared)
	if FullUnlock.rules().enabled or FullUnlock.rules().query_on_start:
		_shared.start.call_deferred()
	return _shared


## 쓸 창구: 가짜 구매 설정은 개발·시험 빌드에서만 (출시 빌드는 설정 파일에 적혀 있어도 쓰지 않는다).
## 개발·시험 빌드에서 Play 플러그인이 없으면 가짜, 플러그인이 있으면 Play. 출시 빌드에 플러그인이 없으면 null.
static func make_backend() -> PurchaseBackend:
	if GameSettings.fake_store and OS.is_debug_build():
		return FakePurchaseBackend.new()
	if PlayPurchaseBackend.available():
		return PlayPurchaseBackend.new()
	if OS.is_debug_build():
		return FakePurchaseBackend.new()
	return null


func start() -> void:
	if backend == null:
		backend = make_backend()
	if backend == null:
		_become(Status.UNAVAILABLE, "이 기기에서는 구매할 수 없습니다")
		return
	_hook()
	_become(Status.CONNECTING, "")
	var id := FullUnlock.rules().product_id
	backend.prepare(id)
	var host := backend.host_node()  # 플러그인 노드는 연결을 시작하기 전에 나무에 붙인다
	if host and host.get_parent() == null:
		add_child(host)
	backend.start(id)


## 연결이 끊겼거나 실패했으면 다시 연결한다 (구매 창을 열 때, 사기·복원을 누를 때).
func reconnect() -> void:
	if backend == null:
		start()
	elif status == Status.UNAVAILABLE:
		_become(Status.CONNECTING, "")
		backend.start(FullUnlock.rules().product_id)


func buy() -> void:
	if status == Status.UNAVAILABLE:
		reconnect()
		return
	if status != Status.READY or backend == null:
		return
	_become(Status.BUYING, "")
	backend.buy()


func restore() -> void:
	if status == Status.UNAVAILABLE:
		reconnect()
	elif backend:
		backend.restore()


## 가짜 구매 시험용: 샀던 것을 되돌린다 (환불된 것처럼).
func fake_refund() -> void:
	_save(false)
	_become(status, "")


func _hook() -> void:
	if _hooked:
		return
	_hooked = true
	backend.connected.connect(_on_connected)
	backend.connect_failed.connect(func(reason: String) -> void: _become(Status.UNAVAILABLE, reason))
	backend.ownership.connect(_on_ownership)
	backend.bought.connect(_on_bought)
	backend.buy_failed.connect(_on_buy_failed)


func _on_connected(price: String) -> void:
	price_text = price
	_become(Status.READY, "")


func _on_ownership(owned: bool) -> void:
	_save(owned)
	if status == Status.BUYING:  # 이미 가진 것을 사려던 경우 등: 조회 결과가 오면 사기 단추를 다시 쓸 수 있게
		_become(Status.READY, "")
	else:
		changed.emit()


func _on_bought() -> void:
	_save(true)
	_become(Status.READY, "전체판이 열렸습니다")


func _on_buy_failed(reason: String) -> void:
	_become(Status.READY if status == Status.BUYING else status, reason)


func _save(owned: bool) -> void:
	if GameSettings.full_unlocked != owned:
		GameSettings.full_unlocked = owned
		GameSettings.save_settings()


func _become(s: Status, msg: String) -> void:
	status = s
	message = msg
	changed.emit()
