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
## 구매 창에 보일 마지막 결과 글 (구매 복원·사기 실패). 창을 새로 열거나 다시 사기를 누르면 비운다. "" = 없음.
var notice: String = ""
## 구매 복원을 눌러 답을 기다리는 중 (그동안 다시 눌러도 조회하지 않는다).
var restoring: bool = false
## 답을 기다리는 가장 긴 시간 (초). 지나면 닿지 못한 것으로 말한다.
const RESTORE_WAIT := 20.0
const FINDING := "산 것을 찾는 중입니다…"
const FOUND := "되찾았습니다. 전체판이 열려 있습니다"
const NOT_FOUND := "이 계정에는 산 것이 없습니다"
const UNREACHED := "Play에 닿지 못했습니다. 다시 눌러 주세요"
const PENDING := "결제 대기 중입니다. 끝나면 구매 복원을 눌러 주세요"
const NOT_DONE := "구매가 끝나지 않았습니다"
var _restore_timer: Timer
## 복원을 누를 때 이미 날고 있던 옛 조회 수와, 그 뒤 온 답·'없음' 답의 수. 옛 조회의 답은 그사이 산 것을 모를 수 있어
## '없음'은 옛 조회 수보다 많이 와야 믿는다 (그만큼은 새로 물은 답이 섞여 있다).
var _old_flying: int = 0
var _answers: int = 0
var _nones: int = 0
## 지난 복원이 답 없이 끝났다: 연결 중이어도 다음엔 다시 묻는다.
var _gave_up: bool = false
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
## keep = 저절로 다시 잇는 것: 앞 실패의 까닭을 답이 올 때까지 남긴다.
func reconnect(keep: bool = false) -> void:
	if backend == null:
		start()
	elif status == Status.UNAVAILABLE:
		_become(Status.CONNECTING, message if keep else "")
		backend.start(FullUnlock.rules().product_id)


func buy() -> void:
	notice = ""
	if restoring:  # 사기를 누르면 복원 기다림은 그만 (오는 답은 그대로 반영된다)
		restoring = false
		if _restore_timer:
			_restore_timer.stop()
	if status == Status.UNAVAILABLE:
		reconnect()
		return
	if status == Status.CONNECTING and message != "":  # 까닭을 남긴 채 저절로 다시 잇던 중: 눌렸음을 보인다
		_become(status, "")
	if status != Status.READY or backend == null:
		return
	if FullUnlock.owned():  # 이미 가짐: 다시 사지 않는다 (조회로 맞춘다)
		backend.restore()
		_become(status, "전체판이 열려 있습니다")
		return
	if waiting:  # 보류된 결제가 끝나기를 기다린다 (두 번 결제하지 않게)
		backend.restore()
		_become(status, PENDING)
		return
	_become(Status.BUYING, "")
	backend.buy()


## 구매 복원: 누르면 곧바로 '찾는 중', 답이 오면 되찾음 · 산 것 없음 · 닿지 못함 중 하나를 notice에 남긴다. 기다리는 동안 다시 눌러도 조회는 하나.
func restore() -> void:
	if restoring:
		return
	restoring = true
	notice = ""
	_old_flying = backend.flying() if backend else 0
	_answers = 0
	_nones = 0
	_start_restore_timer()
	changed.emit()
	if backend == null:
		start()
		if backend == null and restoring:  # 이 기기에 창구가 없음
			_end_restore(message)
	elif backend.reachable():  # 상품(값)을 못 받았어도 구매 조회만 보낸다
		backend.restore()
	elif status == Status.UNAVAILABLE:
		reconnect()
	elif status != Status.CONNECTING or _gave_up:  # 연결하는 중이면 연결된 뒤 스스로 조회한다
		backend.restore()


## 복원을 기다리는 중에 온 구매 조회의 답. 산 것이 있으면 바로 끝, '없음'과 실패는 새로 물은 답이라고 믿을 수 있을 때만 말하고 아니면 다시 묻는다.
func _restore_answer(owned: bool, ok: bool) -> void:
	_answers += 1
	if ok and not owned:
		_nones += 1
	if owned:
		_end_restore(FOUND)
	elif _nones > _old_flying:
		_end_restore(PENDING if waiting else not_found_text())
	elif not ok and _answers > _old_flying:
		_end_restore(UNREACHED)
	else:
		backend.restore()


## '산 것이 없다'는 글 (시험 구매 창은 시험 기록만 보므로 달리 말한다).
func not_found_text() -> String:
	return NOT_FOUND


func _start_restore_timer() -> void:
	if not is_inside_tree():
		return
	if _restore_timer == null:
		_restore_timer = Timer.new()
		_restore_timer.one_shot = true
		_restore_timer.ignore_time_scale = true
		_restore_timer.timeout.connect(_on_restore_timeout)
		add_child(_restore_timer)
	_restore_timer.start(RESTORE_WAIT)


func _on_restore_timeout() -> void:
	if restoring:
		_gave_up = true
		_end_restore(UNREACHED)


func _end_restore(text: String) -> void:
	restoring = false
	notice = text
	if _restore_timer:
		_restore_timer.stop()
	changed.emit()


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
	backend.details_failed.connect(_on_details_failed)
	backend.pending.connect(_on_pending)
	backend.unacked_changed.connect(_on_unacked)
	backend.ownership.connect(_on_ownership)
	backend.bought.connect(_on_bought)
	backend.buy_failed.connect(_on_buy_failed)
	backend.query_failed.connect(_on_query_failed)
	ConnectWatch.attach(self)


func _on_connected(price: String) -> void:
	price_text = price
	_retry_count = 0
	if status != Status.BUYING:  # 매달렸던 옛 조회의 답이 사는 중에 와도 사기 단추를 살리지 않는다
		_become(Status.READY, "")


## 스토어에 닿지 못함: 복원도 답을 얻지 못한다.
func _on_connect_failed(reason: String) -> void:
	if restoring:
		_end_restore(UNREACHED)
	_on_details_failed(reason)


## 상품(값)을 못 받음: 사기 단추를 끄고 (가격 글도 지움) 잠시 뒤 다시 조회한다. 구매 복원에는 손대지 않는다.
func _on_details_failed(reason: String) -> void:
	price_text = ""
	_become(Status.UNAVAILABLE, reason)
	_schedule_retry()


## 연결·상품 조회에 답이 없다 (ConnectWatch): 닿지 못한 것으로 두고 다시 잇는다. 구매 복원에는 손대지 않는다.
func connect_timed_out() -> void:
	_on_details_failed(UNREACHED)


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
		reconnect(true)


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
		reconnect(true)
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
	_gave_up = false
	if restoring:
		_restore_answer(owned, true)
	elif owned:
		notice = ""  # 뒤늦게 열렸다: 앞의 실패 글을 남기지 않는다
	elif status == Status.BUYING:  # 구매 창이 답 없이 닫혔고 산 것도 없다
		notice = PENDING if waiting else NOT_DONE
	if status == Status.BUYING:  # 이미 가진 것을 사려던 경우 등: 조회 결과가 오면 사기 단추를 다시 쓸 수 있게
		_become(Status.READY, "")
	else:
		changed.emit()


func _on_bought() -> void:
	notice = ""
	_save(true)
	_become(Status.READY, "전체판이 열렸습니다")


func _on_buy_failed(reason: String) -> void:
	notice = reason  # 돌아온 뒤 다시 조회·연결해도 까닭이 창에 남게
	_become(Status.READY if status == Status.BUYING else status, reason)


## 구매 조회가 답을 못 받음 (소유는 그대로).
func _on_query_failed(reason: String) -> void:
	if restoring:
		_restore_answer(false, false)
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
