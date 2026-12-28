class_name HeroLineCutin
extends RefCounted
## 영웅 대사 컷인 그리기 (HeroLineView._draw가 부름, 사용자 12-09 "컷인은 반격때 말고 영웅 대사할때 조금 길게 1.5~2초"):
## 적 등장 소개(BossIntroDraw)와 짝 — 영웅은 왼쪽에서 밀려 들어오고, 먹 띠는 반대로 기울어 오른쪽부터 그어지며 쪽빛.
## 대사는 오른쪽 칸에 붓글씨로 (두 줄까지). 판을 멈추지 않고 입력도 막지 않는다 (그림만). 붓 그림만, 빨강 없음.


## k = 대사가 뜬 뒤 초, len = 컷인 길이.
static func draw(c: CanvasItem, vp: Vector2, hero: HeroData, text: String, look: HeroLineLook, k: float, len: float) -> void:
	var ease := 1.0 - pow(1.0 - clampf(k / maxf(look.cutin_in, 0.01), 0.0, 1.0), 3.0)
	var out := clampf((k - (len - look.cutin_out)) / maxf(look.cutin_out, 0.01), 0.0, 1.0)
	var cy := vp.y * look.cutin_y
	var h := vp.y * look.cutin_band
	BossIntroDraw.ink_band(c, Vector2(vp.x * 0.5, cy), vp.x * 1.5, h, look.cutin_tilt, look.cutin_tint, ease, out, true)
	var tex := hero.line_art if hero else null
	if tex:
		var u := clampf((k - look.cutin_in * 0.4) / 0.3, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 3.0)
		var size := art_size(vp, tex.get_size(), look.cutin_art_w)
		var x := vp.x * 0.02 - (1.0 - e) * vp.x * look.cutin_slide - out * vp.x * look.cutin_slide
		c.draw_texture_rect(tex, Rect2(Vector2(x, cy - size.y * 0.62), size), false, Color(1, 1, 1, e * (1.0 - out)))
	var stamp := clampf((k - look.cutin_in) / 0.2, 0.0, 1.0)
	if stamp <= 0.0 or text == "":
		return
	var a := stamp * (1.0 - out)
	var font := UiStyle.TITLE_FONT
	var px := look.cutin_font_px
	var tw := vp.x * look.cutin_text_w
	var lines := font.get_multiline_string_size(Loc.t(text), HORIZONTAL_ALIGNMENT_CENTER, tw, px, 2).y / float(px)
	var top := Vector2(vp.x * look.cutin_text_x, cy - (px * 1.2 * maxf(lines, 1.0)) * 0.5 + px * 0.9)
	var s := Loc.t(text)
	InkPlate.paint(c, plate(s, look, vp, top.y), Color(0.02, 0.03, 0.08, 0.66 * a))  # 대사 뒤 먹 번짐 (Codex 12-09 "대사가 배경과 겹쳐 안 읽힘")
	c.draw_multiline_string_outline(font, top, s, HORIZONTAL_ALIGNMENT_CENTER, tw, px, 2, look.outline_px,
		Color(UiStyle.INK, 0.9 * a))
	c.draw_multiline_string(font, top, s, HORIZONTAL_ALIGNMENT_CENTER, tw, px, 2, Color(UiStyle.PAPER, a))


## 순수: 영웅 그림 크기. 9:16보다 네모난 화면(폴드 안쪽)에서는 9:16 폰만큼만: 너비를 따라 커져 초상·체력·대장 막대를 덮었다 (12-29).
static func art_size(vp: Vector2, tex: Vector2, part: float) -> Vector2:
	var w := minf(vp.x, vp.y * 9.0 / 16.0) * part
	return Vector2(w, w * tex.y / tex.x)


## 순수: 대사(옮긴 글, 두 줄까지) 뒤 먹 번짐 자리. base = 첫 줄 밑줄.
static func plate(s: String, look: HeroLineLook, vp: Vector2, base: float) -> Rect2:
	var px := look.cutin_font_px
	var tw := vp.x * look.cutin_text_w
	var font := UiStyle.TITLE_FONT
	var size := font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, tw, px, 2)
	var row := font.get_height(px)
	return InkPlate.around(vp.x * look.cutin_text_x + tw * 0.5, base, px, maxi(roundi(size.y / row), 1), size.x, row / px)
