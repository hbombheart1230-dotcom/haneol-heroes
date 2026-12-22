class_name TrialPurchaseService
extends PurchaseService
## '구매 잠금 켜기'(PurchaseLockTest)의 사 보기: 언제나 가짜 창구이고, 산 기록은 GameSettings.test_bought에만 쓴다.
## 진짜 구매 상태(full_unlocked·PurchaseStore 파일·출처·토큰)는 건드리지 않는다.

static var _trial: TrialPurchaseService


static func shared_trial(tree: SceneTree) -> TrialPurchaseService:
	if _trial and is_instance_valid(_trial):
		return _trial
	_trial = TrialPurchaseService.new()
	_trial.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_trial)
	_trial.start()
	return _trial


func start() -> void:
	if backend == null:
		backend = FakePurchaseBackend.new()  # Play 플러그인이 있어도 가짜 (돈이 나가지 않게)
	super.start()


func _on_connected(_price: String) -> void:
	super._on_connected("")  # 가격 줄은 규칙의 대체 글 그대로 (진짜 창처럼 보이게)


func _on_ownership(_owned: bool) -> void:
	if status == Status.BUYING:
		_become(Status.READY, "")
	else:
		changed.emit()


func _on_unacked(_tokens: PackedStringArray) -> void:
	pass


func _save(owned: bool, _checked: bool = false) -> void:
	GameSettings.test_bought = owned
	GameSettings.save_settings()
