class_name StarBrush
extends RefCounted
## 성좌진 변형의 별 (32, 메인 12-26: 매끈한 여덟 갈래 도형이 오려 붙인 것 같다): 끝이 갈라진 붓 획 셋을 엇갈려 그은 별.
## 별마다 획의 길이·각도·자리가 조금씩 다르다 (seed로 정해져 떨리지 않는다). 별이 몇이든 그리기 한 번.

const ART := preload("res://assets/vfx/enemy/element/earth_stroke.png")  ## 금빛 몸, 먹 테, 한쪽 끝이 갈라진 획
const GOLD := Color(1.3, 1.16, 0.8)  ## 그림의 밝은 몸을 흰 금빛으로 (먹 테는 그대로 먹)
const LONG := [1.0, 0.8, 0.66]  ## 획 셋의 길이 (별 크기의 몫)
const THICK := 0.3  ## 그림 높이 = 획 길이의 이만큼 (그 안에서 획은 절반쯤)

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()


## 순수: seed 별의 i번째 획 (x = 각도, y = 길이 몫, z = 가운데서 비낀 몫).
static func stroke(i: int, which: float) -> Vector3:
	var r := fposmod(sin(which * 12.9898 + i * 78.233) * 43758.5453, 1.0)
	var q := fposmod(sin(which * 39.425 + i * 11.135) * 24634.6345, 1.0)
	return Vector3(which + PI * i / LONG.size() + (r - 0.5) * 0.45, LONG[i] * lerpf(0.86, 1.12, q), (r - 0.5) * 0.12)


## 별 하나: at(노드 기준), 크기(px), 납작한 몫 (바닥 원근), 별마다 다른 수.
func add(at: Vector2, px: float, flat: float, which: float, fade: float) -> void:
	if fade <= 0.0 or px <= 0.0:
		return
	var c := Color(GOLD, minf(fade, 1.0))
	for i in LONG.size():
		var s := stroke(i, which)
		var way := Vector2.from_angle(s.x)
		var half := way * px * s.y * 0.5
		var side := way.orthogonal() * px * s.y * THICK * 0.5
		var mid := way * px * s.z
		var squash := Vector2(1.0, flat)
		var n := _pts.size()
		_pts.append_array([at + (mid - half - side) * squash, at + (mid + half - side) * squash, at + (mid + half + side) * squash, at + (mid - half + side) * squash])
		_cols.append_array([c, c, c, c])
		_uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		_idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


func flush(c: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), ART.get_rid())
