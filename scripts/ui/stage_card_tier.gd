class_name StageCardTier
extends RefCounted
## 전장 패의 지도 칸(난이도 배율 칸) 표시와 잠금 그림. 칸 = 그 영웅 전장 목록의 순서 (1·2·3칸), 칸이 높을수록 적이 세다.
## 오른쪽 아래 한 줄: 네모 셋 중 칸 수만큼 금빛으로 채워 "2칸". 잠긴 패는 자물쇠. 붉은색은 안 쓴다 (적 위험 전용).

const PIP := 24.0
const PIP_GAP := 10.0


## 패 r 오른쪽 아래: 네모 셋(칸 수만큼 채움) + "N칸". lit = 열렸거나 이긴 전장 (잠기면 어둡게).
static func draw_pips(c: CanvasItem, r: Rect2, tier: int, lit: bool) -> void:
	var w := PIP * 3.0 + PIP_GAP * 2.0
	var x0 := r.end.x - 20.0 - 120.0 * 0.5 - w * 0.5
	var y := r.end.y - 62.0
	var col := UiStyle.GOLD if lit else UiStyle.GOLD_DIM
	for k in 3:
		var p := Rect2(x0 + k * (PIP + PIP_GAP), y, PIP, PIP)
		if k < tier:
			c.draw_rect(p, Color(col, 0.9))
		c.draw_rect(p, Color(col, 0.9 if k < tier else 0.5), false, 2.0)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.end.x - 140.0, y + PIP + 24.0), "%d칸" % tier, 20,
		Color(UiStyle.PAPER, 0.8 if lit else 0.45), 120, Color(0, 0, 0, 0.6), 3)


## 자물쇠 (몸통 네모 + 윗고리 반원): 중심 ctr 위쪽에.
static func draw_lock(c: CanvasItem, ctr: Vector2) -> void:
	var col := Color(UiStyle.PAPER, 0.5)
	var body := Rect2(ctr + Vector2(-20.0, -32.0), Vector2(40.0, 30.0))
	c.draw_arc(body.position + Vector2(20.0, 0.0), 12.0, PI, TAU, 16, col, 4.0)
	c.draw_rect(body, col)
	c.draw_circle(body.get_center(), 4.0, Color(0.05, 0.04, 0.04, 0.9))
