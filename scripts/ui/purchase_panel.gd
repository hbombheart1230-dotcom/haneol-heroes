class_name PurchasePanel
extends Control
## 전체판 열기 창 (전장 고르기 위에 얹는다): 무엇이 열리는지, 가격, [사기] [구매 복원] [닫기].
## 터치는 StageSelect가 열려 있는 동안 여기로 넘긴다 (handle_touch). 가격은 Play가 돌려준 글, 없으면 규칙 데이터의 대체 글.

signal closed
## 조건이 남은 채 샀다: 창이 닫히고 line(무엇을 이기면 열리는지)을 알린다.
signal bought_waiting(line: String)


const BUY := 0
const RESTORE := 1
const CLOSE := 2
const BTN_H := 96.0
const WAIT_H := 100.0  # 조건 두 줄이 있을 때 창이 늘어나는 높이
const WAIT_PX := 36  # 목록 글보다 확실히 크게 (12-22 그림 검토; 조건이 있으면 목록은 LIST_WAIT_PX)
const LIST_WAIT_PX := UiStyle.BODY_PX
const PRICE_PX := 30  # 살 사람이 먼저 찾는 값 줄은 목록 글(24·28)보다 크게 (main 12-23)
const PRICE_ROW := 40.0
const ROW := 40.0
## 사면 열리는 것 다섯 줄 (스토어 글의 전체판 묶음과 맞출 것).
const LINES := ["나머지 영웅의 뒤 전장", "원정 (다른 영웅의 전장)", "어려움 · 지옥", "끝없는 싸움 · 적장 사냥", "네 영웅을 바로 고르기"]
const PICK_LINE := 4  # 이 줄은 아직 세 영웅이 안 열린 사람에게만 (main 12-29: 이미 가진 것을 팔지 않는다)
const TEST_NOTE := "시험용: 돈이 나가지 않습니다"

var service: PurchaseService
var reason: String = ""
var condition: String = ""
var after_buy: String = ""
## 이번에 연 창의 줄 (열 때 정한다: 떠 있는 채 사도 창이 줄지 않게).
var lines: Array = LINES
var _press: int = -1
var _press_index: int = -1
var _trial: TrialPurchaseService


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## waiting = 조건 글 (비면 조건 채움), after = 산 직후 조건이 남았을 때 아래 줄에 할 말.
func open(why: String = "", waiting: String = "", after: String = "") -> void:
	reason = Loc.t(why)  # 화면 글 언어로 (Codex 18.3)
	condition = Loc.t(waiting)
	after_buy = after
	lines = lines_now()
	if PurchaseLockTest.on():
		service = _new_trial()  # 진짜 창구를 갈아 끼움 (돈이 나가지 않는다)
	show()
	if service:
		service.notice = ""  # 지난번 창의 결과 글은 남기지 않는다
		if not service.changed.is_connected(_on_changed):
			service.changed.connect(_on_changed)
		if service.status == PurchaseService.Status.UNAVAILABLE:
			service.reconnect()  # 연결에 실패했던 뒤라면 창을 열 때 다시 시도
	queue_redraw()


static func lines_now() -> Array:
	var out := LINES.duplicate()
	if not HeroUnlock.enforcing():
		out.remove_at(PICK_LINE)
	return out


## 시험 구매 창구는 열 때마다 새로 (앞 시험의 글·상태가 남지 않게).
func _new_trial() -> TrialPurchaseService:
	if _trial:
		_trial.queue_free()  # 연 채로 다시 연 경우
	_trial = TrialPurchaseService.new()
	_trial.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_trial)
	_trial.start()
	return _trial


func _on_changed() -> void:
	queue_redraw()
	if visible and after_buy != "" and FullUnlock.owned():
		var line := after_buy
		after_buy = ""
		close()
		bought_waiting.emit(line)


func close() -> void:
	hide()
	if _trial:  # 닫힌 시험 창구는 남기지 않는다 (복귀 알림을 받지 않게)
		_trial.queue_free()
		_trial = null
		service = null
	closed.emit()


func _vp() -> Vector2:
	return get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)


func panel_rect() -> Rect2:
	var vp := _vp()
	var h := 592.0 + ROW * lines.size() + (WAIT_H if condition != "" else 0.0)  # 셋째 줄과 가격 줄이 겹치지 않는 높이 (12-22 그림)
	h += PRICE_ROW * (price_rows(vp.x - 72).size() - 1)  # 값 줄이 두 줄이면 (영어)
	return Rect2(36, vp.y * 0.5 - h * 0.5, vp.x - 72, h)


func button_rect(which: int) -> Rect2:
	var p := panel_rect()
	var w := p.size.x - 64.0
	match which:
		BUY:
			return Rect2(p.position.x + 32, p.end.y - 330.0, w, 112.0)
		RESTORE:
			return Rect2(p.position.x + 32, p.end.y - 196.0, (w - 16.0) * 0.5, BTN_H)
	return Rect2(p.position.x + 32 + (w + 16.0) * 0.5, p.end.y - 196.0, (w - 16.0) * 0.5, BTN_H)


func _which_at(pos: Vector2) -> int:
	for b in [BUY, RESTORE, CLOSE]:
		if button_rect(b).has_point(pos):
			return b
	return -1


## 터치 처리 (StageSelect가 넘겨 준다). 창이 열려 있으면 항상 true (아래 화면으로 새지 않게).
func handle_touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if not visible:
		return false
	if pressed:
		_press_index = index
		_press = _which_at(pos)
		queue_redraw()
		return true
	if index != _press_index:
		return true
	var w := _which_at(pos)
	var was := _press
	_press = -1
	_press_index = -1
	queue_redraw()
	if w == -1 or w != was:
		if w == -1 and not panel_rect().has_point(pos):
			close()  # 창 밖을 누르면 닫는다
		return true
	_act(w)
	return true


func _act(which: int) -> void:
	match which:
		BUY:
			if service:
				service.buy()
		RESTORE:
			if service:
				service.restore()
		CLOSE:
			close()
	Feedback.ui()


## 조건 줄 글자 크기: 폭을 넘으면 줄인다 (영웅·전장 이름이 긴 원정·영어).
func _fit(s: String, width: float) -> int:
	var px := WAIT_PX
	while px > UiStyle.NOTE_PX and UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px


## 맨 아래 상태 줄 글자 크기: 결과 글은 크게, 폭을 넘으면 줄인다.
func status_px(width: float) -> int:
	return mini(_fit(status_line(), width), 30 if has_notice() else UiStyle.BODY_PX)


func price_line() -> String:
	var price := service.price_text if service and service.price_text != "" else ""
	var head := "전체판 값" if condition != "" else "한 번만 사면 모두 열립니다"  # 조건이 남으면 '바로 모두 열림'으로 읽히지 않게
	if price != "":
		return "%s · %s" % [Loc.t(head), price]
	if condition != "":
		return ""  # 값 없이 "전체판 값"만 덩그러니 남지 않게
	return Loc.t(head)  # Play가 값을 주기 전에는 값 글을 보이지 않는다 (출시 기념가·원래 값 대체 글은 실제 상품과 달라 뺌)


## 값 줄: 한 줄에 안 들어가면(영어) 머리말과 값을 두 줄로.
func price_rows(width: float) -> PackedStringArray:
	var line := price_line()
	if UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, PRICE_PX).x <= width - 24.0:
		return PackedStringArray([line])
	var cut := line.split(" · ", true, 1)
	return PackedStringArray([cut[0], cut[1].left(1).to_upper() + cut[1].substr(1)]) if cut.size() == 2 else PackedStringArray([line])


func status_line() -> String:
	return Loc.t(_status_key())  # 화면 글 언어로 (Codex 18.3)


## 구매 복원·사기의 결과 글이 떠 있나 (크고 밝게 그린다).
func has_notice() -> bool:
	return service != null and (service.restoring or service.notice != "")


func _status_key() -> String:
	if has_notice():
		return PurchaseService.FINDING if service.restoring else service.notice
	if FullUnlock.owned():
		return "전체판이 열려 있습니다"
	if service == null:
		return "스토어에 연결하는 중입니다"
	match service.status:
		PurchaseService.Status.CONNECTING:
			return service.message if service.message != "" else "구매 정보를 불러오는 중입니다…"
		PurchaseService.Status.BUYING:
			return "구매를 처리하는 중입니다…"
		PurchaseService.Status.UNAVAILABLE:
			return service.message if service.message != "" else "지금은 구매할 수 없습니다"
	return service.message


func _draw() -> void:
	if not visible:
		return
	var vp := _vp()
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.78))
	var p := panel_rect()
	UiStyle.panel(self, p, UiStyle.LACQUER, UiStyle.GOLD)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(p.position.x, p.position.y + 80), "전체판 열기", UiStyle.fit_px(UiStyle.TITLE_FONT, "전체판 열기", 58, p.size.x - 24.0, 36), UiStyle.GOLD, p.size.x)
	UiStyle.gold_rule(self, Vector2(p.get_center().x, p.position.y + 104), p.size.x * 0.3)
	if reason != "":
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(p.position.x, p.position.y + 148), reason, UiStyle.fit_px(UiStyle.BODY_FONT, reason, UiStyle.BODY_PX, p.size.x - 24.0), Color(UiStyle.PAPER, 0.85),
			p.size.x, Color(0, 0, 0, 0.6), 3)
	var top := p.position.y + 214.0
	if condition != "":
		var rows := condition.split("\n")
		for i in rows.size():
			var px := _fit(rows[i], p.size.x - 32.0)
			UiStyle.text(self, UiStyle.BODY_FONT, Vector2(p.position.x + 16, p.position.y + 198 + i * 46), rows[i], px, UiStyle.GOLD,
				p.size.x - 32.0, Color(0, 0, 0, 0.6), 4)
		top += WAIT_H
	for i in lines.size():
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(p.position.x + 64, top + i * ROW), "· " + Loc.t(lines[i]), UiStyle.fit_px(UiStyle.BODY_FONT, "· " + Loc.t(lines[i]), LIST_WAIT_PX if condition != "" else 28, p.size.x - 96.0),
			UiStyle.PAPER, p.size.x - 96, Color(0, 0, 0, 0.6), 3)
	var price := price_rows(p.size.x)  # 사기 단추 바로 위
	var y := p.end.y - 346.0
	for i in price.size():
		var row := price[price.size() - 1 - i]
		var px := PRICE_PX if i == 0 else 24
		while px > UiStyle.NOTE_PX and UiStyle.BODY_FONT.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > p.size.x - 24.0:
			px -= 1
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(p.position.x, y), row, px, UiStyle.GOLD, p.size.x, Color(0, 0, 0, 0.6), 4)
		y -= PRICE_ROW
	if PurchaseLockTest.on():  # 값 줄 위에 작게
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(p.position.x, y), Loc.t(TEST_NOTE), UiStyle.NOTE_PX, Color(UiStyle.PAPER, 0.85), p.size.x,
			Color(0, 0, 0, 0.6), 3)
	UiStyle.button(self, button_rect(BUY), "전체판 사기" if not FullUnlock.owned() else "열려 있음", 44, _press == BUY)
	UiStyle.button(self, button_rect(RESTORE), "구매 복원", UiStyle.fit_px(UiStyle.TITLE_FONT, "구매 복원", UiStyle.BUTTON_PX, (button_rect(RESTORE).size.x - 24.0) / 0.85, 29), _press == RESTORE)
	UiStyle.button(self, button_rect(CLOSE), "닫기", 34, _press == CLOSE)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(p.position.x + 16, p.end.y - 40), status_line(), status_px(p.size.x - 32.0),
		UiStyle.GOLD if has_notice() else Color(UiStyle.PAPER, 0.85), p.size.x - 32.0, Color(0, 0, 0, 0.6), 3)
