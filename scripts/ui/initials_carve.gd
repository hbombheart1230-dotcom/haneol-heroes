class_name InitialsCarve
extends Control
## 이니셜 새기기 (오락실 으뜸 다섯, 사용자 12-08): 이긴 판이 그 전장·난이도의 다섯 안에 들면 결과 화면 기록 띠 아래에 뜬다.
## 초성 3자 (영어 화면은 영문): 글자 칸 윗쪽을 누르면 다음 글자, 아랫쪽은 앞 글자, 위아래로 밀어도 넘어간다 (엄지 하나). 오른쪽 "새기기"로 확인 — 붓 도장처럼 찍힌다.
## 처음 글자는 마지막 이니셜 (RunRecords.last_initials). 새기지 않고 나가도 그 이니셜로 기록은 남아 있다.

const H := 224.0  # 기준 화면 1280 높이에서 기록 띠(164) 아래 끝이 1260 안쪽 (칭호 줄 12-24)
const TILE := Vector2(96, 120)
const STEP_PX := 46.0  # 이만큼 밀면 한 글자
const TAP_SLOP := 14.0  # 이만큼 안 움직이고 떼면 누름 (윗쪽 = 다음, 아랫쪽 = 앞)
const STAMP_TIME := 0.45
const SEAL_INK := TitleSeal.INK  # 이김 먹빛 (어려움 주홍·지옥 금박은 TitleSeal.color)

var hud: Hud
var record: Dictionary = {}
var letters := PackedInt32Array([0, 0, 0])
var selected := 0
var carved := false
var _carve_t := 0.0
var _touch := -1
var _y0 := 0.0
var _moved := false
var _tile_i := -1
var _base := 0
var _on_button := false
## 이번 누름이 글자 칸에서 시작했나 (아니면 밀어도 글자가 안 바뀐다, 독립 검토).
var _on_tile := false


static func make(p_hud: Hud, r: Dictionary) -> InitialsCarve:
	var c := InitialsCarve.new()
	c.hud = p_hud
	c.record = r
	var ini := RunRecords.last_initials()
	for i in 3:
		c.letters[i] = maxi(RunRecords.alphabet().find(ini[i]), 0)  # 예전 영문 이름이면 첫 글자부터
	return c


func _ready() -> void:
	name = "InitialsCarve"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ch(i: int) -> String:
	var a := RunRecords.alphabet()
	return a[posmod(letters[i], a.length())]


func initials() -> String:
	var s := ""
	for i in 3:
		s += _ch(i)
	return s


## 띠 자리: 결과 기록 띠 아래.
func rect() -> Rect2:
	var b := ResultRecord.rect(ResultDrawer._panel(size))
	return Rect2(b.position.x, b.end.y + 12.0, b.size.x, H)


func tile_rect(i: int) -> Rect2:
	var r := rect()
	return Rect2(r.position.x + 36.0 + i * (TILE.x + 18.0), r.position.y + 96.0, TILE.x, TILE.y)


## "새기기" 단추 (오른쪽, 엄지 자리).
func button_rect() -> Rect2:
	var r := rect()
	return Rect2(r.end.x - 214.0, r.position.y + 112.0, 184.0, 88.0)


func shown() -> bool:
	return hud != null and hud.state != null and not hud.state.is_playing() and not hud.result_hold


func _process(delta: float) -> void:
	visible = shown()
	if carved and _carve_t < STAMP_TIME:
		_carve_t = minf(_carve_t + delta, STAMP_TIME)
	if visible:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not shown() or carved:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if handle_touch(t.index, t.position, t.pressed):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if handle_drag(d.index, d.position):
			get_viewport().set_input_as_handled()


## 누름·뗌 (시험에서 직접 부른다). 이 띠 안이면 true.
func handle_touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if carved:
		return false
	if pressed:
		if not rect().has_point(pos):
			return false
		_touch = index
		_on_button = button_rect().has_point(pos)
		_on_tile = false
		for i in 3:
			if tile_rect(i).grow(10.0).has_point(pos):
				selected = i
				_y0 = pos.y
				_base = letters[i]
				_on_tile = true
				_moved = false
				_tile_i = i
		return true
	if index != _touch:
		return false
	_touch = -1
	if _on_tile and not _moved and _tile_i >= 0 and absf(pos.y - _y0) < TAP_SLOP:  # 누름: 윗쪽 = 다음 글자, 아랫쪽 = 앞 글자
		step_letter(_tile_i, 1 if pos.y < tile_rect(_tile_i).get_center().y else -1)
	_on_tile = false
	if _on_button and button_rect().has_point(pos):
		carve()
	_on_button = false
	return true


## 위로 밀면 다음 글자, 아래로 밀면 앞 글자 (STEP_PX마다 한 글자).
func handle_drag(index: int, pos: Vector2) -> bool:
	if index != _touch or not _on_tile or carved:
		return false
	if absf(pos.y - _y0) >= TAP_SLOP:
		_moved = true
	letters[selected] = posmod(_base + roundi((_y0 - pos.y) / STEP_PX), RunRecords.alphabet().length())
	return true


func step_letter(i: int, d: int) -> void:
	selected = i
	letters[i] = posmod(letters[i] + d, RunRecords.alphabet().length())
	if Feedback.instance:
		Feedback.ui()


func carve() -> void:
	if carved:
		return
	carved = true
	_carve_t = 0.0
	RunRecords.carve(record.get("stage", &""), int(record.get("level", 0)), int(record.get("rank", -1)), initials())
	GameSettings.save_settings()
	if Feedback.instance:
		Feedback.ui()


func _draw() -> void:
	var r := rect()
	UiStyle.panel(self, r, UiStyle.LACQUER, UiStyle.GOLD)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y + 44),
		Loc.t("으뜸 다섯 %d위 · 이름 새기기") % (int(record.get("rank", 0)) + 1), 30, UiStyle.GOLD, r.size.x)
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 72),
		"새겼다" if carved else "글자 윗쪽을 누르면 다음, 아랫쪽은 앞 · 밀어도 된다", 22, Color(UiStyle.PAPER, 0.85), r.size.x)
	var k := 1.0 - pow(1.0 - _carve_t / STAMP_TIME, 3.0) if carved else 0.0
	for i in 3:
		_tile(i, k)
	if carved:
		if _carve_t < STAMP_TIME * 0.6:  # 찍히는 순간 먹 튐
			Ink.splash(self, button_rect().get_center(), 40.0 * (1.0 + k), Color(SEAL_INK, 0.6 * (1.0 - k)), 3.0)
	else:
		UiStyle.button(self, button_rect(), "새기기", 34, _on_button)


func _tile(i: int, k: float) -> void:
	var t := tile_rect(i)
	var ch := _ch(i)
	if carved:  # 붓 도장: 먹 번짐 판 위 금빛 글자, 크게 찍혀 제자리로
		var s := lerpf(1.6, 1.0, k)
		var c := t.get_center()
		InkPaint.wash(self, c, TILE.x * 0.62 * s, Color(TitleSeal.color(int(record.get("level", 0))), k))
		InkPaint.ring(self, c, TILE.x * 0.6 * s, Color(UiStyle.GOLD, 0.9 * k))
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(t.position.x - 20, c.y + 26 * s), ch, int(72 * s), Color(UiStyle.GOLD, k),
			TILE.x + 40)
		return
	var sel := i == selected
	UiStyle.press_panel(self, t, sel and _touch >= 0 and not _on_button, UiStyle.GOLD if sel else UiStyle.GOLD_DIM)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(t.position.x, t.position.y + 88), ch, 72, UiStyle.PAPER if sel else Color(UiStyle.PAPER, 0.7),
		t.size.x)
	var c := t.get_center()  # 위아래 붓 꺾쇠: 모든 칸에 (누르거나 밀면 바뀐다는 단서)
	for sg in [-1.0, 1.0]:
		var tip := Vector2(c.x, c.y + sg * (TILE.y * 0.5 + 16.0))
		var al := 0.9 if sel else 0.55
		Ink.stroke(self, tip + Vector2(-14, -sg * 8.0), tip, 5.0, Color(UiStyle.GOLD, al))
		Ink.stroke(self, tip, tip + Vector2(14, -sg * 8.0), 5.0, Color(UiStyle.GOLD, al))
