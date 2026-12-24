class_name TitleSeal
extends RefCounted
## 도장 색 셋 (12-24): 이김 먹빛, 어려움 주홍, 지옥 금박. 새 그림 없이 있는 붓·번짐만. 보라 없음.

const INK := Color(0.1, 0.07, 0.05, 0.92)
const VERMILION := Color(0.62, 0.13, 0.08, 0.92)
const GOLD_LEAF := Color(0.55, 0.41, 0.08, 0.92)
## 새 칭호가 도장 찍히듯 번지는 시간 (초).
const BLOOM := 0.7


static func color(level: int) -> Color:
	return GOLD_LEAF if level >= 2 else (VERMILION if level == 1 else INK)


## 판 끝 두 줄 (기록 띠 안): 이름 아래 칭호 한 줄(+새로 땄으면 한 번 번짐), 그 아래 다음에 노릴 것 하나.
static func draw(c: CanvasItem, b: Rect2, r: Dictionary) -> void:
	var level := int(r.get("level", 0))
	var y := b.position.y + 126.0
	if r.has("title"):
		var age := (Time.get_ticks_msec() - int(r.get("title_at", 0))) / 1000.0
		var w := minf(UiStyle.TITLE_FONT.get_string_size(Loc.t(String(r["title"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x, b.size.x - 120.0)
		if bool(r.get("title_new", false)) and age < BLOOM:  # 처음 딴 것: 도장 찍히듯 한 번 번짐
			var k := 1.0 - age / BLOOM
			InkPaint.wash(c, Vector2(b.get_center().x, y - 10.0), (w * 0.5 + 40.0) * (1.0 + 0.3 * (1.0 - k)), Color(color(level), 0.55 * k))
		InkPaint.wash(c, Vector2(b.get_center().x - w * 0.5 - 22.0, y - 10.0), 9.0, color(level).lightened(0.15))  # 이름 앞 작은 도장 점
		UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(b.position.x, y), Loc.t(String(r["title"])), UiStyle.fit_px(UiStyle.TITLE_FONT,
			Loc.t(String(r["title"])), 28, b.size.x - 120.0), UiStyle.GOLD, b.size.x)
	if r.has("goal"):
		var g := Loc.t("다음에 노릴 것: %s") % Loc.t(String(r["goal"]))
		UiStyle.text(c, UiStyle.BODY_FONT, Vector2(b.position.x, y + 30.0), g, UiStyle.fit_px(UiStyle.BODY_FONT, g, 20, b.size.x - 40.0),
			Color(UiStyle.PAPER, 0.7), b.size.x)
