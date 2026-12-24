class_name SnowPatch
extends RefCounted
## 덫을 숨긴 눈밭 (12-24): 뭉친 눈 무더기들을 셈으로 그린다 (그림 파일 없음). 눈밭의 너비 = 덫이 영웅을 알아채는 자리(lure)라, 눈을 밟고 서면 꾀는 것이다.
## 바닥 한 묶음(under) + 앞턱을 덮는 눈 한 묶음(over). 처음 한 번만 그린다.

const LOW := 0.68  ## 비스듬히 본 누운 정도
const SHADE := Color(0.22, 0.24, 0.31, 0.5)
const DIM := Color(0.75, 0.82, 0.88)
const LIT := Color(0.89, 0.93, 0.96)
const TOP := Color(0.95, 0.97, 0.985)
const HOLLOW := Color(0.64, 0.72, 0.81)

var _pts := PackedVector2Array()
var _cols := PackedColorArray()


static func under(on: CanvasItem, r: float, salt: int) -> void:
	var s := SnowPatch.new()
	s._heap(Vector2.ZERO, r * 1.16, r * LOW * 1.18, Color(LIT, 0.28), salt + 2)  # 얇게 흩날린 눈
	s._heap(Vector2(2, 7), r * 1.0, r * LOW * 1.02, SHADE, salt)
	s._heap(Vector2(0, 0), r * 0.98, r * LOW * 0.98, DIM, salt)
	s._heap(Vector2(-2, -5), r * 0.92, r * LOW * 0.88, LIT, salt)
	for i in 11:
		var a := TAU * i / 11.0 + 0.4 * _n(i, salt)
		s._lump(Vector2(cos(a), sin(a) * LOW) * r * (0.68 + 0.14 * _n(i, salt + 1)), r * (0.09 + 0.09 * _n(i, salt + 2)), salt + i)
	s._heap(Vector2(0, 3), r * 0.62, r * LOW * 0.56, HOLLOW, salt + 5)  # 파낸 자리
	for i in 7:  # 둘레에 흩어진 눈
		var a := TAU * i / 7.0 + _n(i, salt + 3)
		s._heap(Vector2(cos(a), sin(a) * LOW) * r * (1.06 + 0.12 * _n(i, salt + 4)), r * 0.045, r * 0.03, LIT, salt + i, 8)
	s._flush(on)


## 앞턱 위로 쌓인 눈 (덫 반지름 r). 덫이 튀면 이것이 날아간다.
static func over(on: CanvasItem, r: float, salt: int) -> void:
	var s := SnowPatch.new()
	for i in 6:
		var u := (i - 2.5) / 2.5
		if i == salt % 4 + 1:
			continue  # 여기로 톱니와 쇠가 드러난다
		s._lump(Vector2(u * r * 0.98 + 6.0 * (_n(i, salt) - 0.5), r * (0.56 - 0.44 * u * u)), r * (0.3 + 0.12 * _n(i, salt + 1)), salt + i)
	s._flush(on)


## 12-24 '진짜 물건': 흰 눈밭이 갈색 땅에 딱지처럼 얹혀 보였다 → 같은 덩이를 그 전장의 흙빛으로 (덫이 흙을 파고 앉은 것).
## 눈 색의 밝기만 읽어 전장 그늘 색 (어두운 곳) ~ 전장 빛을 받은 흙 (밝은 곳) 사이로 옮긴다. 진하기는 그대로.
const EARTH := Color(0.60, 0.47, 0.34)
static func soil(c: Color) -> Color:
	var lit := StageLook.light_now() * EARTH
	var t := clampf((c.get_luminance() - 0.25) / 0.72, 0.0, 1.0)
	var e := StageLook.shade_now().lerp(lit, t * t)
	return Color(e.r, e.g, e.b, c.a)


func _lump(at: Vector2, r: float, salt: int) -> void:
	_heap(at + Vector2(1, r * 0.3), r * 1.12, r * 0.62, DIM, salt, 14)
	_heap(at, r, r * 0.52, TOP, salt, 14)


## 가장자리가 울퉁불퉁하고 바깥 끝만 옅은 덩이.
func _heap(at: Vector2, rx: float, ry: float, c: Color, salt: int, n: int = 34) -> void:
	c = soil(c)
	var rim := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var k := 0.93 + 0.05 * sin(a * 3.0 + salt) + 0.035 * sin(a * 7.0 + salt * 2.1) + 0.02 * sin(a * 11.0 + salt * 0.7)
		rim.append(Vector2(cos(a) * rx, sin(a) * ry) * k)
	for i in n:
		var a := rim[i]
		var b := rim[(i + 1) % n]
		var thin := Color(c, 0.0)
		_pts.append_array([at, at + a * 0.94, at + b * 0.94, at + a * 0.94, at + a, at + b, at + a * 0.94, at + b, at + b * 0.94])
		_cols.append_array([c, c, c, c, thin, thin, c, thin, c])


func _flush(on: CanvasItem) -> void:
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), PackedInt32Array(range(_pts.size())), _pts, _cols)


static func _n(k: int, salt: int) -> float:
	return fposmod(sin(k * 12.9898 + salt * 78.233) * 43758.5453, 1.0)
