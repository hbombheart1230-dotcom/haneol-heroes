class_name StrokeBatch
extends RefCounted
## InkPaint 붓 획 여럿을 그림(텍스처)마다 한 번에 그리기: 획마다 그림이 번갈아 바뀌면 엔진이 못 묶어 그리기 호출이 획 수만큼 는다.
## 같은 그림끼리 모아 그림 수만큼만 낸다 (한 묶음 안은 넣은 차례 그대로, 묶음은 처음 넣은 그림부터). 모양·색은 InkPaint.along·stamp와 같다.

var _tex: Array[Texture2D] = []
var _batch: Array[InkBatch] = []


func _of(tex: Texture2D) -> InkBatch:
	var i := _tex.find(tex)
	if i < 0:
		_tex.append(tex)
		_batch.append(InkBatch.new())
		i = _tex.size() - 1
	return _batch[i]


## InkPaint.along과 같다: a → b로 그림 한 장을 누인다.
func along(tex: Texture2D, a: Vector2, b: Vector2, thick: float, color: Color, over: float = 0.0) -> void:
	var d := b - a
	var dl := d.length()
	if dl < 0.5 or color.a <= 0.0:
		return
	_of(tex).stamp(Transform2D(d.angle(), a), Rect2(-dl * over, -thick * 0.5, dl * (1.0 + over * 2.0), thick), color)


## at에서 ang만큼 돌린 틀의 rect에 그림 한 장.
func rect(tex: Texture2D, at: Vector2, ang: float, r: Rect2, color: Color) -> void:
	if color.a > 0.0:
		_of(tex).stamp(Transform2D(ang, at), r, color)


## 모은 것을 낸다 (_draw 안에서). 반환 = 그리기 호출 수.
func flush(canvas: CanvasItem) -> int:
	var n := 0
	for i in _tex.size():
		if not _batch[i].indices.is_empty():
			n += 1
		_batch[i].flush(canvas, _tex[i])
	return n
