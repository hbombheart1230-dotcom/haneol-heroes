class_name PurchaseService
extends Node
## 전체판 구매 (결제 창구 PurchaseBackend를 골라 쓰고, 결과를 GameSettings.full_unlocked에 저장한다).
## 시작 때 Play에 소유를 물어 맞춘다 (환불되면 다시 잠김, 오프라인이면 저장값 그대로).
## 앱을 켠 동안 하나만 둔다 (shared): 판을 다시 시작해도 Main이 새로 만들지 않는다 (Play 연결이 쌓이지 않게).
## 연결·상품 조회가 실패하면 사기 단추를 끄고(UNAVAILABLE) 점점 길게 쉬며 다시 조회한다. 앱이 앞으로 돌아오면 구매를 다시 조회한다
## (그사이 끝난 보류 결제·환불을 맞춘다). 이미 가졌거나 보류된 결제가 있으면 다시 사지 않는다.

signal changed

enum Status { IDLE, CONNECTING, READY, BUYING, UNAVAILABLE }

static var _shared: PurchaseService

var status: Status = Status.IDLE
## Play가 돌려준 가격 글 (없으면 ""). 화면은 FullUnlockRules의 대체 글을 쓴다.
var price_text: String = ""
var message: String = ""
var backend: PurchaseBackend
## 보류된 결제가 있다 (끝나기를 기다림, 다시 사지 않음).
var waiting: bool = false
var _hooked: bool = false
## 연결 실패 뒤 다시 조회하기까지 (초). 실패가 이어질수록 길게, 끝 값에서 멈춘다.
const RETRY_DELAYS: Array[float] = [5.0, 15.0, 60.0, 180.0]
var _retry_count: int = 0
var _retry_timer: Timer
## 지난 구매 저장이 실패했다 (다음 사건·복귀 때 다시 쓴다).
var _save_failed: bool = false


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
	match pick_backend(GameSettings.fake_store, OS.is_debug_build(), PlayPurchaseBackend.available()):
		BACKEND_FAKE:
			return FakePurchaseBackend.new()
		BACKEND_PLAY:
			return PlayPurchaseBackend.new()
	return null


const BACKEND_FAKE := "fake"
const BACKEND_PLAY := "play"


## 순수 판정 (ReleaseGate 시험이 출시 빌드 값으로 부른다): "fake" · "play" · "" (없음).
static func pick_backend(fake_setting: bool, debug_build: bool, play_available: bool) -> String:
	if fake_setting and debug_build:
		return BACKEND_FAKE
	if play_available:
		return BACKEND_PLAY
	return BACKEND_FAKE if debug_build else ""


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
	if backend is PlayPurchaseBackend:  # 지난 실행에서 확인 못 한 구매: 다음 조회에서 다시 확인
		(backend as PlayPurchaseBackend).remember(GameSettings.full_unlocked, PurchaseStore.unacked)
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
	if FullUnlock.owned():  # 이미 가짐: 다시 사지 않는다 (조회로 맞춘다)
		backend.restore()
		_become(status, "전체판이 열려 있습니다")
		return
	if waiting:  # 보류된 결제가 끝나기를 기다린다 (두 번 결제하지 않게)
		backend.restore()
		_become(status, "결제 대기 중입니다. 끝나면 구매 복원을 눌러 주세요")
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
	backend.connect_failed.connect(_on_connect_failed)
	backend.pending.connect(_on_pending)
	backend.unacked_changed.connect(_on_unacked)
	backend.ownership.connect(_on_ownership)
	backend.bought.connect(_on_bought)
	backend.buy_failed.connect(_on_buy_failed)


func _on_connected(price: String) -> void:
	price_text = price
	_retry_count = 0
	_become(Status.READY, "")


## 연결·상품 조회 실패: 사기 단추를 끄고 (가격 글도 지움) 잠시 뒤 다시 조회한다.
func _on_connect_failed(reason: String) -> void:
	price_text = ""
	_become(Status.UNAVAILABLE, reason)
	_schedule_retry()


func _schedule_retry() -> void:
	if not is_inside_tree():
		return
	if _retry_timer == null:
		_retry_timer = Timer.new()
		_retry_timer.one_shot = true
		_retry_timer.timeout.connect(_on_retry)
		add_child(_retry_timer)
	if _retry_timer.is_stopped():
		_retry_timer.start(retry_delay(_retry_count))
		_retry_count += 1


## n번째 다시 조회까지 쉬는 초.
static func retry_delay(n: int) -> float:
	return RETRY_DELAYS[clampi(n, 0, RETRY_DELAYS.size() - 1)]


func _on_retry() -> void:
	if status == Status.UNAVAILABLE:
		reconnect()


## 앱이 앞으로 돌아옴: 그사이 끝난 보류 결제·환불·확인 안 된 구매를 맞춘다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		on_resumed()


func on_resumed() -> void:
	if backend == null or status == Status.IDLE:
		return
	if _save_failed:
		_write()
	if status == Status.UNAVAILABLE:
		reconnect()
	else:  # 사는 중이어도 조회: 구매 창이 답 없이 닫혔으면 조회 답이 사기 단추를 다시 살린다 (_on_ownership)
		backend.restore()


func _on_pending(on: bool) -> void:
	waiting = on
	changed.emit()


func _on_unacked(tokens: PackedStringArray) -> void:
	if _save_failed or tokens != PurchaseStore.unacked:
		PurchaseStore.unacked = tokens
		_write()


func _on_ownership(owned: bool) -> void:
	_save(owned, true)
	if status == Status.BUYING:  # 이미 가진 것을 사려던 경우 등: 조회 결과가 오면 사기 단추를 다시 쓸 수 있게
		_become(Status.READY, "")
	else:
		changed.emit()


func _on_bought() -> void:
	_save(true)
	_become(Status.READY, "전체판이 열렸습니다")


func _on_buy_failed(reason: String) -> void:
	_become(Status.READY if status == Status.BUYING else status, reason)


## 소유를 저장한다. 출처(Play인지 가짜인지)도 남긴다: 출시 판은 Play가 알려 준 것만 믿는다 (PurchaseStore).
## checked: 결제 창구의 조회 답이다 (복구·옛 소유의 다시 확인이 끝났다).
func _save(owned: bool, checked: bool = false) -> void:
	var src := PurchaseStore.SOURCE_PLAY if backend is PlayPurchaseBackend else PurchaseStore.SOURCE_TEST
	var rechecked := checked and PurchaseStore.needs_recheck
	if rechecked:
		PurchaseStore.needs_recheck = false
	if checked:
		PurchaseStore.unknown = false  # 스토어가 답함: 이제 '안 가짐'도 쓴다 (진짜 환불)
	if _save_failed or rechecked or GameSettings.full_unlocked != owned or (owned and PurchaseStore.source != src):
		GameSettings.full_unlocked = owned
		PurchaseStore.source = src if owned else ""
		_write()


## 저장한다. 실패하면(저장 공간·읽기 오류로 막힘) 표시해 두고 다음 사건·앱 복귀 때 다시 쓴다 (설계 2절: 닫힌 캐시가 디스크에 남게).
func _write() -> void:
	_save_failed = GameSettings.save_settings() != OK


func _become(s: Status, msg: String) -> void:
	status = s
	message = msg
	changed.emit()
