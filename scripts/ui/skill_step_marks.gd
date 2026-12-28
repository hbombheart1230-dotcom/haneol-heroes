class_name SkillStepMarks
extends RefCounted
## 기술 단추에 지금 몇 장인지 (시안, 사용자 12-28): 강화 패와 같은 점. 단추 아래쪽 호에 왼쪽 = 넓게, 오른쪽 = 많이.
## 두 줄이 다 차면 점 대신 금빛 붓 테, 변형을 고르면 구릿빛 테. 글자·새 그림 없음, 빨강 없음.

## 시안 견줌용 (0 없음, 1 점 = 가, 2 숫자 = 나). 정하면 뺀다.
static var look := 1

const DOT := 0.125      ## 점 반지름 (단추 반지름의 몫)
const STEP := 0.33      ## 점 사이 각 (라디안)
const GAP := 0.24       ## 두 무리 사이에 더 벌리는 각
const EDGE := 1.13      ## 다 찬 테의 반지름 몫
const BACK := Color(0.05, 0.04, 0.04, 0.85)


## 점 자리들 (왼쪽 넓게 n개, 오른쪽 많이 n개): 아래 가운데에서 양옆으로.
static func spots(center: Vector2, rim: float, n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for j in n * 2:
		var a := (j - (n * 2 - 1) * 0.5) * STEP + (GAP * 0.5 if j >= n else -GAP * 0.5)
		out.append(center + Vector2.from_angle(PI * 0.5 - a) * rim)
	return out


## defs[i]의 표시를 centers[i]에. r = 단추 반지름, rim = 점이 앉는 반지름. 같은 그림끼리 이어 그려 그리기 수를 아낀다.
static func draw(c: CanvasItem, defs: Array[SkillDef], centers: Array[Vector2], r: float, rim: float) -> void:
	if look == 0:
		return
	if look == 2:
		_draw_numbers(c, defs, centers, r, rim)
		return
	var n := SkillRows.full()
	var tier := CardTierData.get_default()
	var on: Array[Vector2] = []
	var off: Array[Vector2] = []
	for i in defs.size():
		if SkillRows.done(defs[i]):
			var col := tier.color_of(CardTier.Tier.MAJOR if defs[i].has_meta(&"form") else CardTier.Tier.PAIR)
			InkPaint.ring(c, centers[i], r * EDGE + 1.5, BACK)
			InkPaint.ring(c, centers[i], r * EDGE, col)
			continue
		var at := spots(centers[i], rim, n)
		for j in n * 2:
			var have := SkillRows.count(defs[i], &"wide" if j < n else &"many")
			(on if j % n < have else off).append(at[j])
	for p in on + off:
		c.draw_circle(p, r * DOT * 1.35, BACK)
	for p in off:
		InkPaint.ring(c, p, r * DOT, Color(UiStyle.PAPER, 0.6))
	for p in on:
		c.draw_circle(p, r * DOT, UiStyle.PAPER)


static func _draw_numbers(c: CanvasItem, defs: Array[SkillDef], centers: Array[Vector2], r: float, rim: float) -> void:
	var px := roundi(r * 0.56)
	for i in defs.size():
		var have := SkillRows.count(defs[i], &"wide") + SkillRows.count(defs[i], &"many")
		var p := centers[i] + Vector2.from_angle(PI * 0.25) * rim
		c.draw_circle(p, r * 0.36, BACK)
		UiStyle.text(c, UiStyle.BODY_FONT, p + Vector2(-r, px * 0.36), str(have), px, UiStyle.PAPER, r * 2.0, Color(0, 0, 0, 0), 0)
