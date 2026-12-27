class_name ChargeAim
extends RefCounted
## 충전 조준 (SkillDef.charge_aim, 순수 로직 + 바닥 먹선 길): 모으기 시작할 때 바라보던 방향에서 시작해,
## 모으는 동안 이동 입력(한 손: 누른 손가락을 끄는 쪽, 두 손: 이동 손가락)이 min_input 이상이면 그쪽으로 돌린다.
## 손을 뗄 때 흔들리는 마지막 작은 움직임은 min_input 아래라 방향을 바꾸지 않는다. 놓으면 SkillContext.aim_dir로.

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
	var ink := Color(d.aim_ink, d.aim_ink.a * a)
	InkPaint.along(canvas, InkPaint.STREAK, from, to, width * 1.6, Color(d.aim_fill, d.aim_fill.a * a))
	InkPaint.along(canvas, InkPaint.STROKE, from, to, maxf(d.aim_head * 0.9, d.aim_line_width * 4.0), ink)
	var head := d.aim_head * 1.6
	InkPaint.stamp(canvas, InkPaint.ARROW_HEAD, to + dir * head * 0.1, dir.angle(), Vector2(head, head), ink)


## 바닥 먹 원 (자리를 잡는 기술: 낙뢰·화폭): center(영웅 발밑 기준)에 반경 r. c = 충전 0~1.
static func draw_circle_aim(canvas: CanvasItem, center: Vector2, r: float, c: float, d: ChargeMarkerData) -> void:
	if r <= 0.0:
		return
	var a := lerpf(d.aim_alpha_min, d.aim_alpha_max, c)
	InkPaint.wash(canvas, center, r, Color(d.aim_fill, d.aim_fill.a * a))  # 먹 번짐 원판 + 붓 고리 (평평한 원·선 고리 없음)
	InkPaint.ring(canvas, center, r * 1.04, Color(d.aim_ink, d.aim_ink.a * a))


## 바닥 먹 꺾은선 (별자리): pts를 폭 width로 잇고 마디마다 점. c = 충전 0~1.
## dots = false면 마디 점 없이 매끈한 붓 선만 (순신 칼바람 부채, 12-27).
## 한 획 붓 띠: 그림(brush_line)을 줄 전체에 한 번 늘여 깐다 — 마디마다 뾰족한 붓끝이 이어져 가시처럼 보이지 않게 (12-27 순신 칼바람 조준).
static func brush_stroke(canvas: CanvasItem, pts: PackedVector2Array, thick: float, color: Color) -> void:
	var n := pts.size()
	if n < 2:
		return
	var vs := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nn := Vector2(-t.y, t.x) * thick * 0.5
		var u := float(i) / (n - 1)
		vs.append(pts[i] - nn)
		vs.append(pts[i] + nn)
		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 1.0))
		cols.append(color)
		cols.append(color)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, vs, cols, uvs, PackedInt32Array(), PackedFloat32Array(), InkPaint.STROKE.get_rid())


static func draw_polyline_aim(canvas: CanvasItem, pts: PackedVector2Array, width: float, c: float, d: ChargeMarkerData, dots := true) -> void:
	if pts.size() < 2:
		return
	var a := lerpf(d.aim_alpha_min, d.aim_alpha_max, c)
	InkPaint.path(canvas, InkPaint.STREAK, pts, width * 1.6, Color(d.aim_fill, d.aim_fill.a * a))  # 붓 획 마디 + 마디마다 먹 튐
	InkPaint.path(canvas, InkPaint.STROKE, pts, d.aim_line_width * 4.2, Color(d.aim_ink, d.aim_ink.a * a))  # 별 잇는 선 = 털 갈라진 붓 한 획 (12-10 그림 검사 '평범한 직선')
	for i in (pts.size() if dots else 0):
		InkPaint.stamp(canvas, InkPaint.SPLAT, pts[i], i * 1.7, Vector2.ONE * d.aim_line_width * 7.0, Color(d.aim_ink, d.aim_ink.a * a))
