class_name DeepSealLip
extends Node2D
## 깊은 옥새에 박힌 2D 몸(졸병)의 발 앞에 서는 흙 턱 (35): 2D 그림은 땅 밑을 못 가리니 정강이 앞을 흙으로 가린다.
## 몸의 자식이라 몸 바로 위에 그려지고 함께 사라진다. 새 그림 없이 색 붙인 삼각형, 그리기 한 번. 그림뿐.

const LIP := Color(0.62, 0.45, 0.25)
const SOIL := Color(0.3, 0.18, 0.09)
const N := 26
const TALL := 17.0  ## 턱의 높이 (px)

var wide := 40.0  # 구멍의 반 너비
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _index := PackedInt32Array()


func _ready() -> void:
	visible = false
	var turn := VfxRng.f() * 9.0
	for i in N + 1:
		var u := lerpf(-1.0, 1.0, float(i) / N)
		var bend := sqrt(maxf(1.0 - u * u, 0.0))
		var rag := 5.0 * sin(i * 2.3 + turn) + 3.0 * sin(i * 5.1 + turn * 2.0)
		var low := 0.4 * wide * bend
		var top := low - (TALL + rag) * minf(bend * 1.6, 1.0)
		var ys := [top, top + 3.0, maxf(low + 5.0, top + 3.0), low + 14.0 + rag * 0.5]
		var tones := [LIP, SOIL, SOIL.darkened(0.35), Color(SOIL.darkened(0.5), 0.0)]
		for r in 4:
			_points.append(Vector2(u * wide, ys[r]))
			_colors.append(Color(tones[r], tones[r].a * minf(bend * 3.0, 1.0)))
			if i > 0 and r < 3:
				var b := i * 4 + r
				_index.append_array([b - 4, b - 3, b, b - 3, b + 1, b])


## 몸이 박힌 만큼 올라온다.
func rise(k: float) -> void:
	visible = k > 0.02
	position = Vector2(0.0, 12.0 * (1.0 - k))
	modulate.a = minf(k * 1.6, 1.0)


func _draw() -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _index, _points, _colors)
