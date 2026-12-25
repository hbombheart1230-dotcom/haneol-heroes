class_name StarBrush
extends RefCounted
## 성좌진 변형의 별 (32, 메인 12-26: 매끈한 여덟 갈래 도형이 오려 붙인 것 같다): 한쪽 끝이 갈라진 붓 획 넷을 엇갈려 그은 별.
## 별마다 획의 길이·각도·자리가 조금씩 다르다 (which로 정해져 떨리지 않는다). 가운데는 흰빛, 끝은 금빛, 밑에 가는 먹. 별이 몇이든 그리기 한 번.

const ART := StarTail.ART  ## 한쪽은 갈라지고 한쪽은 뾰족한 붓 획 (별빛 줄과 같은 붓)
const HOT := Color(1.0, 0.99, 0.92)
const GOLD := Color(1.0, 0.82, 0.32)
const TIP := Color(0.95, 0.66, 0.18)
const INK := Color(0.16, 0.08, 0.02, 0.75)
const LONG := [1.0, 0.9, 0.58, 0.5]  ## 획 넷의 길이 (별 크기의 몫)
const TURN := [0.0, 0.5, 0.25, 0.75]  ## 획 넷의 각도 (반 바퀴의 몫): 긴 둘이 엇갈리고 짧은 둘이 그 사이
const THICK := 0.105  ## 획 굵기 (별 크기의 몫)
const CUTS := 6

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()


## 순수: which 별의 i번째 획 (x = 각도, y = 길이 몫, z = 가운데서 비낀 몫, w = 굵기 배).
static func stroke(i: int, which: float) -> Vector4:
	var r := fposmod(sin(which * 12.9898 + i * 78.233) * 43758.5453, 1.0)
	var q := fposmod(sin(which * 39.425 + i * 11.135) * 24634.6345, 1.0)
	return Vector4(which + PI * TURN[i] + (r - 0.5) * 0.3 + (PI if i % 2 else 0.0), LONG[i] * lerpf(0.86, 1.12, q), (r - 0.5) * 0.14, 0.8 + 0.5 * r)


## 별 하나: at(노드 기준), 크기(px), 납작한 몫 (바닥 원근), 별마다 다른 수. 획 모두의 먹을 먼저, 빛을 그 위에.
func add(at: Vector2, px: float, flat: float, which: float, fade: float) -> void:
	if fade <= 0.0 or px <= 0.0:
		return
	for ink: bool in [true, false]:
		for i in LONG.size():
			_line(at, px, flat, stroke(i, which), minf(fade, 1.0), ink)


func _line(at: Vector2, px: float, flat: float, s: Vector4, fade: float, ink: bool) -> void:
	var way := Vector2.from_angle(s.x)
	var side := way.orthogonal() * px * THICK * s.w * 0.5 * (1.45 if ink else 1.0)
	var from := _pts.size()
	for k in CUTS:
		var f := float(k) / (CUTS - 1)
		var out := absf(f - 0.5) * 2.0
		var c := INK if ink else (HOT.lerp(GOLD, out / 0.45) if out < 0.45 else GOLD.lerp(TIP, (out - 0.45) / 0.55))
		c.a *= fade
		var mid := way * px * (s.z + s.y * (f - 0.5) * (1.03 if ink else 1.0))
		var w := side * lerpf(0.4, 1.0, minf(f / 0.45, 1.0))  # 갈라진 끝은 좁게 (빗자루가 되지 않게)
		_pts.append_array([at + (mid - w) * Vector2(1.0, flat), at + (mid + w) * Vector2(1.0, flat)])
		_cols.append_array([c, c])
		_uvs.append_array([Vector2(f, 0), Vector2(f, 1)])
		if k > 0:
			var n := from + k * 2
			_idx.append_array([n - 2, n - 1, n, n - 1, n + 1, n])


func flush(c: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), ART.get_rid())
