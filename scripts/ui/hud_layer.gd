class_name HudLayer
extends Control
## Hud 그림의 한 층 (Hud가 자식으로 붙인다). 층마다 다시 그리는 까닭이 따로라, 한 연출(경지 오름·물결 알림·무대 이름 등)이
## 매 틀 돌 때 그 층만 매 틀 다시 그린다. 전에는 Hud 하나라 그때마다 전체(PC 디버그 0.6~1.2ms)를 다시 그렸다.
## 다시 그리는 때: key가 바뀌면 바로, busy면 매 틀, 그 밖엔 초당 20번 (RedrawPace, 전과 같은 간격).

## 이 층을 그린다: func(c: CanvasItem)
var paint: Callable
## 바뀌면 바로 다시 그릴 값: func() -> Variant
var key: Callable
## 매 틀 다시 그릴 연출 중: func() -> bool
var busy: Callable
var _pace := RedrawPace.new()


static func make(layer_name: String, paint_fn: Callable, key_fn: Callable, busy_fn: Callable) -> HudLayer:
	var l := HudLayer.new()
	l.name = layer_name
	l.paint = paint_fn
	l.key = key_fn
	l.busy = busy_fn
	return l


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if _pace.due(delta, key.call(), busy.call()):
		queue_redraw()


func _draw() -> void:
	paint.call(self)
