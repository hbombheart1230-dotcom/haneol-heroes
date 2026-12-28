class_name SkillStepMarks
extends RefCounted
## 기술 단추에 지금 몇 장인지 (시안, 사용자 12-28): 강화 패와 같은 점. 단추 그림 바로 밑 한 줄에 왼쪽 무리 = 넓게, 오른쪽 무리 = 많이.
## 두 줄이 다 차면 점 대신 금빛 붓 테, 변형을 고르면 구릿빛 붓 테. 글자·새 그림 없음, 빨강 없음.

## 시안 견줌용 (0 없음, 1 점 = 가, 2 숫자 = 나). 정하면 뺀다.
static var look := 1

const STEP_MAX := 0.265  ## 점 사이 (단추 그림 반 폭의 몫). 넷 + 넷이면 폭에 맞게 저절로 좁아진다
const GAP := 0.7         ## 두 무리 사이에 더 벌리는 폭 (점 사이의 몫)
const DOT := 0.42        ## 점 반지름 (점 사이의 몫)
const BACK := Color(0.05, 0.04, 0.04, 0.9)
const BACK_PX := 1.3
const GOLD := Color(1.0, 0.86, 0.3)
const COPPER := Color(0.93, 0.55, 0.27)


## 점 사이: n + n개가 단추 그림 폭(half × 2) 안에 든다.
static func step(half: float, n: int) -> float:
	return minf(half * STEP_MAX, half * 2.0 / (n * 2 - 1 + GAP + DOT * 2.0))


## defs[i]의 표시를 centers[i]에. half = 단추 그림 반 폭, low = 가운데에서 점 줄까지. 같은 그림끼리 이어 그려 그리기 수를 아낀다.
static func draw(c: CanvasItem, defs: Array[SkillDef], centers: Array[Vector2], half: float, low: float) -> void:
	if look == 0:
		return
	if look == 2:
		_draw_numbers(c, defs, centers, half)
		return
	var n := SkillRows.full()
	var s := step(half, n)
	for i in defs.size():
		if SkillRows.done(defs[i]):
			_frame(c, centers[i], half, BACK, half * 0.3)
	for i in defs.size():
		if SkillRows.done(defs[i]):
			_frame(c, centers[i], half, COPPER if defs[i].has_meta(&"form") else GOLD, half * 0.2)
	for i in defs.size():
		if SkillRows.done(defs[i]):
			continue
		for j in n * 2:
			var p := centers[i] + Vector2((j - (n * 2 - 1) * 0.5) * s + (GAP * s * 0.5 if j >= n else -GAP * s * 0.5), low)
			var have := SkillRows.count(defs[i], &"wide" if j < n else &"many")
			_dot(c, p, s * DOT + BACK_PX, BACK)
			_dot(c, p, s * DOT, UiStyle.PAPER if j % n < have else Color(UiStyle.PAPER, 0.28))


static func _dot(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	c.draw_texture_rect(InkPaint.DOT, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


## 네모 단추 둘레의 붓 네 획.
static func _frame(c: CanvasItem, at: Vector2, half: float, col: Color, thick: float) -> void:
	for k in 4:
		var a := at + Vector2(-half, -half).rotated(k * PI * 0.5)
		InkPaint.along(c, InkPaint.STROKE, a, at + Vector2(half, -half).rotated(k * PI * 0.5), thick, col, 0.08)


static func _draw_numbers(c: CanvasItem, defs: Array[SkillDef], centers: Array[Vector2], half: float) -> void:
	var px := roundi(half * 0.56)
	for i in defs.size():
		var have := SkillRows.count(defs[i], &"wide") + SkillRows.count(defs[i], &"many")
		var p := centers[i] + Vector2(half, half) * 0.72
		_dot(c, p, half * 0.4, BACK)
		UiStyle.text(c, UiStyle.BODY_FONT, p + Vector2(-half, px * 0.36), str(have), px, UiStyle.PAPER, half * 2.0, Color(0, 0, 0, 0), 0)
