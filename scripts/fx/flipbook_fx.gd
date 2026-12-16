class_name FlipbookFx
extends Node2D
## 붓 물보라 넘김 그림 (시험 12-16 안 다): 한 장 그림(칸 cols×rows)을 fps로 한 번 넘기고 사라진다. 그리기 1.
## 층은 ImpactExtras가 정한다 (적 아래). 시간은 _process (멈춤·느린 시간 그대로).

var sheet: Texture2D
var cols: int = 4
var rows: int = 3
var fps: float = 30.0
var size: float = 190.0
var color: Color = Color.WHITE
var _t: float = 0.0


static func make(d: ImpactExtrasData) -> FlipbookFx:
	var f := FlipbookFx.new()
	f.sheet = d.flip_sheet
	f.cols = maxi(d.flip_cols, 1)
	f.rows = maxi(d.flip_rows, 1)
	f.fps = d.flip_fps
	f.size = d.flip_size
	f.color = d.flip_color
	f.rotation = randf() * TAU  # 칸마다 같은 모양이 겹쳐 보이지 않게
	return f


func frame_count() -> int:
	return cols * rows


func frame() -> int:
	return int(_t * fps)


func _process(delta: float) -> void:
	_t += delta
	if frame() >= frame_count():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var i := mini(frame(), frame_count() - 1)
	var cw := sheet.get_width() / float(cols)
	var ch := sheet.get_height() / float(rows)
	var src := Rect2((i % cols) * cw, (i / cols) * ch, cw, ch)
	draw_texture_rect_region(sheet, Rect2(-Vector2.ONE * size * 0.5, Vector2.ONE * size), src, color)
