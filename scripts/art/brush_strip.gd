class_name BrushStrip
extends InkBatch
## 붓 띠 (길을 따라 휜 삼각형 띠 한 장) 공용 조각 (12-20 붓 획 합치기): 마디마다 양쪽 두 점을 넣으면
## 앞 마디와 사각 하나(삼각형 둘)로 잇는다. 점·색·그림 좌표·삼각형 차례는 예전 사본들(지진 갈라짐·칼끝 띠·물마루 빛)과 같다.
## 그리기는 InkBatch.flush(canvas, tex) 한 번 = 그리기 호출 1.

var _pairs: int = 0


func clear() -> void:
	super.clear()
	_pairs = 0


## 마디 하나: a = uv y 0 쪽, b = uv y 1 쪽, u = 띠 길이 방향 그림 좌표. 둘째 마디부터 앞 마디와 잇는다.
func pair(a: Vector2, b: Vector2, u: float, ca: Color, cb: Color) -> void:
	points.append(a)
	points.append(b)
	uvs.append(Vector2(u, 0.0))
	uvs.append(Vector2(u, 1.0))
	colors.append(ca)
	colors.append(cb)
	if _pairs > 0:
		var k := points.size() - 2  # 이 마디 첫 점 (앞 마디는 k - 2, k - 1)
		indices.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	_pairs += 1


## 띠를 끊고 다음 마디부터 새 띠 (같은 묶음, 같은 그리기 호출).
func cut() -> void:
	_pairs = 0


## 마디 수 (시험용).
func pair_count() -> int:
	return _pairs
