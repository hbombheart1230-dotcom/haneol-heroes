extends SetPiecePainter
## 만주 고구려 기병 돌격 (33, CavalrySceneData): 쐐기 끝이 판정 획(strokes[0])의 머리를 따라 왼쪽 → 오른쪽으로 달리고,
## 말은 저마다 다른 칸·박자·크기·자리로 그 뒤에 줄줄이 달린다 (SetPieceCrowd: 한 장 시트, 그리기 한 번). 때는 판정과 같다.

var d: CavalrySceneData
var _crowd: SetPieceCrowd
var _slots := PackedVector2Array()  ## 말마다 쐐기 안 자리 (x = 앞머리 뒤로 화면 폭 몫 음수, y = 높이 몫)
var _order: Array[int] = []  ## 위쪽 말부터 (아래 말이 앞에 겹침)


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as CavalrySceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_make_slots()


func _make_slots() -> void:
	_slots.clear()
	var r := 0
	for row in d.rows:
		for j in row:
			var y := (j - (row - 1) * 0.5) * d.lane_gap
			_slots.append(Vector2(-r * d.row_gap - absf(y) * d.tip_back, y))
		r += 1
	_order.clear()
	for i in mini(_slots.size(), d.crowd.count):
		_order.append(i)
	_order.sort_custom(func(a: int, b: int) -> bool: return _slots[a].y < _slots[b].y)


## 이 말이 지금 발을 딛는 자리 (월드). 앞머리 = 판정 획의 머리를 달리는 쪽으로 그대로 이어 간 자리.
func foot(i: int, u: float, v: Rect2) -> Vector2:
	var s := sweep().strokes[0]
	var head := _head(s, u, v.size)
	var slot := _slots[i]
	var fwd := (head.x - s.at(0.0, v.size).x) / v.size.x  # 지금까지 나아간 화면 폭 몫
	return v.position + head + Vector2(slot.x + (_crowd.speed[i] - 1.0) * fwd * d.drift * 4.0 + _crowd.shift[i].x / v.size.x, slot.y + _crowd.shift[i].y / v.size.y) * v.size


## 획의 머리: 끝점 안은 판정과 같고, 끝점을 지난 뒤는 같은 빠르기로 그대로 나간다 (꼬리가 다 빠질 때까지).
func _head(s: SetPieceStroke, u: float, size: Vector2) -> Vector2:
	var a := s.at(0.0, size)
	var b := s.at(1.0, size)
	return a + (b - a) * ((u - s.from_u) / maxf(s.to_u - s.from_u, 0.001))


func paint(_part: int) -> void:
	var u: float = show.u
	var v := view()
	var t := u + warn()
	_crowd.open()
	for i in _order:
		var at := foot(i, u, v)
		if at.x < v.position.x - 260.0 or at.x > v.end.x + 260.0:
			continue
		var bounce := Vector2(0.0, -d.hop * absf(sin(t * _crowd.d.fps * _crowd.pace[i] * 0.55 + i)))
		if d.shadow:
			show._cv.draw_texture_rect(d.shadow, Rect2(at - d.shadow_size * _crowd.scale[i] * 0.5 + Vector2(0, 6), d.shadow_size * _crowd.scale[i]), false, d.shadow_color)
		_crowd.put(i, at + bounce, t)
	_crowd.flush(show._cv)
