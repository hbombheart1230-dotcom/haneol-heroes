class_name ConnectWatch
extends Timer
## 구매 연결이 답 없이 매달린 것을 끝낸다 (출시 검토 12-25): Play가 연결·상품 조회에 끝내 답하지 않으면 CONNECTING에 갇혀
## 사기를 눌러도 아무 일이 없었다. LIMIT초가 지나면 닿지 못한 것으로 돌려(UNAVAILABLE) 까닭을 보이고 다시 이을 수 있게 한다.
## 뒤늦은 답은 그대로 받는다. 구매 복원은 제 시계(RESTORE_WAIT)가 있어 건드리지 않는다.

const LIMIT := 20.0

var service: PurchaseService


static func attach(s: PurchaseService) -> ConnectWatch:
	var w := ConnectWatch.new()
	w.name = "ConnectWatch"
	w.service = s
	w.one_shot = true
	w.ignore_time_scale = true
	w.timeout.connect(w._on_limit)
	s.add_child(w)
	s.changed.connect(w._on_changed)
	return w


func _on_changed() -> void:
	if service.status != PurchaseService.Status.CONNECTING:
		stop()
	elif is_stopped() and is_inside_tree():
		start(LIMIT)


func _on_limit() -> void:
	if service.status == PurchaseService.Status.CONNECTING:
		service.connect_timed_out()
