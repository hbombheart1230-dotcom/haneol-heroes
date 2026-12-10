class_name FakePurchaseBackend
extends PurchaseBackend
## 시험용 가짜 구매: 기기·Play 없이 구매 화면과 잠금 풀림을 시험한다 (개발·시험판에서만, PurchaseService.make_backend 참고).
## 사는 즉시 성공, 복원은 저장된 값 그대로.


func start(_product_id: String) -> void:
	connected.emit("3,900원 (가짜 구매)")
	ownership.emit(GameSettings.full_unlocked)


func buy() -> void:
	bought.emit()


func restore() -> void:
	ownership.emit(GameSettings.full_unlocked)
