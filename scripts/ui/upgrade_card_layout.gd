class_name UpgradeCardLayout
extends RefCounted
## 강화 패 한 장의 글 자리 (순수 계산): 줄마다 글·글꼴·크기·색과 실제 글자 상자(Rect2)를 위에서부터 쌓는다.
## 글씨는 줄이지 않는다. 값 줄이 많으면 패가 길어지고(UpgradeCards가 needed_height로 키움),
## "지금 → 뒤"가 패 폭보다 넓으면 "지금" / "→ 뒤" 두 줄로 나눈다. 단계 글("새 강화")은 패 맨 아래.

## 설명 줄 수: 한국어는 3줄 그대로, 영어는 말이 길어 4줄까지 (한국어 패 모습은 그대로).
static func desc_lines() -> int:
	return 4 if Loc.english else 3


## 미리 보기 한 줄의 줄 수 상한: 한국어는 2줄 그대로, 영어는 말이 길어 4줄까지.
static func hint_lines() -> int:
	return 4 if Loc.english else 2


enum Role { BAND, SKILL, NAME, DESC, LABEL, VALUE, LEVEL, HINT }

## 미리 보기 줄 색 (UpgradeCardHints): 값과 갈리게 옅은 옥색.
const HINT_COLOR := Color(0.78, 0.93, 0.84)


## 평소 손의 제목, 한 번에 차는 칸 수 차례 (1 · 2 · 3 · 4, 한 줄은 많아야 네 칸): 쌓인 패를 합쳐 주는 손은 왜 여러 칸이 차는지 말한다
## (12-27 사용자 "이렇게 두개씩 차는건 뭐야?").
const TITLES: Array[String] = ["강화를 하나 고르세요",
	"패 두 장 몫! 두 칸씩 찹니다",
	"패 세 장 몫! 세 칸씩 찹니다",
	"패 네 장 몫! 네 칸씩 찹니다"]


## 손에서 실제로 가장 많이 차는 칸 수로 말한다 (남은 칸이 적으면 gain보다 덜 찬다, UpgradeCards.steps_of): 점이 깜빡이는 수와 같게.
static func title(c: UpgradeCards) -> String:
	var n := 1
	for u in c.choices:
		n = maxi(n, c.steps_of(u))
	return TITLES[mini(n, TITLES.size()) - 1]


## 한 줄: 화면 글 그리기와 겹침 시험이 같은 값을 쓴다.
static func row(role: Role, text: String, font: Font, px: int, col: Color, left: float, width: float, base: float) -> Dictionary:
	var sw := font.get_string_size(Loc.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box := Rect2(left + (width - sw) * 0.5, base - font.get_ascent(px), sw, font.get_ascent(px) + font.get_descent(px))
	return {"role": role, "text": text, "font": font, "px": px, "color": col, "pos": Vector2(left, base), "width": width,
		"box": box}


## 그림 자리 (패 r 안): 패 폭을 거의 다 쓴다.
static func icon_rect(c: UpgradeCards, r: Rect2) -> Rect2:
	var s := minf(r.size.x - 28.0, 280.0)
	return Rect2(Vector2(r.get_center().x - s * 0.5, r.position.y + 16.0), Vector2(s, s))


## 패 i장의 글: 이름과 한 줄뿐 (30, 사용자 12-25 "너무 빽빽해"). 값·단계·미리 보기 글은 패 화면에 두지 않는다.
static func rows(c: UpgradeCards, u: UpgradeDef, r: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var y := icon_rect(c, r).end.y + c.icon_gap
	var sk := c.build.target_of(u.mods[0].target) as SkillDef if c.build and not u.mods.is_empty() else null
	var who: String = u.who if u.who != "" else (sk.display_name if sk else Loc.t(u.title).split(" · ")[-1])  # 옮긴 뒤에 자른다 (잘라 놓으면 영어에서 안 옮겨짐)
	var end := SkillRows.finish_of(c.build, u) if SkillRows.completes(c.build, u, c.steps_of(u)) else null
	var last := u.top_word != "" and int(c.stacks.get(u.id, 0)) >= SkillRows.TOP - 1  # 이번에 받는 것이 넷째 장
	var word: String = end.word if end else (u.top_word if last else u.word if u.word != "" else (u.line if u.line != "" else u.description))
	var parts := [[Role.SKILL, Loc.t(who), UiStyle.BODY_FONT, c.skill_px, UiStyle.PAPER, 1],
		[Role.NAME, Loc.t(word, Loc.CARD).replace("\n", " "), UiStyle.TITLE_FONT, c.name_px, UiStyle.GOLD, 2]]
	var d := FormPairUiData.get_default()
	if FormPairArt.is_form(u):  # 변형: 어느 쪽인지 · 이름 · 한 줄
		parts = [[Role.SKILL, Loc.t(d.side_word(u.side)), UiStyle.BODY_FONT, c.skill_px, UiStyle.PAPER, 1]]
	elif FormPairArt.is_pair(u):  # 짝패: 두 기술 · 이름 · 한 줄
		var both := PackedStringArray()
		for slot in u.pair:
			var s := FormPairArt.skill_at(c.build, slot)
			both.append(Loc.t(s.display_name) if s else "")
		parts = [[Role.SKILL, " + ".join(both), UiStyle.BODY_FONT, c.skill_px, UiStyle.PAPER, 1]]
	if FormPairArt.special(u):
		parts.append_array([[Role.NAME, FormPairArt.name_of(u), UiStyle.TITLE_FONT, d.pair_name_px, UiStyle.GOLD, 1],
			[Role.DESC, Loc.t(u.line), UiStyle.BODY_FONT, d.pair_line_px, UiStyle.PAPER, 1]])
	for p: Array in parts:
		var fit := UpgradeCards.wrap_fit(p[2], p[1], p[3], r.size.x - 20.0, p[5])
		if p[0] == Role.SKILL and FormPairArt.is_pair(u) and (fit[1] < d.pair_who_min_px or fit[0].size() > 1):
			continue  # 두 기술 이름이 길어 깨알이 되면 (영어) 뺀다: 맞물린 두 그림이 이미 말한다
		var even := r.size.x - 20.0  # 두 줄이면 고르게 나눈다 ("칼바람이 세 번 더 / 벤다"처럼 한 낱말만 떨어지지 않게)
		while fit[0].size() == 2 and even > r.size.x * 0.4:
			even -= 6.0
			var got := UpgradeCards.wrap_lines(p[2], p[1], fit[1], even, 99)
			if got.size() > 2:
				break
			fit[0] = got
		for line: String in fit[0]:
			var base: float = y + (p[2] as Font).get_ascent(fit[1])
			out.append(row(p[0], line, p[2], fit[1], p[4], r.position.x, r.size.x, base))
			y = base + (p[2] as Font).get_descent(fit[1]) + c.row_gap
		y += c.block_gap
	return out


## 모은 수 점이 있는 패인가 (변형·짝패는 없음).
static func has_dots(u: UpgradeDef) -> bool:
	return u.max_stacks > 1 and not FormPairArt.special(u)


## 이 패의 글이 다 들어가는 높이 (점과 이름 띠 위로 level_gap만큼 띄움).
static func needed_height(c: UpgradeCards, u: UpgradeDef, width: float) -> float:
	var r := Rect2(0, 0, width, 10000.0)
	var bottom := 0.0
	for it in rows(c, u, r):
		if it["role"] != Role.LEVEL:
			bottom = maxf(bottom, (it["box"] as Rect2).end.y)
	return bottom + (0.0 if FormPairArt.special(u) else c.level_gap) + (UpgradeCards.DOT_R * 2.0 if has_dots(u) else 0.0) \
		+ CardTierData.get_default().name_band_px + c.bottom_pad  # 아래 등급 이름 띠는 늘
