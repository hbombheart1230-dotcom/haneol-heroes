class_name CardTier
extends RefCounted
## 강화 패 등급 정하기와 그리기 (UpgradeCards가 부른다). 값은 CardTierData (data/ui/card_tier.tres).
## 12-01 등급 색을 29까지 쓰던 그대로 (사용자 12-27 "옛날꺼 그냥 그거 써", "일반은 흰색 스킬 파랑"): 붓 테두리 + 바깥 빛 + 아래 이름 띠.
##   일반 (하양, 빛 없음): 기술 밖 패 (공격 속도·막기·걸음·충전) · 기술 (파랑): 기술의 줄(row)을 채우는 패
##   짝패 (노랑) · 변형 (구리) · 비움: 나중 (지옥·특별)

enum Tier { COMMON, SKILL, PAIR, MAJOR, SPECIAL }


## 변형·짝패의 등급 색 (고른 뒤 써지는 이름, 12-25 사용자). 평소 패는 plain 그대로.
static func tint(u: UpgradeDef, plain: Color) -> Color:
	return CardTierData.get_default().color_of(of(u, false, null)) if FormPairArt.special(u) else plain


## 패 등급 (순수). major = 큰 변형 고르기, pair = 고르면 맞는 짝 (없으면 null).
static func of(u: UpgradeDef, major: bool, pair: SynergyDef) -> Tier:
	if FormPairArt.is_form(u):
		return Tier.MAJOR
	if FormPairArt.is_pair(u):  # 짝패는 큰 고르기 손에 나와도 '변형' 띠·구리 테가 붙지 않게 먼저
		return Tier.PAIR
	if major:
		return Tier.MAJOR
	if pair != null:
		return Tier.PAIR
	if u != null and u.row != &"":
		return Tier.SKILL
	return Tier.COMMON


## 바깥 빛 (테두리 밖으로 옅게 몇 겹). tint(알파 > 0)가 있으면 그 색으로 (갈래·형 테두리 색, BranchShow.edge).
static func draw_glow(c: CanvasItem, r: Rect2, t: Tier, k: float, tint: Color = Color(0, 0, 0, 0)) -> void:
	var d := CardTierData.get_default()
	var a := d.glow_of(t)
	if a <= 0.0:
		return
	var col := tint if tint.a > 0.0 else d.color_of(t)
	for i in 4:
		var g := d.glow_px * (i + 1) / 4.0
		c.draw_rect(r.grow(g), Color(col, a * k * (1.0 - i / 4.0) * 0.5), false, d.glow_px / 4.0 + 1.0)


## 아래 이름 띠 (패 맨 아래, 단계 글이 있으면 함께): 등급 색 바탕 + 어두운 글.
static func draw_name_band(c: CanvasItem, r: Rect2, t: Tier, level: String, bottom_pad: float, k: float) -> void:
	var d := CardTierData.get_default()
	var h := d.name_band_px
	var band := Rect2(r.position.x + 14.0, r.end.y - bottom_pad - h + 6.0, r.size.x - 28.0, h)
	c.draw_rect(band, Color(d.color_of(t), 0.92 * k))
	var tp := name_band_text(r.size.x, t, level)
	var px: int = tp[1]
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(band.position.x, band.position.y + h * 0.5 + px * 0.36), tp[0], px,
		Color(UiStyle.INK, k), band.size.x, Color(0, 0, 0, 0.0), 0)


## 이름 띠 글과 크기 [글, px] (띠 폭에 맞게 줄임): draw_name_band와 패 글자 예열(UpgradeCardWarm)이 같이 쓴다.
static func name_band_text(card_w: float, t: Tier, level: String) -> Array:
	var d := CardTierData.get_default()
	var text := Loc.t(d.name_of(t)) + ("  ·  " + Loc.t(level) if level != "" else "")
	var px := d.name_px
	while px > 14 and UiStyle.BODY_FONT.get_string_size(Loc.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > card_w - 38.0:
		px -= 1
	return [text, px]
