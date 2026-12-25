class_name FormNameBrush
extends Control
## 변형·짝패를 고른 직후, 판이 아직 멈춰 있고 어두운 동안 패가 있던 자리에 그 이름이 붓글씨로 한 번 써진다 (32).
## 어둠이 걷힐 때 이름도 함께 사라지고 done: 그다음에야 싸움이 다시 움직인다 (SealChoice) — 적 예고와 겹칠 일이 없다.
## 화면을 누르면 바로 넘어간다. 크기·시간은 FormPairUiData.

signal done

const OUTLINE := 12
## 결이 보이는 회색 붓 획 (왼쪽 마른 갈라짐, 오른쪽 가는 끝): 등급 색을 곱한다.
const STROKE := preload("res://assets/vfx/enemy/element/iron_stroke.png")

var text: String = ""
## 뒤 판을 가리는 어둠 (패 화면의 것을 그대로 잇는다).
var dim := 0.0
var tint := Color.WHITE
var _t := 0.0
var _size_px := 1
var _fit_w := -1.0
var _clip: Control
var _pen: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.fill(self)
	_clip = Control.new()  # 글자는 붓이 지나간 데까지만
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_pen = Control.new()
	_pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen.draw.connect(_draw_name)
	_clip.add_child(_pen)
	hide()


func write(p_text: String, p_dim: float, p_tint: Color) -> void:
	text = p_text
	dim = p_dim
	tint = p_tint
	_t = 0.0
	_fit_w = -1.0
	show()
	step(0.0)


## 지금 쓰는 중인가.
func busy() -> bool:
	return text != ""


## 거둔다 (done 없이: 판이 끝나 패 화면째 닫힐 때).
func stop() -> void:
	text = ""
	hide()


## 바로 끝낸다.
func skip() -> void:
	if busy():
		stop()
		done.emit()


func _process(delta: float) -> void:
	if busy() and visible:  # 설정이 덮은 동안 (SettingsCover)은 기다린다: 밑에서 끝나면 멈춤이 엉킨다
		step(delta / maxf(Engine.time_scale, 0.001))  # 늘 실제 시간으로 (UpgradeCards와 같음)


func step(real_delta: float) -> void:
	var d := FormPairUiData.get_default()
	_t += real_delta
	if _t >= d.name_write + d.name_hold + d.name_out:
		skip()
		return
	var r := _band()
	_clip.size = Vector2(r.position.x + r.size.x * written() - _px() * 0.6 * (1.0 - written()), size.y)  # 글자는 붓끝 바로 뒤까지
	queue_redraw()
	_pen.queue_redraw()


## 쓰는 동안 모든 누름을 먹고, 누르면 넘어간다.
func _input(event: InputEvent) -> void:
	if not busy() or not visible or not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not event is InputEventScreenDrag and event.is_pressed():
		skip()


## 써진 몫 0~1, 진하기 0~1.
func written() -> float:
	return 1.0 - pow(1.0 - clampf(_t / maxf(FormPairUiData.get_default().name_write, 0.01), 0.0, 1.0), 2.0)


func alpha() -> float:
	var d := FormPairUiData.get_default()
	return clampf((d.name_write + d.name_hold + d.name_out - _t) / maxf(d.name_out, 0.01), 0.0, 1.0)


func _px() -> int:
	if _fit_w != size.x:  # 쓸 때와 화면 폭이 바뀔 때만 잰다
		_fit_w = size.x
		_size_px = fit(text, size.x)
	return _size_px


## 이름 글자 크기: 화면 폭 w의 0.8 안에 (한국어도).
static func fit(name: String, w: float) -> int:
	var px := FormPairUiData.get_default().name_px
	var wide := UiStyle.TITLE_FONT.get_string_size(Loc.t(name), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return px if w <= 0.0 or wide <= w * 0.8 else maxi(floori(px * w * 0.8 / wide), 1)


## 먹 획 자리: 글자 아래쪽을 지나 좌우로 조금 더 나간다.
func _band() -> Rect2:
	var d := FormPairUiData.get_default()
	var px := _px()
	var w := minf(UiStyle.TITLE_FONT.get_string_size(Loc.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px * d.name_ink_over * 2.0, size.x)
	return Rect2((size.x - w) * 0.5, size.y * d.name_y + px * (d.name_ink_y - d.name_ink * 0.5), w, px * d.name_ink)


func _draw() -> void:
	if not busy():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, dim * alpha()))
	var r := _band()
	r.size.x *= written()  # 획이 통째로 자라난다: 쓰는 중에도 양 끝이 잘리지 않는다
	draw_texture_rect(STROKE, r, false, Color(tint * FormPairUiData.get_default().name_stroke_lift, alpha()))


func _draw_name() -> void:
	if not busy():
		return
	var px := _px()
	UiStyle.text(_pen, UiStyle.TITLE_FONT, Vector2(0, size.y * FormPairUiData.get_default().name_y + px * 0.36), text, px, Color(UiStyle.PAPER, alpha()), size.x,
		Color(0, 0, 0, 0.9 * alpha()), OUTLINE)
