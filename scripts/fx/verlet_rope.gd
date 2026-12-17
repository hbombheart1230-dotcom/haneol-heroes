class_name VerletRope
extends RefCounted
## 베를레 줄 (12-17 연구 fx_methods_research: 쇠사슬은 그림 한 장보다 코드로 움직이는 줄). 점 n개, 관성 + 길이 유지 반복.
## 첫 점·끝 점은 고정할 수 있다 (손·갈고리). PinJoint 사슬은 모바일에서 불안정·비쌈 → 쓰지 않는다.
## 순수 계산 (그리기 없음): PilsalChainView가 매 틀 step 뒤 points로 고리를 놓는다.

var points := PackedVector2Array()
var _prev := PackedVector2Array()
var seg := 10.0  # 점 사이 길이 (px)
var gravity := Vector2(0, 900.0)  # 처짐 (화면 아래 = 갑판 쪽)
var damping := 0.985
var iterations := 3
var pin_head := true
var pin_tail := false


## a → b 곧은 줄, 점 n개 (n ≥ 2). 길이 = a·b 거리 × slack (1보다 크면 처짐).
func reset(a: Vector2, b: Vector2, n: int, slack: float = 1.0) -> void:
	n = maxi(n, 2)
	points.resize(n)
	for i in n:
		points[i] = a.lerp(b, float(i) / (n - 1))
	_prev = points.duplicate()
	seg = a.distance_to(b) * slack / (n - 1)


## 한 틀: 관성(지난 틀과의 차이 × damping) + 중력, 그다음 길이 유지 iterations번, 고정점은 head·tail로.
func step(delta: float, head: Vector2, tail: Vector2) -> void:
	var n := points.size()
	for i in n:
		var p := points[i]
		points[i] = p + (p - _prev[i]) * damping + gravity * delta * delta
		_prev[i] = p
	for _k in iterations:
		if pin_head:
			points[0] = head
		if pin_tail:
			points[n - 1] = tail
		for i in n - 1:
			var d := points[i + 1] - points[i]
			var l := maxf(d.length(), 0.0001)
			var fix := d * (0.5 * (l - seg) / l)
			var a_free := i > 0 or not pin_head
			var b_free := i + 1 < n - 1 or not pin_tail
			if a_free and b_free:
				points[i] += fix
				points[i + 1] -= fix
			elif a_free:
				points[i] += fix * 2.0
			elif b_free:
				points[i + 1] -= fix * 2.0
	if pin_head:
		points[0] = head
	if pin_tail:
		points[n - 1] = tail


## 길이를 바꾼다 (당김: 줄임, 던짐: 늘림). 점 수는 그대로.
func set_length(total: float) -> void:
	seg = total / maxf(points.size() - 1, 1)


func length() -> float:
	return seg * (points.size() - 1)


## 점 i를 한 번 민다 (다음 틀에 offset만큼 더 움직임 — 관성으로 남는다).
func push(i: int, offset: Vector2) -> void:
	if i >= 0 and i < _prev.size():
		_prev[i] -= offset
