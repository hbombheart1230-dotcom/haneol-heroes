class_name TrialPurchaseService
extends PurchaseService
## '구매 잠금 켜기'(PurchaseLockTest)의 사 보기: 언제나 가짜 창구이고, 산 기록은 PurchaseLockTest에만 쓴다.
## 진짜 구매 상태(full_unlocked·구매 파일·출처·토큰)는 읽지도 쓰지도 않는다. 구매 창이 열 때마다 새로 만든다.


## 가짜 창구인데 소유를 시험 기록에서 답한다.
class Backend extends FakePurchaseBackend:
	func start(_product_id: String) -> void:
		connected.emit("")  # 가격 줄은 규칙의 대체 글 그대로 (진짜 창처럼 보이게)
		ownership.emit(PurchaseLockTest.bought())

	func restore() -> void:
		ownership.emit(PurchaseLockTest.bought())


func start() -> void:
	if backend == null:
		backend = Backend.new()  # Play 플러그인이 있어도 가짜 (돈이 나가지 않게)
	super.start()


func not_found_text() -> String:
	return "시험 기록에는 산 것이 없습니다"


func _save(owned: bool, _checked: bool = false) -> void:
	PurchaseLockTest.set_bought(owned)
