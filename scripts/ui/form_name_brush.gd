class_name FormNameBrush
extends Control
## 변형·짝패를 고르고 싸움으로 돌아갈 때 그 이름이 붓글씨로 한 번 짧게 써진다 (32). 다른 패 화면이 이어 뜨면 닫힐 때까지 기다린다.
## 입력을 막지 않는다. 밑에 적 예고가 있으면 먹은 걷히고 글자도 옅어진다 (TellUnderUi). 크기·시간은 FormPairUiData.

const OUTLINE := 12

var text: String = ""
var _t := 0.0
## 예고 위에서 옅어진 정도 (1 = 그대로).
var _dim := 1.0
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


func write(p_text: String) -> void:
	text = p_text
	_t = 0.0
	_dim = 1.0


## 지금 쓰는 중인가.
func busy() -> bool:
	return text != ""


func _process(delta: float) -> void:
	if text == "" or (is_inside_tree() and get_tree().paused):
		if _clip.visible:
			_clip.visible = false
			queue_redraw()
		return
	step(delta / maxf(Engine.time_scale, 0.001))


func step(real_delta: float) -> void:
	var d := FormPairUiData.get_default()
	_t += real_delta
	if _t >= d.name_write + d.name_hold + d.name_out:
		text = ""
	_clip.visible = text != ""
	var r := _band()
	_dim = move_toward(_dim, TellUnderUi.alpha_for(self, r), real_delta / maxf(d.name_dim_time, 0.01))
	_clip.size = Vector2(r.position.x + r.size.x * written() - _px() * 0.6 * (1.0 - written()), size.y)  # 글자는 붓끝 바로 뒤까지
	queue_redraw()
	_pen.queue_redraw()


## 써진 몫 0~1, 진하기 0~1.
func written() -> float:
	return 1.0 - pow(1.0 - clampf(_t / maxf(FormPairUiData.get_default().name_write, 0.01), 0.0, 1.0), 2.0)


func alpha() -> float:
	var d := FormPairUiData.get_default()
	return clampf((d.name_write + d.name_hold + d.name_out - _t) / maxf(d.name_out, 0.01), 0.0, 1.0)


func _px() -> int:
	return UiStyle.fit_px(UiStyle.TITLE_FONT, text, FormPairUiData.get_default().name_px, size.x * 0.8)


## 먹 획 자리: 글자 아래쪽을 지나 좌우로 조금 더 나간다.
func _band() -> Rect2:
	var d := FormPairUiData.get_default()
	var px := _px()
	var w := minf(UiStyle.TITLE_FONT.get_string_size(Loc.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px * d.name_ink_over * 2.0, size.x)
	return Rect2((size.x - w) * 0.5, size.y * d.name_y + px * (d.name_ink_y - d.name_ink * 0.5), w, px * d.name_ink)


func _draw() -> void:
	if text == "" or not _clip.visible:
		return
	var r := _band()
	var k := written()
	var tex := InkPaint.STROKE
	var ts := tex.get_size()
	for grow: float in [1.0, 0.7]:  # 두 번 겹쳐 가운데를 짙게
		var h := r.size.y * grow
		draw_texture_rect_region(tex, Rect2(r.position.x, r.get_center().y - h * 0.5, r.size.x * k, h), Rect2(ts.x * (1.0 - k), 0, ts.x * k, ts.y), Color(UiStyle.INK, 0.7 * alpha() * _dim))


func _draw_name() -> void:
	if text == "":
		return
	var px := _px()
	var a := alpha() * maxf(_dim, FormPairUiData.get_default().name_dim_floor)
	UiStyle.text(_pen, UiStyle.TITLE_FONT, Vector2(0, size.y * FormPairUiData.get_default().name_y + px * 0.36), text, px, Color(UiStyle.PAPER, a), size.x,
		Color(0, 0, 0, 0.9 * a), OUTLINE)
