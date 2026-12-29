class_name SetPieceCrowd
extends RefCounted
## 무리를 한 번에 그리기 (33, SetPieceCrowdData): 낱낱의 걸음 때·크기·빠르기·자리가 다르고, 온 무리가 그리기 한 번 (삼각형 묶음 하나).
## 쓰는 법: open() → 뒤에서 앞으로 put(i, 발 자리, 시간 …) → flush(캔버스). 길을 따라간 거리는 장면이 speed[i]를 곱해 저마다 다르게.

var d: SetPieceCrowdData
var phase := PackedFloat32Array()  ## 걸음이 시작하는 칸 (이웃끼리 늘 다르게: 황금비)
var scale := PackedFloat32Array()
var pace := PackedFloat32Array()  ## 걸음 빠르기 배율
var speed := PackedFloat32Array()  ## 나아가는 빠르기 배율
var shift := PackedVector2Array()  ## 제자리에서 비킨 거리
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func _init(data: SetPieceCrowdData, seed_value: int) -> void:
	d = data
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value  # 장면마다 정해 둔 씨: 사건·그림 rng 순서를 건드리지 않는다
	for i in d.count:
		phase.append(fposmod(i * 0.618034, 1.0) * d.frames)
		scale.append(1.0 + rng.randf_range(-d.uneven_size, d.uneven_size))
		pace.append(1.0 + rng.randf_range(-d.uneven_fps, d.uneven_fps))
		speed.append(1.0 + rng.randf_range(-d.uneven_speed, d.uneven_speed))
		shift.append(Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * d.uneven_at)


## 낱 i가 시간 t(초)에 보일 칸.
func cell(i: int, t: float) -> int:
	return d.first_cell + posmod(floori(phase[i] + t * d.fps * pace[i]), d.frames)


func open() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 낱 i를 발이 at에 닿게 (flip = 좌우 뒤집기).
func put(i: int, at: Vector2, t: float, col: Color = Color.WHITE, ang: float = 0.0, flip: bool = false) -> void:
	var s := d.size * scale[i]
	quad(cell(i, t), Transform2D(ang, Vector2(-1.0 if flip else 1.0, 1.0), 0.0, at), Rect2(-d.foot * s, s), col)


## 칸 n을 발이 at에 닿게, 다리(칸의 hip 아래)만 비스듬히 펴서 발이 lean만큼 옮겨진 곳에 닿는다 (땅에 박힌 발, RunGait). tall = 키 배율 (몸 낮춤).
func stride(n: int, at: Vector2, side: float, sc: float, col: Color, lean: Vector2, hip: float, tall: float = 1.0) -> void:
	var s := d.size * sc * Vector2(1.0, tall)
	var top := -d.foot.y * s.y
	var mid := top + hip * s.y
	var end := lean * (1.0 - hip) / (d.foot.y - hip)  # 그림 맨 아랫줄은 발보다 조금 더 밑
	quad(n, Transform2D(0.0, Vector2(side, 1.0), 0.0, at), Rect2(-d.foot.x * s.x, top, s.x, hip * s.y), col, Rect2(0, 0, 1, hip))
	var low := (1.0 - hip) * s.y
	var xf := Transform2D(Vector2(side, 0.0), Vector2(end.x, low + end.y) / low, at + Vector2(0.0, mid))
	quad(n, xf, Rect2(-d.foot.x * s.x, 0.0, s.x, low), col, Rect2(0, hip, 1, 1.0 - hip))


## 칸 하나를 아무 변환으로 (날개 접기처럼 한 몸을 여러 조각으로 그릴 때).
func quad(n: int, xf: Transform2D, box: Rect2, col: Color, part: Rect2 = Rect2(0, 0, 1, 1), low: Vector2 = Vector2.ZERO) -> void:
	# low = 아랫변만 옮길 px (디딘 발을 땅에 박을 때, SetPieceGait)
	var one := Vector2.ONE / Vector2(d.cells)
	var uv := Rect2((Vector2(n % d.cells.x, n / d.cells.x) + part.position) * one, part.size * one)
	var o := _pts.size()
	_pts.append_array([xf * box.position, xf * Vector2(box.end.x, box.position.y), xf * box.end + low, xf * Vector2(box.position.x, box.end.y) + low])
	_uvs.append_array([uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)])
	_cols.append_array([col, col, col, col])
	_idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])


## 그림의 한 조각을 위·아래 색을 달리해 (밑동이 어두운 말뚝처럼). part = 그림 안 자리 (0~1), 키가 음수면 되비춘다. pinch = 위·아래 폭 몫 (깎은 끝).
func slab(xf: Transform2D, box: Rect2, part: Rect2, high: Color, low: Color, pinch: Vector2 = Vector2.ONE) -> void:
	var o := _pts.size()
	for c: Vector2 in [Vector2(0.5 - pinch.x * 0.5, 0), Vector2(0.5 + pinch.x * 0.5, 0), Vector2(0.5 + pinch.y * 0.5, 1), Vector2(0.5 - pinch.y * 0.5, 1)]:
		_pts.append(xf * (box.position + box.size * c))
		_uvs.append(part.position + part.size * c)
	_cols.append_array([high, high, low, low])
	_idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])


## 칸 n을 세로 골 여럿으로 이은 천처럼: 골마다 위·아래 점 하나씩 (pts = 위, 아래, 위, 아래 …, uvs = 같은 차례의 칸 안 자리 0~1). 골마다 따로 솟는 말뚝에 쓴다.
func weave(n: int, xf: Transform2D, pts: PackedVector2Array, uvs: PackedVector2Array, col: Color) -> void:
	var one := Vector2.ONE / Vector2(d.cells)
	var home := Vector2(n % d.cells.x, n / d.cells.x)
	var from := _pts.size()
	for k in range(2, pts.size(), 2):  # 골 사이마다 네모 하나 (점을 나눠 쓰지 않아 떠 둔 것을 그대로 다시 이을 수 있다)
		for i: int in [k - 2, k, k + 1, k - 1]:
			_pts.append(xf * pts[i])
			_uvs.append((home + uvs[i]) * one)
			_cols.append(col)
	_idx.append_array(SetPieceBatch.quad_idx(from / 4, _pts.size() / 4))


func size() -> int:
	return _pts.size()


## from번째 점부터 모은 것을 떠 둔다 (서 있는 말뚝처럼 안 바뀌는 그림). again이 그대로 다시 잇는다.
func taken(from: int) -> Array:
	return [_pts.slice(from), _uvs.slice(from), _cols.slice(from)]


func again(kept: Array) -> void:
	var o := _pts.size()
	_pts.append_array(kept[0])
	_uvs.append_array(kept[1])
	_cols.append_array(kept[2])
	_idx.append_array(SetPieceBatch.quad_idx(o / 4, _pts.size() / 4))


## 모은 것을 한 번에 그린다. 그린 낱 수.
func flush(ci: CanvasItem) -> int:
	if _idx.is_empty() or d.tex == null:
		return 0
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(), PackedFloat32Array(), d.tex.get_rid())
	return _idx.size() / 6
