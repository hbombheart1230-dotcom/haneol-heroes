class_name StageCardTier
extends RefCounted
## 전장 패의 지도 칸(난이도 배율 칸) 표시와 잠금 그림. 칸 = 그 영웅 전장 목록의 순서 (1·2·3칸), 칸이 높을수록 적이 세다.
## 오른쪽 아래 한 줄: 붓 점 셋 중 칸 수만큼 금빛으로 채워 "2칸". 잠긴 패는 자물쇠. 붉은색은 안 쓴다 (적 위험 전용).

const PIP := 24.0
const PIP_GAP := 10.0
const PIP_UP := 80.0  ## 점 줄 위 끝 (패 아래에서): "N칸" 글이 아래 테두리에 붙지 않게


## 패 r 오른쪽 아래: 붓 점 셋(칸 수만큼 채움) + "N칸". lit = 열렸거나 이긴 전장 (잠기면 어둡게).
static func draw_pips(c: CanvasItem, r: Rect2, tier: int, lit: bool) -> void:
	var w := PIP * 3.0 + PIP_GAP * 2.0
	var x0 := r.end.x - 20.0 - 120.0 * 0.5 - w * 0.5
	var y := r.end.y - PIP_UP
	var col := UiStyle.GOLD if lit else UiStyle.GOLD_DIM
	for k in 3:  # 붓 그림 (네모 없음, 2026-12-02 사용자): 찬 칸은 먹 번진 금빛 점, 빈 칸은 붓 고리만
		var ctr := Vector2(x0 + k * (PIP + PIP_GAP) + PIP * 0.5, y + PIP * 0.5)
		if k < tier:
			Ink.blob(c, ctr, PIP * 0.5, Color(col, 0.9), k * 2.3, 0.16)
		InkPaint.ring(c, ctr, PIP * 0.62, Color(col, 0.9 if k < tier else 0.55))
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.end.x - 140.0, y + PIP + 26.0), Loc.t("%d칸") % tier, UiStyle.NOTE_PX,
		Color(UiStyle.PAPER, 0.8 if lit else 0.45), 120, Color(0, 0, 0, 0.6), 3)


## 자물쇠 (몸통 네모 + 윗고리 반원): 중심 ctr 위쪽에.
static func draw_lock(c: CanvasItem, ctr: Vector2) -> void:
	var col := Color(UiStyle.PAPER, 0.5)
	var body := Rect2(ctr + Vector2(-20.0, -32.0), Vector2(40.0, 30.0))
	c.draw_arc(body.position + Vector2(20.0, 0.0), 12.0, PI, TAU, 16, col, 4.0)
	c.draw_rect(body, col)
	c.draw_circle(body.get_center(), 4.0, Color(0.05, 0.04, 0.04, 0.9))
