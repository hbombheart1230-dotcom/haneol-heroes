class_name FrogTongue
extends Node2D
## 오이당의 혀 (30, BossSwallowView): 줄 물리(VerletRope) 위에 굵기가 변하는 젖은 살. 삼각형 한 묶음 = 그리기 한 번, 그림 파일 없음.
## 튀어나옴 = 끝이 먼저 가고 몸은 늘어나며 가늘어짐 → 붙음 = 끝이 납작하게 퍼지고 실 몇 가닥 → 당김 = 굵어지며 입으로 → 되튐.
## 그림만: 자리와 때는 BossSwallowView가 준다. 난수는 VfxRng.

const SHADER := preload("res://shaders/frog_tongue.gdshader")
const PALETTE := preload("res://data/vfx/flow/oidang_tongue_palette.tres")
const N := 19
const BASE := 62.0  ## 뿌리 굵기 (px, 늘어나지 않았을 때)
const THIN := 30.0  ## 끝으로 가며 가늘어진 굵기
const PAD := 100.0  ## 붙은 끝의 넓이
const REST := 300.0  ## 이 길이에서 제 굵기: 더 길면 가늘고 짧으면 굵다 (살의 부피)
const DROP := Vector2(9.0, 17.0)  ## 몸 위에 지는 그늘 (px)
const SPLAT := 0.09  ## 납작하게 퍼졌다 돌아오는 때 (초)
const HOLD := 0.16  ## 짧게 당겨도 이만큼 지나면 끊긴다 (초)
const SNAP := [210.0, 130.0, 280.0, 170.0, 330.0]  ## 실마다 끊기는 길이 (px)

var mouth := Vector2.ZERO  # 뿌리 (전장 좌표)
var tip := Vector2.ZERO
var open := 0.0  # 입이 벌어진 정도
var fat_k := 1.0  ## 살 굵기 배율 (33, FxWeightData.debuff)
var pad_k := 1.0  ## 붙은 끝의 넓이 배율
var lip := 0.0  ## 뿌리가 입안 어둠에 잠긴 길이 (px, 0 = 뿌리부터 다 보임)
var bow := 0.0  ## 가운데가 옆으로 휜 만큼 (px)
var calm := 0.0  ## 줄 물리 대신 완만한 활 하나로 그리는 몫 (0 = 물리 그대로, 1 = 뿌리부터 끝까지 한 번만 휨)
var shut := 0.0  ## 떨어진 끝이 오므라든 정도 (0 = 퍼진 채, 1 = 다 오므림)
var _rope := VerletRope.new()
var _t := 0.0
var _stuck := -1.0  # 붙은 뒤 초 (음수 = 아직)
var _spot := Vector2.ZERO  # 붙은 바닥 자리
var _strands: Array = []  # [바닥 자리, 끝의 어느 쪽 (-1~1), 끊긴 뒤 초 (음수 = 이어짐)]
var _drops: Array = []  # [자리, 빠르기, 크기]
var _damp := 0.82
var hook := 1.0  ## 끝이 말리고 가운데가 휘는 쪽 (±1)
var _bulge := 0.0  # 살 덩이가 지나는 자리 (0 뿌리 → 1 끝)
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


static func make(parent: Node2D) -> FrogTongue:
	var n := FrogTongue.new()
	n.material = PALETTE.material(SHADER)
	n.visible = false
	parent.add_child(n)
	return n


## 튀어나오기 시작: 옆으로 한 번 휜 채 나간다.
func shoot(from: Vector2, toward: Vector2) -> void:
	mouth = from
	tip = from
	visible = true
	_rope.gravity = Vector2(0, 260.0)
	_damp = 0.82
	_rope.iterations = 12
	_rope.pin_tail = true
	_rope.reset(from, from + (toward - from).normalized() * 12.0, N)
	hook = 1.0 if VfxRng.f() > 0.5 else -1.0
	var side := (toward - from).orthogonal().normalized() * VfxRng.range_f(11.0, 15.0) * hook
	for i in range(2, N - 2):
		_rope.push(i, side * sin(float(i) / (N - 1) * PI))


## 끝이 붙었다: 바닥 자리 ground에 실이 남는다.
func stick(ground: Vector2) -> void:
	_stuck = 0.0
	_damp = 0.6  # 당길 때 몸이 밖으로 크게 말리지 않게
	_spot = ground
	for i in SNAP.size():
		var u := (i / float(SNAP.size() - 1)) * 2.0 - 1.0
		_strands.append([ground + Vector2(u * 44.0 + VfxRng.range_f(-8.0, 8.0), VfxRng.range_f(-6.0, 12.0)), u * 0.8, -1.0])
	for i in 13:
		var d := Vector2.from_angle(TAU * (i + VfxRng.range_f(-0.3, 0.3)) / 13.0)
		_drops.append([tip + d * 26.0, Vector2(d.x, d.y * 0.6) * VfxRng.range_f(190.0, 460.0) + Vector2(0, -190.0), VfxRng.range_f(8.0, 19.0)])


func length() -> float:
	return mouth.distance_to(tip)


## 한 틀. bulge = 살 덩이의 자리.
func step(delta: float, from: Vector2, to: Vector2, bulge: float) -> void:
	_t += delta
	mouth = from
	tip = to
	_bulge = bulge
	if _stuck >= 0.0:
		_stuck += delta
	_rope.set_length(from.distance_to(to) * 1.02)
	_rope.damping = pow(_damp, delta * 60.0)  # 120Hz 화면에서도 같은 휨
	_rope.step(clampf(delta, 0.001, 0.034), from, to)
	for i in _strands.size():
		var s: Array = _strands[i]
		if float(s[2]) >= 0.0:
			s[2] = float(s[2]) + delta
		elif (s[0] as Vector2).distance_to(tip) > SNAP[i] or _stuck > HOLD + 0.025 * i:
			s[2] = 0.0
	for d: Array in _drops:
		d[1] = (d[1] as Vector2) + Vector2(0, 900.0) * delta
		d[0] = (d[0] as Vector2) + (d[1] as Vector2) * delta
		d[2] = float(d[2]) - 26.0 * delta
	(material as ShaderMaterial).set_shader_parameter("t", _t)
	(material as ShaderMaterial).set_shader_parameter("flash", exp(-_stuck / 0.05) if _stuck >= 0.0 else 0.0)
	queue_redraw()


## 실과 방울까지 다 사라졌나.
func bare() -> bool:
	return _strands.all(func(s: Array) -> bool: return float(s[2]) > 0.16) and _drops.all(func(d: Array) -> bool: return float(d[2]) <= 0.0)


## 늘어난 만큼 가늘고 줄어든 만큼 굵다 (순수, 시험용).
static func thick(length_px: float) -> float:
	return clampf(sqrt(REST / maxf(length_px, 1.0)), 0.74, 1.22)


func _draw() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()
	var far := length()
	if open > 0.02:
		_mouth()
	for d: Array in _drops:
		if float(d[2]) > 0.0:
			var v := (d[1] as Vector2).normalized() * float(d[2]) * 1.3
			_ribbon(PackedVector2Array([(d[0] as Vector2) - v, d[0], (d[0] as Vector2) + v]), PackedFloat32Array([0.0, d[2], float(d[2]) * 0.4]), Color(0, 0.5, 0, 1))
	_ropes()
	if far > 8.0:
		_flesh(far)
	if not _idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols, _uvs)


## 벌어진 입: 혀가 나가는 쪽에 가로로 (작게 — 몸 그림의 입은 다물려 있다).
func _mouth() -> void:
	var out := (tip - mouth).normalized() if tip.distance_to(mouth) > 4.0 else Vector2.DOWN
	var line := PackedVector2Array()
	var wide := PackedFloat32Array()
	for i in 9:
		var u := i / 8.0 * 2.0 - 1.0
		line.append(mouth + out.orthogonal() * u * 40.0 + out * 5.0 * (1.0 - u * u))
		wide.append(30.0 * open * sqrt(maxf(1.0 - u * u, 0.0)))
	_ribbon(line, wide, Color(0, 1, 0, 0.92))


## 바닥에서 끝까지 늘어지는 실: 두 끝은 두툼하고 가운데가 가늘다. 끊기면 두 도막이 제 쪽으로 오그라든다.
func _ropes() -> void:
	var out := (tip - mouth).normalized() if tip != mouth else Vector2.DOWN
	for i in _strands.size():
		var s: Array = _strands[i]
		var gone := float(s[2])
		if gone > 0.16:
			continue
		var a: Vector2 = s[0]
		var b := tip + out.orthogonal() * float(s[1]) * PAD * 0.45
		var far := a.distance_to(b)
		if far < 14.0:
			continue
		var k := clampf(far / float(SNAP[i]), 0.0, 1.0)
		for half: Array in ([[0.0, 1.0]] if gone < 0.0 else [[0.0, 0.42 * (1.0 - gone / 0.16)], [1.0 - 0.42 * (1.0 - gone / 0.16), 1.0]]):
			var line := PackedVector2Array()
			var wide := PackedFloat32Array()
			for j in 9:
				var u := lerpf(half[0], half[1], j / 8.0)
				line.append(a.lerp(b, u) + Vector2(0, 16.0 * (1.0 - k) * sin(u * PI)))
				wide.append(lerpf(17.0, 4.5, sqrt(maxf(sin(clampf(u, 0.0, 1.0) * PI), 0.0)) * lerpf(0.5, 1.0, k)))
			_ribbon(line, wide, Color(0, 0.5, 0, 0.95 * (1.0 - clampf(gone / 0.16, 0.0, 1.0))))


## 살: 뿌리에서 끝으로 갈수록 가늘고 끝은 채찍처럼 말린다. 붙으면 그 끝이 젖은 반죽처럼 옆으로 퍼진다.
func _flesh(far: float) -> void:
	var fat := thick(far)
	var hit := exp(-_stuck / SPLAT * 1.6) if _stuck >= 0.0 else 0.0  # 붙은 순간 가장 납작
	var wet := (0.55 + 0.45 * hit) * (1.0 - shut) if _stuck >= 0.0 else 0.0  # 붙어 있는 동안의 넓은 끝
	var pad := PAD * pad_k
	var end_px := minf(lerpf(72.0, pad * lerpf(0.8, 0.62, hit), wet), far * 0.5)
	var small := lerpf(0.5, 1.0, smoothstep(40.0, 200.0, far))  # 짧게 나온 혀는 전체가 작다 (덩어리로 뭉치지 않게)
	var line := PackedVector2Array()
	var wide := PackedFloat32Array()
	var tone := PackedColorArray()
	var pts := body_points()
	var walked := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		walked.append(walked[i - 1] + pts[i].distance_to(pts[i - 1]))
	var tight := smoothstep(REST * 0.9, REST * 2.2, far)
	var side := (tip - mouth).orthogonal().normalized() * hook
	var curl := side * 26.0 * small * (1.0 - wet) * (1.0 - 0.7 * shut)
	for i in N + 10:  # 몸 N점 (줄을 따라) + 끝 10점 (촘촘히)
		var u := (1.0 - end_px / far) * i / (N - 1.0) if i < N else 1.0 - end_px / far * (1.0 - (i - N + 1) / 10.0)
		var r := clampf(1.0 - (1.0 - u) * far / end_px, 0.0, 1.0)
		line.append(_along(pts, walked, u) + curl * r * r)
		var w := lerpf(BASE, THIN, smoothstep(0.0, 0.9, u)) * fat * fat_k + 9.0 * exp(-pow((u - _bulge * 0.8) / 0.16, 2.0))
		w = lerpf(w, pad * (1.0 + 0.8 * hit), smoothstep(0.0, 0.75, r) * wet)
		var out := smoothstep(0.0, lip, u * far) if lip > 0.0 else 1.0  # 입안: 좁고 어둠에 잠겼다가 입술에서 다 나온다
		wide.append(w * small * lerpf(0.6, 1.0, smoothstep(0.0, 0.08, u)) * lerpf(0.7, 1.0, out))
		tone.append(Color(r, 0.0, tight * (1.0 - r), out))
	var under := PackedVector2Array()  # 그늘: 제 몸과 색이 가까운 배 위에서도 혀가 떠 보이게
	var broad := PackedFloat32Array()
	for i in line.size():
		var up := smoothstep(0.0, 0.25, i / float(line.size() - 1))
		under.append(line[i] + DROP * up)
		broad.append(wide[i] * 1.12)
	_ribbon(under, broad, Color(0, 1, 0, 0.5))
	_ribbon(line, wide, Color.WHITE, tone)


## 살이 지나는 줄: 물리의 줄을 calm만큼 활 하나로 편다. 활은 짧게 나왔을 때 덜 휘어 뿌리가 꺾이지 않는다.
func body_points() -> PackedVector2Array:
	var pts := _soft(_rope.points)
	if bow == 0.0:
		return pts
	var way := tip - mouth
	var belly := way * 0.5 + way.orthogonal().normalized() * hook * 2.0 * minf(bow, way.length() * 0.1)
	for i in pts.size():
		var u := i / float(pts.size() - 1)
		pts[i] = pts[i].lerp(mouth + belly * 2.0 * u * (1.0 - u) + way * u * u, calm)
	return pts


## 줄의 꺾인 데를 편다 (그릴 때만, 두 끝은 그대로).
static func _soft(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	for pass_no in 4:
		var was := out.duplicate()
		for i in range(1, out.size() - 1):
			out[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
	return out


## 줄을 따라간 길이의 몫 u (0~1) 자리: 점 사이가 고르지 않아도 (빠르게 늘어날 때) 굵기가 제자리에.
static func _along(pts: PackedVector2Array, walked: PackedFloat32Array, u: float) -> Vector2:
	var at := clampf(u, 0.0, 1.0) * walked[-1]
	for i in range(1, pts.size()):
		if walked[i] >= at:
			return pts[i - 1].lerp(pts[i], (at - walked[i - 1]) / maxf(walked[i] - walked[i - 1], 0.001))
	return pts[-1]


func _ribbon(line: PackedVector2Array, wide: PackedFloat32Array, col: Color, tones := PackedColorArray()) -> void:
	var walked := 0.0
	var n := line.size()
	var flip := 1.0 if (line[n - 1] - line[0]).orthogonal().x <= 0.0 else -1.0  # 빛 쪽 = 늘 왼쪽
	for i in n:
		var side := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).orthogonal().normalized() * wide[i] * 0.5
		if i > 0:
			walked += line[i].distance_to(line[i - 1])
		var k := _pts.size()
		_pts.append_array([line[i] - side, line[i] + side])
		_uvs.append_array([Vector2(flip, walked), Vector2(-flip, walked)])
		var c := tones[i] if not tones.is_empty() else col
		_cols.append_array([c, c])
		if i > 0:
			_idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
