class_name SetPieceStroke
extends Resource
## 역사 장면이 화면을 쓰는 길 하나 (33): 획의 머리가 from_u에 첫 점을 떠나 to_u에 끝 점에 닿고, 그 자리에 선 졸병은 획이 닿는 때에 쓰러진다.
## 판정(SetPieceSweep)과 그림이 같은 길을 읽는다: 그림은 head(u, 화면)·at(몫, 화면)으로 머리와 지나온 자리를 얻는다.
## 자리는 화면 몫 (0,0 = 왼쪽 위, 1,1 = 오른쪽 아래, 밖도 됨). 때 u는 AllyShow와 같다 (큰 타 = 0, 앞은 음수).

@export var points: PackedVector2Array = PackedVector2Array([Vector2(0.5, 1.1), Vector2(0.5, -0.1)])
@export var from_u: float = -0.9
@export var to_u: float = -0.1
@export var smooth: bool = true  ## 점 사이를 둥글게 잇는다 (거짓이면 곧은 줄)
@export var spread: float = 0.0  ## 획에서 옆으로 퍼지는 시간 (초 / 화면 폭 하나): 0이면 획과 나란한 줄 전체가 한꺼번에
@export var reach: float = 0.0  ## 획에서 이만큼(화면 폭 몫) 안만 맡는다 (0 = 끝없이). 아무 획도 안 맡는 자리는 큰 타에.

var _curve: Curve2D
var _size := Vector2.ZERO


## 화면 크기에 맞춘 길 (px, 화면 왼쪽 위 기준).
func curve(size: Vector2) -> Curve2D:
	if _curve == null or _size != size:
		_curve = Curve2D.new()
		_size = size
		for i in points.size():
			var bend := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * size / 6.0 if smooth else Vector2.ZERO
			_curve.add_point(points[i] * size, -bend, bend)
	return _curve


## 머리가 간 몫 (0~1).
func ratio(u: float) -> float:
	return clampf((u - from_u) / maxf(to_u - from_u, 0.001), 0.0, 1.0)


func at(t: float, size: Vector2) -> Vector2:
	var c := curve(size)
	return c.sample_baked(t * c.get_baked_length(), true)


func head(u: float, size: Vector2) -> Vector2:
	return at(ratio(u), size)


## 획에서 p 쪽으로 (바로 위면 0).
func away(p: Vector2, size: Vector2) -> Vector2:
	var c := curve(size)
	return (p - c.sample_baked(c.get_closest_offset(p), true)).normalized()


## 화면 자리 p(px, 왼쪽 위 기준)에 획이 닿는 때 (맡지 않는 자리 = INF).
func land_u(p: Vector2, size: Vector2) -> float:
	var c := curve(size)
	var off := c.get_closest_offset(p)
	var far := c.sample_baked(off, true).distance_to(p) / size.x
	if reach > 0.0 and far > reach:
		return INF
	return lerpf(from_u, to_u, off / maxf(c.get_baked_length(), 0.001)) + far * spread
