class_name TitleSeal
extends RefCounted
## 도장 색 셋 (12-24): 이김 먹빛, 어려움 주홍, 지옥 금박. 새 그림 없이 있는 붓·번짐만. 보라 없음.
## 칭호는 결과 판 위쪽에 크게 (이 화면의 주인공): 앞에 도장 색 인장, 양옆 붓 획, 새로 딴 때만 먹이 한 번 번진다. 아래 작은 글로 '다음에 노릴 것'.

const INK := Color(0.1, 0.07, 0.05, 0.92)
const VERMILION := Color(0.62, 0.13, 0.08, 0.92)
const GOLD_LEAF := Color(0.55, 0.41, 0.08, 0.92)
## 새 칭호가 도장 찍히듯 번지는 시간 (초).
const BLOOM := 0.7
const BIG_PX := 44
const COMPACT_PX := 30


static func color(level: int) -> Color:
	return GOLD_LEAF if level >= 2 else (VERMILION if level == 1 else INK)


## 결과 판(panel) 위쪽 큰 칭호. compact = 판 아래 줄이 이미 있을 때의 작은 꼴 (글 한 줄만, 다음 목표 없음).
static func draw_big(c: CanvasItem, panel: Rect2, r: Dictionary, compact: bool = false) -> void:
	if not r.has("title"):
		return
	var level := int(r.get("level", 0))
	var px := COMPACT_PX if compact else BIG_PX
	var y := panel.position.y + (346.0 if compact else 296.0)
	var name := Loc.t(String(r["title"]))
	var room := panel.size.x - 190.0
	var fpx := UiStyle.fit_px(UiStyle.TITLE_FONT, name, px, room, 24)
	var w := UiStyle.TITLE_FONT.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).x
	var cx := panel.get_center().x
	var my := y - fpx * 0.32
	if bool(r.get("title_new", false)):  # 처음 딴 것: 도장 찍히듯 먹이 한 번 번진다
		var age := (Time.get_ticks_msec() - int(r.get("title_at", 0))) / 1000.0
		if age < BLOOM:
			var k := 1.0 - age / BLOOM
			InkPaint.wash(c, Vector2(cx, my), (w * 0.5 + 40.0) * (1.0 + 0.25 * (1.0 - k)), Color(color(level), 0.45 * k))
	var seal := Vector2(cx - w * 0.5 - 26.0, my)  # 앞 인장: 도장 색 번짐 + 금빛 테
	InkPaint.wash(c, seal, 13.0, color(level).lightened(0.12))
	InkPaint.ring(c, seal, 16.0, Color(UiStyle.GOLD, 0.8))
	for s in [-1.0, 1.0]:  # 양옆 짧은 붓 획
		var x0: float = cx + s * (w * 0.5 + (62.0 if s < 0.0 else 18.0))
		Ink.stroke(c, Vector2(x0, my), Vector2(x0 + s * 52.0, my), 5.0, Color(UiStyle.GOLD, 0.6))
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(panel.position.x, y), name, fpx, UiStyle.GOLD, panel.size.x, Color(0, 0, 0, 0.8), 6)
	if not compact:
		draw_goal(c, panel, r, y + 30.0)


## 다음에 노릴 것 한 줄 (작은 글).
static func draw_goal(c: CanvasItem, panel: Rect2, r: Dictionary, y: float) -> void:
	if not r.has("goal"):
		return
	var g := Loc.t("다음에 노릴 것: %s") % Loc.t(String(r["goal"]))
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(panel.position.x, y), g, UiStyle.fit_px(UiStyle.BODY_FONT, g, 20, panel.size.x - 60.0),
		Color(UiStyle.PAPER, 0.72), panel.size.x, Color(0, 0, 0, 0.6), 3)
