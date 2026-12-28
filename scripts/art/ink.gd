class_name Ink
extends RefCounted
## 수묵풍 임시 아트 도구 (코드로 그림, 외부 이미지 없음). 정식 아트로 교체 시 이 파일과 *_art.gd만 바꾼다.
## 붓 터치는 가장자리를 사인 잡음으로 흔든 다각형으로 흉내 낸다 (프레임마다 같은 모양이 되도록 seed 고정).

const PAPER := Color(0.92, 0.88, 0.79)
const INK := Color(0.09, 0.09, 0.11)
const INK_SOFT := Color(0.09, 0.09, 0.11, 0.35)
## 인주(낙관) 빨강: 적·위험 표시 **전용** (색 규칙, 사용자 2026-11-24 A안).
## 영웅 쪽(기술·검기·반격 글자·연타 글자·피해 숫자·기술 단추)은 이 계열(r≥0.6, g≤0.35, b≤0.3)을 쓰지 않고
## 금빛(GOLD)·흰색·영웅 대표색으로. test_color_rules가 영웅 데이터에 순적색이 다시 들어오면 잡는다.
const SEAL := Color(0.72, 0.13, 0.1)
## 이순신 쪽빛.
const INDIGO := Color(0.13, 0.27, 0.55)
const WATER := Color(0.25, 0.55, 0.85)
const GOLD := Color(0.78, 0.6, 0.18)


## 붓으로 찍은 듯한 덩어리 (원 기반, 가장자리 흔들림).
static func blob(canvas: CanvasItem, center: Vector2, radius: float, color: Color, seed: float = 0.0,
		rough: float = 0.12, squash: float = 1.0) -> void:
	var pts := PackedVector2Array()
	var n := 18
	for i in n:
		var a := TAU * i / n
		var wobble := 1.0 + rough * (sin(a * 3.0 + seed) * 0.6 + sin(a * 7.0 + seed * 2.3) * 0.4)
		pts.append(center + Vector2(cos(a), sin(a) * squash) * radius * wobble)
	canvas.draw_colored_polygon(pts, color)


## 양 끝이 가늘어지는 붓 획.
static func stroke(canvas: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var d := b - a
	if d.length_squared() < 0.01:
		return
	var n := d.orthogonal().normalized() * width * 0.5
	var mid := a + d * 0.35
	var pts := PackedVector2Array([a, mid + n, b, mid - n * 0.7])
	canvas.draw_colored_polygon(pts, color)


## 붓 획으로 그린 원호 (예고 테두리 등).
static func ring(canvas: CanvasItem, center: Vector2, radius: float, width: float, color: Color,
		squash: float = 0.6, seed: float = 0.0) -> void:
	var pts := PackedVector2Array()
	var n := 40
	for i in n + 1:
		var a := TAU * i / n
		var w := 1.0 + 0.04 * sin(a * 5.0 + seed)
		pts.append(center + Vector2(cos(a), sin(a) * squash) * radius * w)
	canvas.draw_polyline(pts, color, width)


## 먹물 튀김: 중심 덩어리 + 주변 작은 방울.
static func splash(canvas: CanvasItem, center: Vector2, radius: float, color: Color, seed: float = 0.0) -> void:
	blob(canvas, center, radius * 0.55, color, seed, 0.3)
	for i in 6:
		var a := seed * 1.7 + TAU * i / 6.0
		var d := radius * (0.8 + 0.3 * sin(seed + i))
		canvas.draw_circle(center + Vector2.from_angle(a) * d, radius * (0.12 + 0.06 * cos(i + seed)), color)


## 바닥 그림자 (옅은 먹 번짐).
static func shadow(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	InkPaint.stain(canvas, center, radius, Color(INK, 0.18), 0.4)  # 먹 번짐 판 (단색 덩어리 대신, 12-20)


## 큰 몸의 그늘: 가운데가 진하고 끝이 스러지는 번짐 한 장. 가장자리가 또렷한 WASH를 크기만 바꿔 겹치면 회색 계단 타원으로 보였다 (34).
const POOL := preload("res://data/vfx/shadow_pool.tres")
static func pool(canvas: CanvasItem, radius: float, color: Color) -> void:
	canvas.draw_texture_rect(POOL, Rect2(Vector2(-radius, -radius) * 1.2, Vector2(radius, radius) * 2.4), false, color)


## 무게감 그림자: 번진 옅은 가장자리 + 진한 먹 속 (발이 땅을 누르는 느낌). alpha = 속 진하기. 그림 판 하나라 매 프레임 할당 없음.
## F3 (사용자: "그림자가 너무 단순해서 무게감·질감이 없다"): 단색 다각형 대신 먹 번짐 판(InkPaint.WASH)을 납작하게 두 겹 —
## 넓고 옅게 번진 가장자리 + 좁고 진한 속. soft(대장)면 겹치지 않고 번짐 한 장(pool). 납작함·두 겹 크기·진하기는 CombatFeelData (shadow_*).
static func weight_shadow(canvas: CanvasItem, center: Vector2, radius: float, alpha: float, xf: Transform2D = Transform2D.IDENTITY, soft: bool = false) -> void:
	var f := Feedback.feel_data()
	canvas.draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(1.0, f.shadow_squash), 0.0, center))
	if soft:
		pool(canvas, radius * f.shadow_soft_scale, Color(INK, minf(alpha * 1.25, 1.0)))  # 겹치던 두 겹만큼 진하게
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	InkPaint.wash(canvas, Vector2.ZERO, radius * f.shadow_soft_scale, Color(INK, alpha * f.shadow_soft_alpha))
	InkPaint.wash(canvas, Vector2.ZERO, radius * f.shadow_core_scale, Color(INK, alpha * f.shadow_core_alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
