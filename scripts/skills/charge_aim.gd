class_name ChargeAim
extends RefCounted
## 충전 조준 (SkillDef.charge_aim, 순수 로직 + 바닥 먹선 길): 모으기 시작할 때 바라보던 방향에서 시작해,
## 모으는 동안 이동 입력(한 손: 누른 손가락을 끄는 쪽, 두 손: 이동 손가락)이 min_input 이상이면 그쪽으로 돌린다.
## 손을 뗄 때 흔들리는 마지막 작은 움직임은 min_input 아래라 방향을 바꾸지 않는다. 놓으면 SkillContext.aim_dir로.

## 붓 화살촉 그림에서 획 하나의 굵기 (그림 크기 비율).
const HEAD_LIMB := 0.2

static var _base: ChargeMarkerData

var dir: Vector2 = Vector2.ZERO
var active: bool = false
## 모으는 동안 한 번이라도 끌었는지 (끌지 않으면 자동인 기술은 지금처럼: SkillDef.charge_aim_auto).
var steered: bool = false
## 끈 세기 0~1: 마지막으로 min_input 이상 끈 크기를 min_input~1 사이로 (거리를 고르는 기술만 씀: 세종 성좌진).
## 손을 뗄 때의 작은 움직임(min_input 아래)은 바꾸지 않는다. 끌기 전엔 1.
var power: float = 1.0


## 매 물리 프레임. charging = 살아서 모으는 중.
func tick(charging: bool, facing: Vector2, move: Vector2, min_input: float) -> void:
	if not charging:
		active = false
		return
	if not active:
		active = true
		steered = false
		power = 1.0
		dir = facing.normalized() if facing.length_squared() > 0.0001 else Vector2.DOWN
	if move.length() >= min_input and move.length_squared() > 0.0001:
		dir = move.normalized()
		steered = true
		power = clampf(inverse_lerp(min_input, 1.0, move.length()), 0.0, 1.0) if min_input < 1.0 else 1.0


## 모으는 중 잡힌 방향 (모으지 않으면 ZERO).
func aim_dir() -> Vector2:
	return dir if active else Vector2.ZERO


## 바닥 먹선 길: 영웅 발밑(canvas 원점)에서 dir로 length만큼, 폭 width. 끝에 화살촉. c = 충전 0~1.
func draw(canvas: CanvasItem, length: float, width: float, c: float, d: ChargeMarkerData) -> void:
	if not active or length <= 0.0:
		return
	var a := lerpf(d.aim_alpha_min, d.aim_alpha_max, c)
	var from := dir * d.aim_start
	var to := dir * maxf(length, d.aim_start + 1.0)
	# 붓 그림만 (네모 띠·곧은 선·세모 촉 없음): 옅은 먹 번짐 띠 + 곧은 붓 획 + 끝에 두 획 붓 화살촉 (2026-12-03 Codex 2차)
	InkPaint.along(canvas, InkPaint.STREAK, from, to, width * 1.6, Color(d.aim_fill, d.aim_fill.a * a))
	_twin_path(canvas, PackedVector2Array([from, to]), maxf(d.aim_head * 0.9, d.aim_line_width * 4.0), a, d, 0.0)
	var head := d.aim_head * 1.6
	draw_head(canvas, to + dir * head * 0.1, dir, head, a, d)


## 바닥 먹 원 (자리를 잡는 기술: 낙뢰·화폭): center(영웅 발밑 기준)에 반경 r. c = 충전 0~1.
static func draw_circle_aim(canvas: CanvasItem, center: Vector2, r: float, c: float, d: ChargeMarkerData) -> void:
	if r <= 0.0:
		return
	var a := lerpf(d.aim_alpha_min, d.aim_alpha_max, c)
	InkPaint.wash(canvas, center, r, Color(d.aim_fill, d.aim_fill.a * a))  # 먹 번짐 원판 + 붓 고리 (평평한 원·선 고리 없음)
	var s := d.aim_ring_split * 0.5 if d.aim_rim.a > 0.0 else 0.0
	if s > 0.0:
		InkPaint.ring(canvas, center, r * 1.04 * (1.0 + s), Color(d.aim_rim, d.aim_rim.a * a))
	InkPaint.ring(canvas, center, r * 1.04 * (1.0 - s), Color(d.aim_ink, d.aim_ink.a * a))


## 두 빛깔 붓 화살촉: 한지색 촉이 앞, 먹 촉이 바로 뒤 (어느 바닥에서든 하나는 읽힌다).
static func draw_head(canvas: CanvasItem, at: Vector2, way: Vector2, size: float, a: float, d: ChargeMarkerData) -> void:
	var s := way * size * HEAD_LIMB * d.aim_split if d.aim_rim.a > 0.0 else Vector2.ZERO
	if s != Vector2.ZERO:
		InkPaint.stamp(canvas, InkPaint.ARROW_HEAD, at + s, way.angle(), Vector2(size, size), Color(d.aim_rim, d.aim_rim.a * a))
	InkPaint.stamp(canvas, InkPaint.ARROW_HEAD, at - s, way.angle(), Vector2(size, size), Color(d.aim_ink, d.aim_ink.a * a))


## 두 빛깔 붓 획의 [한지색 굵기, 먹 굵기, 한지색 비킴, 먹 비킴] (px, 비킴 = 먹 쪽 법선이 +). 한지색 끔(알파 0) = 예전 먹 획 그대로.
static func twin(thick: float, d: ChargeMarkerData) -> PackedFloat32Array:
	if d.aim_rim.a <= 0.0:
		return PackedFloat32Array([0.0, thick, 0.0, 0.0])
	var off := thick * d.aim_split * 0.5
	return PackedFloat32Array([thick * d.aim_rim_k, thick * d.aim_core_k, -off, off])


## 먹이 놓이는 쪽 (왼 법선 (-y, x) 기준 +1·-1): 휜 획은 안쪽, 곧은 획은 화면 아래쪽 (그늘처럼) — 부채 양옆이 서로 짝이 맞는다.
static func ink_side(pts: PackedVector2Array) -> float:
	var n := pts.size()
	var chord := pts[n - 1] - pts[0]
	var left := Vector2(-chord.y, chord.x)
	var bow := (pts[0] + pts[n - 1]) * 0.5 - pts[n / 2]
	if n > 2 and absf(bow.dot(left)) > chord.length_squared() * 0.02:
		return signf(bow.dot(left))
	return -1.0 if left.y < 0.0 or (left.y == 0.0 and left.x < 0.0) else 1.0


## 꺾은 길을 마디마다 두 빛깔 붓 획으로 (한지색 모두 먼저, 그 위에 먹). over = 마디 끝을 더 늘이는 몫.
static func _twin_path(canvas: CanvasItem, pts: PackedVector2Array, thick: float, a: float, d: ChargeMarkerData, over: float) -> void:
	var w := twin(thick, d)
	for k in 2:
		var col := d.aim_rim if k == 0 else d.aim_ink
		if w[k] <= 0.0:
			continue
		for i in range(1, pts.size()):
			var way := (pts[i] - pts[i - 1]).normalized()
			var off := Vector2(-way.y, way.x) * ink_side(PackedVector2Array([pts[i - 1], pts[i]])) * w[2 + k]
			InkPaint.along(canvas, InkPaint.STROKE, pts[i - 1] + off, pts[i] + off, w[k], Color(col, col.a * a), over)


## 색만 받는 부름(칼바람 부채)이 쓰는 공통 값.
static func base() -> ChargeMarkerData:
	if _base == null:
		_base = ChargeMarkerData.new()
	return _base


## 한 획 붓 띠: 그림(brush_line)을 줄 전체에 한 번 늘여 깐다 — 마디마다 뾰족한 붓끝이 이어져 가시처럼 보이지 않게 (12-27 순신 칼바람 조준).
## color = 먹 (알파에 충전·흐림이 들어 있다). 한지색 획도 같은 비율로 옅어진다. d를 안 넘기면 공통 값 (칼바람).
## 두 획을 삼각형 묶음 하나로 보내 그리기 횟수는 한 획과 같다.
static func brush_stroke(canvas: CanvasItem, pts: PackedVector2Array, thick: float, color: Color, d: ChargeMarkerData = null) -> void:
	var n := pts.size()
	if n < 2:
		return
	if d == null:
		d = base()
	var w := twin(thick, d)
	var side := ink_side(pts)
	var vs := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for layer in 2:  # 0 = 한지색, 1 = 먹
		if w[layer] <= 0.0:
			continue
		var col := color if layer == 1 else Color(d.aim_rim, clampf(d.aim_rim.a * color.a / maxf(d.aim_ink.a, 0.001), 0.0, 1.0))
		var from := vs.size()
		for i in n:
			var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var nn := Vector2(-t.y, t.x)
			var mid := pts[i] + nn * side * w[2 + layer]
			var u := float(i) / (n - 1)
			vs.append(mid - nn * w[layer] * 0.5)
			vs.append(mid + nn * w[layer] * 0.5)
			uvs.append(Vector2(u, 0.0))
			uvs.append(Vector2(u, 1.0))
			cols.append(col)
			cols.append(col)
			if i > 0:
				var k := from + i * 2
				idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, vs, cols, uvs, PackedInt32Array(), PackedFloat32Array(), InkPaint.STROKE.get_rid())


## 바닥 먹 꺾은선 (별자리): pts를 폭 width로 잇고 마디마다 점. c = 충전 0~1.
## dots = false면 마디 점 없이 매끈한 붓 선만 (순신 칼바람 부채, 12-27).
static func draw_polyline_aim(canvas: CanvasItem, pts: PackedVector2Array, width: float, c: float, d: ChargeMarkerData, dots := true) -> void:
	if pts.size() < 2:
		return
	var a := lerpf(d.aim_alpha_min, d.aim_alpha_max, c)
	InkPaint.path(canvas, InkPaint.STREAK, pts, width * 1.6, Color(d.aim_fill, d.aim_fill.a * a))  # 붓 획 마디 + 마디마다 먹 튐
	_twin_path(canvas, pts, d.aim_line_width * 4.2, a, d, 0.12)  # 별 잇는 선 = 털 갈라진 붓 한 획 (12-10 그림 검사 '평범한 직선')
	if not dots:
		return
	var w := twin(d.aim_line_width * 7.0, d)
	for k in 2:
		var col := d.aim_rim if k == 0 else d.aim_ink
		for i in (pts.size() if w[k] > 0.0 else 0):
			InkPaint.stamp(canvas, InkPaint.SPLAT, pts[i] + Vector2(0.0, w[2 + k]), i * 1.7, Vector2.ONE * w[k], Color(col, col.a * a))
