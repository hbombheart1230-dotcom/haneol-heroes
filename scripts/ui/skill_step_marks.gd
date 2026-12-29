class_name SkillStepMarks
extends Control
## 기술 표시 줄에 지금 몇 장인지 (사용자 12-28 '가'): 강화 패와 같은 점. 단추 그림 바로 밑 한 줄에 왼쪽 무리 = 넓게, 오른쪽 무리 = 많이.
## 두 줄이 다 차면 점 대신 금빛 가는 붓 테, 변형을 고르면 구릿빛 붓 테. 셈은 SkillRows 그대로.
## Hud 내닫기·기술 단추 층의 자식: 단추는 초당 20번 다시 그려도 이 표시는 보이는 것이 바뀔 때만 다시 그린다.

enum Look { DOTS, FULL, FORMED }

const STEP_MAX := 0.265  ## 점 사이 (단추 그림 반 폭의 몫). 넷 + 넷이면 폭에 맞게 저절로 좁아진다
const GAP := 0.7         ## 두 무리 사이에 더 벌리는 폭 (점 사이의 몫)
const DOT := 0.42        ## 점 반지름 (점 사이의 몫)
const BACK := Color(0.05, 0.04, 0.04, 0.9)
const BACK_PX := 1.3
const FRAME := 0.1        ## 붓 테 굵기 (단추 그림 반 폭의 몫)
const FRAME_BACK := 0.15  ## 그 밑 먹 테
const FRAME_AT := 1.075   ## 테 가운데 자리: 먹 테 안쪽 끝이 그림 끝에 닿는다 (그림을 가리지 않게)
const FRAME_OVER := 0.025  ## 획 끝이 모서리를 넘는 몫 (우물 정자로 삐져나와 이름 글에 닿지 않게)
const GOLD := Color(1.0, 0.86, 0.3)
const COPPER := Color(0.93, 0.55, 0.27)

var hud: Hud
var _shown: Array = []


static func make(p_hud: Hud) -> SkillStepMarks:
	var m := SkillStepMarks.new()
	m.name = "Steps"
	m.hud = p_hud
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


func _process(_delta: float) -> void:
	refresh()


## 보이는 것이 바뀌었으면 다시 그리게 하고 true.
func refresh() -> bool:
	var now := looks(hud.controller if hud else null)
	if now == _shown:
		return false
	_shown = now
	queue_redraw()
	return true


func _draw() -> void:
	paint(self, _shown)


## 지금 보일 표시들: 단추마다 [가운데, 그림 반 폭, 점 줄까지 거리, 한 줄 칸 수, 넓게, 많이, Look].
static func looks(controller: TouchController) -> Array:
	var out := []
	if controller == null or controller.skill_caster == null:
		return out
	for s: Array in SkillButtonDrawer.step_spots(controller):
		var def: SkillDef = s[0]
		var look := Look.DOTS
		if SkillRows.done(def):
			look = Look.FORMED if def.has_meta(&"form") else Look.FULL
		out.append([s[1], s[2], s[3], SkillRows.full(), SkillRows.count(def, &"wide"), SkillRows.count(def, &"many"), look])
	return out


## 점 사이: n + n개가 단추 그림 폭(half × 2) 안에 든다.
static func step(half: float, n: int) -> float:
	return minf(half * STEP_MAX, half * 2.0 / (n * 2 - 1 + GAP + DOT * 2.0))


## 점 n + n개의 자리 (단추 가운데 기준).
static func dot_at(j: int, n: int, half: float, low: float) -> Vector2:
	var s := step(half, n)
	return Vector2((j - (n * 2 - 1) * 0.5) * s + (GAP * s * 0.5 if j >= n else -GAP * s * 0.5), low)


## 같은 그림끼리 이어 그려 그리기 수를 아낀다.
static func paint(c: CanvasItem, list: Array) -> void:
	var framed := list.filter(func(l: Array) -> bool: return l[6] != Look.DOTS)
	for l: Array in framed:
		_frame(c, l[0], l[1], BACK, l[1] * FRAME_BACK)
	for l: Array in framed:
		_frame(c, l[0], l[1], COPPER if l[6] == Look.FORMED else GOLD, l[1] * FRAME)
	for l: Array in list:
		if l[6] != Look.DOTS:
			continue
		var n: int = l[3]
		var r := step(l[1], n) * DOT
		for j in n * 2:
			var p: Vector2 = l[0] + dot_at(j, n, l[1], l[2])
			var have: int = l[4] if j < n else l[5]
			_dot(c, p, r + BACK_PX, BACK)
			_dot(c, p, r, UiStyle.PAPER if j % n < have else Color(UiStyle.PAPER, 0.28))


static func _dot(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	c.draw_texture_rect(InkPaint.DOT, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


## 네모 단추 둘레의 붓 네 획.
static func _frame(c: CanvasItem, at: Vector2, half: float, col: Color, thick: float) -> void:
	var h := half * FRAME_AT
	for k in 4:
		InkPaint.along(c, InkPaint.STROKE, at + Vector2(-h, -h).rotated(k * PI * 0.5), at + Vector2(h, -h).rotated(k * PI * 0.5), thick, col, FRAME_OVER)
