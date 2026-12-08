class_name BossHpLines
extends RefCounted
## 우두머리 체력 줄 (사용자 12-08 레이드 '체력바를 여러 줄로'): 막대를 BossFeelData.hp_lines 칸으로 먹 획 눈금을 긋고,
## 남은 줄 수 '×N'을 막대 아래 오른쪽(단계 점 왼쪽)에 쓴다. 단계 문턱 눈금(금빛)이 그 줄에 있어 '몇 줄 뒤 단계'가 읽힌다.
## 막대 채우기·자국·광폭 그림은 그대로 (온 막대 기준).

const TICK_COL := Color(0.05, 0.04, 0.05, 0.55)
const LABEL_COL := Color(0.98, 0.9, 0.7)


## 남은 줄 수 (체력 비율 pct, 줄 n). 0이면 0.
static func left(pct: float, n: int) -> int:
	if n <= 0 or pct <= 0.0:
		return 0
	return mini(ceili(pct * n - 0.0001), n)


static func draw(c: CanvasItem, r: Rect2, b: Enemy, pips_w: float) -> void:
	var n := b.data.boss_feel.hp_lines if b.data and b.data.boss_feel else 0
	if n <= 1:
		return
	for i in range(1, n):
		var x := r.position.x + r.size.x * float(i) / n
		InkPaint.along(c, InkPaint.EDGE, Vector2(x, r.position.y + 4.0), Vector2(x, r.end.y - 4.0), 4.0, TICK_COL, 0.04)
	var k := left(b.health.percent(), n)
	var t := "×%d" % k
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.end.x - pips_w - 70.0, r.end.y + 4.0), t, 30, LABEL_COL, 64.0, Color(0, 0, 0, 0.95), 8)
