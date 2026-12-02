class_name PurchaseService
extends Node
## 전체판 구매 (결제 창구 PurchaseBackend를 골라 쓰고, 결과를 GameSettings.full_unlocked에 저장한다).
## 시작 때 Play에 소유를 물어 맞춘다 (환불되면 다시 잠김, 오프라인이면 저장값 그대로).

signal changed

enum Status { IDLE, CONNECTING, READY, BUYING, UNAVAILABLE }

var status: Status = Status.IDLE
## Play가 돌려준 가격 글 (없으면 ""). 화면은 FullUnlockRules의 대체 글을 쓴다.
var price_text: String = ""
var message: String = ""
var backend: PurchaseBackend


## 쓸 창구: 가짜 구매 설정 또는 (개발·시험 빌드에서 Play 플러그인이 없으면) 가짜, 플러그인이 있으면 Play. 출시 빌드에 플러그인이 없으면 null.
static func make_backend() -> PurchaseBackend:
	if GameSettings.fake_store:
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
	backend.connected.connect(_on_connected)
	backend.connect_failed.connect(func(reason: String) -> void: _become(Status.UNAVAILABLE, reason))
	backend.ownership.connect(_on_ownership)
	backend.bought.connect(_on_bought)
	backend.buy_failed.connect(func(reason: String) -> void: _become(Status.READY, reason))
	var host := backend.host_node()
	if host and host.get_parent() == null:
		add_child(host)
	_become(Status.CONNECTING, "")
	backend.start(FullUnlock.rules().product_id)


func buy() -> void:
	if status != Status.READY or backend == null:
		return
	_become(Status.BUYING, "")
	backend.buy()


func restore() -> void:
	if backend:
		backend.restore()


## 가짜 구매 시험용: 샀던 것을 되돌린다 (환불된 것처럼).
func fake_refund() -> void:
	_save(false)
	_become(status, "")


func _on_connected(price: String) -> void:
	price_text = price
	_become(Status.READY, "")


func _on_ownership(owned: bool) -> void:
	_save(owned)
	changed.emit()


func _on_bought() -> void:
	_save(true)
	_become(Status.READY, "전체판이 열렸습니다")


func _save(owned: bool) -> void:
	if GameSettings.full_unlocked != owned:
		GameSettings.full_unlocked = owned
		GameSettings.save_settings()


func _become(s: Status, msg: String) -> void:
	status = s
	message = msg
	changed.emit()
