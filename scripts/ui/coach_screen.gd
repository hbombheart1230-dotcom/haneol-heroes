class_name CoachScreen
extends Control
## 조작 안내 화면(코치마크): 판이 시작될 때 처음 한 번(설정 "조작 안내 다시 보기"로 다시) 화면을 어둡게 하고 HUD 몇 곳을
## 밝혀 짧은 이름표로 가리키며, 끌기·톡·튕기기는 손가락 그림으로 보인다. 아무 데나 누르면 닫히고 판이 이어진다.
## 목록은 CoachMarkList(데이터), 자리는 CoachTargets(HUD 값에서). 한 손·오른쪽 엄지: 이름표는 밝힌 곳 위·아래에 둬서
## 오른쪽 아래 기술 자리를 가리지 않고, 글은 한국어 짧게 (붉은색 안 씀).

signal closed

const DIM := Color(0.03, 0.02, 0.02, 0.72)
const LABEL_TITLE_PX := 38
const LABEL_SUB_PX := 26
const LABEL_PAD := 18.0
const FOOTER_PX := 34
## 손가락 자리의 가로는 폰 폭(720) 기둥 안에서 센다: 폴드 펼침처럼 넓은 화면에서도 가운데 기둥에 모여 오른쪽 아래 기술 자리를 안 덮는다.
const REF_W := 720.0

var list: CoachMarkList
var controller: TouchController
## 기술 자리 (단추를 켰는지·단추 자리·크기): open()·매 프레임 controller에서 읽는다 (시험은 직접 정한다).
var button_enabled := false
var button_center := Vector2.ZERO
var button_radius := 0.0
var _was_paused := false
var _press_index := -1
var _t := 0.0


## HUD에 붙인다 (맨 위 층, 처음엔 숨김).
static func attach(hud: Control, touch: TouchController = null) -> CoachScreen:
	var c := CoachScreen.new()
	c.controller = touch
	hud.add_child(c)
	return c


func _ready() -> void:
	add_to_group(FrenzyFreeze.SCREENS)  # 광폭 멈춤이 이 화면이 열린 동안엔 풀지 않게
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 90
	hide()


func is_open() -> bool:
	return visible


## 열기: 판이 멈춘다 (닫으면 열기 전 상태로).
func open(p_list: CoachMarkList = null) -> void:
	if visible:  # 이미 열려 있으면 멈춤 상태를 다시 적지 않는다
		return
	list = p_list if p_list else CoachMarkList.get_default()
	if list == null or list.marks.is_empty():
		return
	sync_controller()
	_was_paused = get_tree().paused
	get_tree().paused = true
	_press_index = -1
	_t = 0.0
	show()
	queue_redraw()


func sync_controller() -> void:
	if controller:
		button_enabled = controller.skill_button_enabled
		button_center = controller.skill_button_center()
		button_radius = controller.skill_button_radius


## 화면 비율 자리 → 화면 좌표 (가로는 가운데 기둥 폭 REF_W 안).
func finger_pos(frac: Vector2) -> Vector2:
	var vp := _vp()
	return Vector2(vp.x * 0.5 + (frac.x - 0.5) * minf(vp.x, REF_W), vp.y * frac.y)


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = _was_paused
	get_tree().call_group(TouchController.GROUP, &"cancel_all")  # 멈춘 동안 뗀 손가락은 안 들어왔다 (18.2 보고)
	closed.emit()


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


## 아무 데나 눌렀다 떼면 닫힌다 (테스트에서 직접 부른다). 닫았으면 true.
func handle_touch(index: int, _pos: Vector2, pressed: bool) -> bool:
	if not visible:
		return false
	if pressed:
		_press_index = index
		return false
	if index != _press_index:
		return false
	_press_index = -1
	close()
	Feedback.ui()
	return true


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var used := false
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		used = handle_touch(t.index, t.position, t.pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		used = handle_touch(1000, m.position, m.pressed)
	get_viewport().set_input_as_handled()  # 열려 있는 동안 게임 입력으로 새지 않는다
	if used:
		queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


## 밝힐 곳(HUD 표시)들의 자리 (화면 크기에 맞게). HUD 표시마다 하나 — 알 수 없는 곳은 빈 Rect2 (이름표 순서가 밀리지 않게).
func hole_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if list == null:
		return out
	var vp := _vp()
	for m in list.marks:
		if m.kind != CoachMarkData.Kind.HUD:
			continue
		var r := CoachTargets.rect_of(m.target, vp, button_enabled, button_center, button_radius)
		out.append(r.grow(6.0) if r.size != Vector2.ZERO else Rect2())
	return out


## 그릴 구멍만 (빈 것 뺀).
func _real_holes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for h in hole_rects():
		if h.size != Vector2.ZERO:
			out.append(h)
	return out


## 화면에서 밝힌 곳을 뺀 어두운 칸들 (여러 구멍도 겹치지 않게 가로 띠로 나눈다).
static func dim_rects(vp: Vector2, holes: Array[Rect2]) -> Array[Rect2]:
	var ys := [0.0, vp.y]
	for h in holes:
		ys.append(clampf(h.position.y, 0.0, vp.y))
		ys.append(clampf(h.end.y, 0.0, vp.y))
	ys.sort()
	var out: Array[Rect2] = []
	for i in ys.size() - 1:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		if y1 - y0 < 0.5:
			continue
		var cuts := []
		for h in holes:
			if h.position.y < y1 and h.end.y > y0:
				cuts.append([clampf(h.position.x, 0.0, vp.x), clampf(h.end.x, 0.0, vp.x)])
		cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var x := 0.0
		for c in cuts:
			if c[0] > x:
				out.append(Rect2(x, y0, c[0] - x, y1 - y0))
			x = maxf(x, c[1])
		if x < vp.x:
			out.append(Rect2(x, y0, vp.x - x, y1 - y0))
	return out


## 이름표 크기 (제목·설명 중 넓은 쪽 + 안쪽 여백).
func label_size(m: CoachMarkData) -> Vector2:
	var tw := UiStyle.TITLE_FONT.get_string_size(Loc.t(m.title), HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_TITLE_PX).x
	var sw := 0.0
	var lines := Loc.t(m.sub).split("\n") if m.sub != "" else PackedStringArray()  # 작은 글은 여러 줄 가능 (12-21)
	for ln in lines:
		sw = maxf(sw, UiStyle.BODY_FONT.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SUB_PX).x)
	var h := LABEL_TITLE_PX + LABEL_PAD * 1.4 + (LABEL_SUB_PX + 8.0) * lines.size()
	return Vector2(maxf(tw, sw) + LABEL_PAD * 2.0, h)


## 이름표들의 자리 (밝힌 곳은 위·아래, 손가락은 손가락 아래). 목록 순서대로.
func label_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if list == null:
		return out
	var vp := _vp()
	var holes := hole_rects()
	var hi := 0
	for m in list.marks:
		var sz := label_size(m)
		if m.kind == CoachMarkData.Kind.HUD:
			out.append(CoachTargets.label_rect(holes[hi], vp, sz.x, sz.y, m.label_drop) if hi < holes.size() and holes[hi].size != Vector2.ZERO else Rect2())
			hi += 1
		else:
			var f := finger_pos(m.finger_at)
			out.append(CoachTargets.label_rect(Rect2(f - Vector2(46, 46), Vector2(92, 92)), vp, sz.x, sz.y))
	return out


## 아래 안내 글("화면을 누르면 시작합니다")의 자리: 위쪽 가운데 (영웅 묶음 오른쪽·톱니 왼쪽 사이, 아래 오른쪽 기술 자리와 안 겹침).
func footer_rect() -> Rect2:
	var vp := _vp()
	var w := (UiStyle.BODY_FONT.get_string_size(Loc.t(list.footer), HORIZONTAL_ALIGNMENT_LEFT, -1, FOOTER_PX).x if list else 0.0) + 8.0
	return Rect2((vp.x - w) * 0.5, 150.0, w, FOOTER_PX + 14.0)


func _draw() -> void:
	if list == null:
		return
	var vp := _vp()
	for r in dim_rects(vp, _real_holes()):
		draw_rect(r, DIM)
	for h in _real_holes():
		draw_rect(h, Color(UiStyle.GOLD, 0.8), false, 3.0)
	var rects := label_rects()
	for i in list.marks.size():
		var m := list.marks[i]
		if m.kind == CoachMarkData.Kind.GESTURE:
			_draw_finger(m, vp)
		_draw_label(m, rects[i])
	var fr := footer_rect()
	UiStyle.text(self, UiStyle.BODY_FONT, Vector2(fr.position.x, fr.end.y - 8.0), list.footer, FOOTER_PX, UiStyle.PAPER, fr.size.x)


func _draw_label(m: CoachMarkData, r: Rect2) -> void:
	if r.size == Vector2.ZERO:
		return
	UiStyle.panel(self, r, Color(UiStyle.LACQUER, 0.94), UiStyle.GOLD)
	UiStyle.text(self, UiStyle.TITLE_FONT, r.position + Vector2(LABEL_PAD, LABEL_PAD + LABEL_TITLE_PX * 0.8), m.title, LABEL_TITLE_PX, UiStyle.GOLD, -1, Color(0, 0, 0, 0.0), 0)
	var lines := Loc.t(m.sub).split("\n") if m.sub != "" else PackedStringArray()
	for i in lines.size():
		UiStyle.text(self, UiStyle.BODY_FONT, r.position + Vector2(LABEL_PAD, LABEL_PAD * 1.4 + LABEL_TITLE_PX + LABEL_SUB_PX * 0.85 + (LABEL_SUB_PX + 8.0) * i), lines[i], LABEL_SUB_PX, UiStyle.PAPER, -1, Color(0, 0, 0, 0.0), 0)


func _draw_finger(m: CoachMarkData, vp: Vector2) -> void:
	var f := finger_pos(m.finger_at)
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	draw_arc(f, 40.0 + 6.0 * pulse, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 5.0)
	draw_circle(f, 13.0, Color(1, 1, 1, 0.95))
	if m.arrow_to != Vector2.ZERO:
		var to := finger_pos(m.arrow_to)
		var d := (to - f).normalized()
		draw_line(f + d * 50.0, to, Color(UiStyle.GOLD, 0.95), 7.0)
		for s in [-0.5, 0.5]:
			draw_line(to, to - d.rotated(s) * 34.0, Color(UiStyle.GOLD, 0.95), 7.0)
