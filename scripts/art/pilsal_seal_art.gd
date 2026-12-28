class_name PilsalSealArt
extends RefCounted
## 필살 답 약점 도장 (모용희 얼음 '燕', 12-17). 12-24 '진짜 물건' 둘째 판: 납작한 푸른 원 → 얼음에 비스듬히 박혀 선 큰 돌 도장.
## 네모난 몸 (앞·옆·윗면 명암) + 위의 손잡이 새김 + 앞면에 옅게 빛나는 燕 + 박힌 자리를 두른 깨진 얼음. 새 그림 없이 있는 도장 그림의
## 조각 (먹빛 바탕, 글자, 얼음 테)을 면마다 입힌 그물 하나 (그리기 호출 하나 + 그늘 하나). 맞으면 흰빛으로 번쩍 (flash). 판정은 그대로.

const TEX := preload("res://assets/vfx/pilsal_ice_seal.png")
const WIDE := 3.1  ## 몸 폭 (몸 반지름 배)
const TALL := 3.6
const LEAN := -0.16  ## 기울기 (라디안, 왼쪽으로)
const DEPTH := Vector2(0.32, -0.2)  ## 옆면이 물러나는 쪽 (폭 1에)
const KNOB := Vector3(0.52, 0.2, 0.5)  ## 손잡이: 폭·높이·깊이 (몸의 몫)
const SUNK := 0.6  ## 밑이 묻힌 깊이 (몸 반지름 배)
const WASH := Rect2(0.16, 0.38, 0.1, 0.26)  ## 그림 속 글자 없는 푸른 바탕
const GLYPH := Rect2(0.25, 0.22, 0.55, 0.58)
const ICE_FRONT := Rect2(0.18, 0.83, 0.64, 0.16)  ## 얼음 테 (아래 호 = 앞, 위 호 = 뒤)
const ICE_BACK := Rect2(0.18, 0.01, 0.64, 0.16)
const TOP := 1.5  ## 면 밝기: 윗면·앞면·옆면 (빛은 왼쪽 위)
const FRONT := 0.95
const SIDE := 0.48
const GLOW := 0.3


static func draw(e: Enemy, r: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	paint(e, r, Color(1.6, 1.6, 1.6) if e.flash_left() > 0.0 else StageLook.light_now(), 1.0 + GLOW * (0.5 + 0.5 * sin(t * 4.0 + float(e.get_instance_id() % 7))))


## 도장 하나. pulse = 글자 밝기 (1 넘으면 살아 빛남 · 가짜는 어둡게, PilsalFakeSeal).
static func paint(e: CanvasItem, r: float, lit: Color, pulse: float) -> void:
	var w := r * WIDE
	var h := r * TALL
	var x := Vector2(cos(LEAN), sin(LEAN))
	var up := Vector2(sin(LEAN), -cos(LEAN))
	var deep := DEPTH * w
	var foot := Vector2(0, r * SUNK)
	PropShadow.blot(e, foot + Vector2(w * 0.3, 0), w * 0.8)
	var m := Mesh2.new()
	m.quad(foot + Vector2(-w * 0.85, -w * 0.3) + deep * 0.5, Vector2(w * 1.7, 0), Vector2(0, w * 0.42), ICE_BACK, lit)
	block(m, foot - x * w * 0.5, x * w, up * h, deep, lit)
	var kw := w * KNOB.x
	var kd := deep * KNOB.z
	block(m, foot + up * h + deep * 0.5 - kd * 0.5 - x * kw * 0.5, x * kw, up * h * KNOB.y, kd, lit)
	var g := w * 0.86
	m.quad(foot + up * (h * 0.56 + g * 0.53) - x * g * 0.5, x * g, -up * g * 1.06, GLYPH, Color(lit.r * pulse, lit.g * pulse, lit.b * pulse))
	m.quad(foot + Vector2(-w * 0.85, -w * 0.16), Vector2(w * 1.7, 0), Vector2(0, w * 0.42), ICE_FRONT, lit)
	m.flush(e, TEX)


## 상자 하나: 앞면 (a에서 across·rise) + 오른쪽 옆면 + 윗면.
static func block(m: Mesh2, a: Vector2, across: Vector2, rise: Vector2, deep: Vector2, lit: Color) -> void:
	m.quad(a + rise, across, -rise, WASH, shade(lit, FRONT))
	m.quad(a + across + rise, deep, -rise, WASH, shade(lit, SIDE))
	m.quad(a + rise + deep, across, -deep, WASH, shade(lit, TOP))


static func shade(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


## 그림 조각을 입힌 네모들을 한 번에 그리는 그물.
class Mesh2:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()

	## at = 왼쪽 위, right·down = 두 변, uv = 그림 조각.
	func quad(at: Vector2, right: Vector2, down: Vector2, uv: Rect2, col: Color) -> void:
		var k := pts.size()
		pts.append_array([at, at + right, at + right + down, at + down])
		uvs.append_array([uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)])
		cols.append_array([col, col, col, col])
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

	func flush(c: CanvasItem, tex: Texture2D) -> void:
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
