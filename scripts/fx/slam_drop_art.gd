class_name SlamDropArt
extends RefCounted
## 떨어지는 것 그림 (SlamWeight, SlamWeightData.falls DROP·POLE — 사용자 2026-12-04 개구리 '빨간 낙인' "떨어지는 것 보여 주기"):
## 침·단지 방울은 붓 방울(InkPaint.DOT) 둘 겹 + 밝은 종이 테, 깃대는 붓 획 한 줄 + 위 천 조각. 모두 붓 그림 (기본 도형 금지).
## 붉은색은 예고 전용이라 쓰지 않는다 (색은 데이터).


## 방울 하나 (가운데 at, 반지름 r): 밝은 테 → 몸 → 비친 빛. 날아오는 쪽으로 조금 길쭉하게.
static func drop(c: CanvasItem, at: Vector2, r: float, col: Color, halo: Color, fade: float, seed: float) -> void:
	var ang := 0.6 + 0.3 * sin(seed)
	if halo.a > 0.0:
		InkPaint.stamp(c, InkPaint.DOT, at, ang, Vector2(r * 2.5, r * 2.2), Color(halo, halo.a * fade))
	InkPaint.stamp(c, InkPaint.DOT, at, ang, Vector2(r * 2.15, r * 1.85), Color(col, col.a * fade))
	InkPaint.stamp(c, InkPaint.DOT, at + Vector2(-r * 0.3, -r * 0.35), ang, Vector2(r * 0.7, r * 0.55),
		Color(1.0, 1.0, 0.95, 0.45 * fade))  # 비친 빛


## 깃대 하나 (밑동 base, 길이 len): 밝은 테 획 위에 나무 획, 위쪽 천 조각 (먹빛 — 꽂힌 뒤 깃발 적이 제 색으로 선다).
static func pole(c: CanvasItem, base: Vector2, len: float, col: Color, halo: Color, fade: float) -> void:
	var top := base + Vector2(0, -len)
	var w := maxf(len * 0.07, 6.0)
	if halo.a > 0.0:
		InkPaint.along(c, InkPaint.STROKE, top, base, w + 6.0, Color(halo, halo.a * fade))
	InkPaint.along(c, InkPaint.STROKE, top, base, w, Color(col, col.a * fade))
	var cloth := Color(Ink.INK, 0.85 * fade)
	InkPaint.stamp(c, InkPaint.WASH_RECT, top + Vector2(len * 0.2, len * 0.14), 0.12,
		Vector2(len * 0.38, len * 0.26), cloth)
