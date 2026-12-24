class_name HoneyStrands
extends Node2D
## 꿀 줄기 그림 (HoneyPool 29): 떨어질 때 위에서 굵은 줄기로 주르륵 붙고, 영웅이 꿀 위를 걸으면 발과 바닥 사이에 실 세 가닥이 늘어나다 끊긴다.
## 몸 앞 층, 삼각형 한 묶음 = 그리기 한 번. 판정과 무관.

const SHADER := preload("res://shaders/honey_strand.gdshader")
const FALL := 0.13  ## 줄기 앞머리가 닿는 때
const POUR := 0.75  ## 다 붙는 때
const HIGH := 620.0
const WIDE := 34.0
const REST := 26.0  ## 실이 붙어 있는 짧은 길이
const SNAP := 92.0  ## 이만큼 늘어나면 끊긴다 (px)
const FEET: Array[Vector2] = [Vector2(-13, 0), Vector2(2, 5), Vector2(14, -1)]

var pool: HoneyPool
var _t := 0.0
var _stuck: Array[Vector2] = [Vector2.INF, Vector2.INF, Vector2.INF]  # 실이 바닥에 붙은 자리
var _wait := [0.0, 0.0, 0.0]  # 끊긴 뒤 다시 붙기까지


static func make(p: HoneyPool) -> HoneyStrands:
	var n := HoneyStrands.new()
	n.pool = p
	n.z_as_relative = false
	n.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	n.material = p.data.palette.material(SHADER)
	p.add_child(n)
	return n


## 줄기가 붙고 있는 몫 (웅덩이의 물결이 읽는다).
func pouring() -> float:
	return smoothstep(FALL * 0.6, FALL, _t) * (1.0 - smoothstep(POUR * 0.7, POUR, _t))


func _process(delta: float) -> void:
	_t += delta
	(material as ShaderMaterial).set_shader_parameter("t", _t)
	var p := pool.player
	var on := is_instance_valid(p) and not p.is_dashing() and pool.covers(p.global_position)
	for i in FEET.size():
		_wait[i] = maxf(_wait[i] - delta, 0.0)
		if not on:
			_stuck[i] = Vector2.INF
			continue
		var foot := p.global_position + FEET[i]
		if _stuck[i] == Vector2.INF:
			if _wait[i] <= 0.0:
				_stuck[i] = foot
		elif _stuck[i].distance_to(foot) > SNAP * (0.75 + 0.25 * i):
			_stuck[i] = Vector2.INF
			_wait[i] = 0.06 + 0.05 * i
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	if _t < POUR:
		var head := lerpf(-HIGH, 0.0, clampf(_t / FALL, 0.0, 1.0))
		var tail := lerpf(-HIGH, 0.0, smoothstep(0.55, 1.0, _t / POUR))
		var line := PackedVector2Array()
		var wide := PackedFloat32Array()
		for i in 13:
			var y := lerpf(tail, head, i / 12.0)
			var low := 1.0 + y / 90.0  # 바닥 가까이서 옆으로 접히며 붙는다
			line.append(Vector2(6.0 * sin(y / 120.0 + _t * 5.0) + maxf(low, 0.0) * 9.0 * sin(_t * 21.0), y))
			wide.append(WIDE * lerpf(0.55, 1.0, i / 12.0) * (1.0 + 0.55 * maxf(low, 0.0)) * lerpf(1.0, 0.45, smoothstep(0.5, 1.0, _t / POUR)) * smoothstep(0.0, 0.12, i / 12.0 + 0.02))
		_ribbon(pts, uvs, cols, idx, line, wide)
	var p := pool.player
	for i in FEET.size():
		if _stuck[i] == Vector2.INF or not is_instance_valid(p):
			continue
		var from := to_local(p.global_position + FEET[i] + Vector2(0, -9))
		var to := to_local(_stuck[i])
		var far := from.distance_to(to)
		if far < REST * 0.5:
			continue
		var k := clampf(far / SNAP, 0.0, 1.0)
		var line := PackedVector2Array()
		var wide := PackedFloat32Array()
		for j in 9:  # 두 끝은 두툼하고 가운데가 가늘다
			var u := j / 8.0
			line.append(from.lerp(to, u) + Vector2(0, 14.0 * (1.0 - k) * sin(u * PI)))
			wide.append(lerpf(14.0, 3.6, sin(u * PI) * lerpf(0.55, 1.0, k)) + (4.0 if j == 8 else 0.0))
		_ribbon(pts, uvs, cols, idx, line, wide)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


static func _ribbon(pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, line: PackedVector2Array, wide: PackedFloat32Array) -> void:
	var walked := 0.0
	for i in line.size():
		var side := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).orthogonal().normalized() * wide[i] * 0.5
		if side.x > 0.0:
			side = -side  # 윤기가 늘 왼쪽
		if i > 0:
			walked += line[i].distance_to(line[i - 1])
		var k := pts.size()
		pts.append_array([line[i] + side, line[i] - side])
		uvs.append_array([Vector2(0, walked), Vector2(1, walked)])
		cols.append_array([Color.WHITE, Color.WHITE])
		if i > 0:
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
