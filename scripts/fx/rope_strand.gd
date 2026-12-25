class_name RopeStrand
extends RefCounted
## 밧줄 띠 그물 모으기 (12-23): 점 줄 여럿 + 바닥 그림자 + 흙먼지를 그리기 한 번으로 (rope_strand 셰이더, 그림 없음).
## clear() → cast()·smear()·puff()·line() (넣은 차례대로 그려진다: 그림자 먼저) → flush(캔버스). 12-24: 빛 쪽 명암, 그림자 띠, 꼬임 붙이기.

const SHADER := preload("res://shaders/rope_strand.gdshader")

static var _mat: ShaderMaterial

var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_mat.set_shader_parameter("world_light", StageLook.light_now())  # 전장 물들임 (줄을 만들 때마다 지금 바닥 값으로)
	_mat.set_shader_parameter("world_shade", StageLook.shade_now())
	return _mat


func clear() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()


## 전장 빛이 오는 쪽 (화면 왼쪽 위 — 구워 둔 물건 그림자 PropShadow와 같은 쪽). 줄의 이쪽 면이 밝고 그림자는 반대로 떨어진다.
const LIGHT := Vector2(-0.45, -0.89)
## 그림자: 뜬 높이 1px마다 옆으로 밀리는 몫 · 이 높이에서 굵기 2배 · 이 높이에서 진하기 절반 · 닿은 자리에서 줄 밑으로 삐져나오는 몫 (굵기의 배).
const CAST_SLIDE := 0.45
const CAST_SPREAD := 220.0
const CAST_FADE := 150.0
const CAST_PEEK := 0.5
const TAIL_U := 4096.0  ## from_tail 줄의 끝 점 UV (음수 UV는 흙먼지 표시라 양수로 민다)


## 줄 하나: 굵기 고르게. walked = 앞 도막까지의 길이 (꼬임이 이어지게). 반환 = 끝까지의 길이.
## from_tail = 꼬임을 끝 점에 붙인다 (손에서 풀려 나가는 줄: 길이가 바뀌어도 걸린 쪽 꼬임이 안 미끄러진다).
## 밝은 면은 늘 빛 쪽 (LIGHT): 가로 UV 0 = 빛 쪽. 줄이 돌아 빛 쪽이 바뀌는 점에서 띠를 끊어 잇는다 (UV.y + 4 = 뒤집힘, 꼬임 방향은 그대로).
## vary = 점마다 (굵기 배, 밝기 배): 비면 고르다.
func line(at: PackedVector2Array, wide: float, col: Color, walked: float = 0.0, shift: Vector2 = Vector2.ZERO, from_tail: bool = false,
		vary: PackedVector2Array = PackedVector2Array()) -> float:
	var n := at.size()
	if n < 2:
		return walked
	if from_tail:
		walked += TAIL_U
		for i in range(1, n):
			walked -= at[i].distance_to(at[i - 1])
	var was := false
	var plain := col
	for i in n:
		var side := (at[mini(i + 1, n - 1)] - at[maxi(i - 1, 0)]).orthogonal().normalized() * wide * 0.5
		if i < vary.size():
			side *= vary[i].x
			col = Color(plain.r * vary[i].y, plain.g * vary[i].y, plain.b * vary[i].y, plain.a)
		if i > 0:
			walked += at[i].distance_to(at[i - 1])
		var flip := side.dot(LIGHT) < 0.0
		if i > 0 and flip != was:
			_pair(at[i] + shift, side, walked, col, was, true)
			_pair(at[i] + shift, side, walked, col, flip, false)
		else:
			_pair(at[i] + shift, side, walked, col, flip, i > 0)
		was = flip
	return walked


func _pair(p: Vector2, side: Vector2, u: float, col: Color, flip: bool, join: bool, v0: float = 0.0) -> void:
	var k := _pts.size()
	_pts.append(p + side)
	_pts.append(p - side)
	_uvs.append(Vector2(u, v0 + (5.0 if flip else 0.0)))
	_uvs.append(Vector2(u, v0 + (4.0 if flip else 1.0)))
	_cols.append(col)
	_cols.append(col)
	if join:
		_idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])


## 바닥 그림자 띠: 점마다 발밑 높이 floor_y (DragRope.floors). 땅에 닿은 곳은 줄 밑에 붙어 진하고, 뜬 만큼 빛 반대쪽으로 밀리며 넓고 옅어진다.
## 줄보다 먼저 (같은 묶음 = 그리기 한 번) 또는 몸 뒤 층의 다른 묶음에.
func cast(at: PackedVector2Array, floor_y: PackedFloat32Array, wide: float, alpha: float) -> void:
	var n := mini(at.size(), floor_y.size())
	var on := PackedVector2Array()
	var high := PackedFloat32Array()
	for i in n:
		var h := maxf(floor_y[i] - at[i].y, 0.0)
		on.append(Vector2(at[i].x + h * CAST_SLIDE, at[i].y + h) + Vector2(-LIGHT.x, -LIGHT.y) * wide * CAST_PEEK)
		high.append(h)
	_soft(on, high, wide, Color(StageLook.shade_now(), alpha))


## 높이가 같은 줄 (머리 위에서 도는 고리, 허리에 걸린 고리)의 바닥 그림자: lift = 뜬 높이.
func cast_lifted(at: PackedVector2Array, lift: float, wide: float, alpha: float) -> void:
	var on := PackedVector2Array()
	var high := PackedFloat32Array()
	for p in at:
		on.append(p + Vector2(lift * CAST_SLIDE, lift) + Vector2(-LIGHT.x, -LIGHT.y) * wide * CAST_PEEK)
		high.append(lift)
	_soft(on, high, wide, Color(StageLook.shade_now(), alpha))


## 가장자리가 번지는 띠 (눌린 자국·쓸린 자국): 색 그대로. 첫 점 쪽 (오래된 쪽)이 가늘고 옅다.
func smear(at: PackedVector2Array, wide: float, col: Color) -> void:
	var n := at.size()
	for i in n:
		var side := (at[mini(i + 1, n - 1)] - at[maxi(i - 1, 0)]).orthogonal().normalized() * wide * 0.5
		var u := float(i) / maxf(n - 1, 1)
		_pair(at[i], side * lerpf(0.35, 1.0, u), 0.0, Color(col, col.a * u), false, i > 0, 2.0)


func _soft(on: PackedVector2Array, high: PackedFloat32Array, wide: float, col: Color) -> void:
	var n := on.size()
	for i in n:
		var side := (on[mini(i + 1, n - 1)] - on[maxi(i - 1, 0)]).orthogonal().normalized() * wide * 0.5 * (1.0 + high[i] / CAST_SPREAD)
		_pair(on[i], side, high[i], Color(col, col.a / (1.0 + high[i] / CAST_FADE)), false, i > 0, 2.0)


## 흙먼지 한 덩이.
func puff(at: Vector2, px: float, col: Color) -> void:
	var k := _pts.size()
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		_pts.append(at + (c - Vector2(0.5, 0.5)) * Vector2(px, px * 0.7))
		_uvs.append(Vector2(-2.0 - c.x, c.y))
		_cols.append(col)
	_idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


func flush(c: CanvasItem) -> void:
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _idx, _pts, _cols, _uvs)
