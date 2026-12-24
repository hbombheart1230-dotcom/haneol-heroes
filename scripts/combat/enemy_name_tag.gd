class_name EnemyNameTag
extends RefCounted
## 네임드(정예·보스) 머리 위 이름표: 적 이름(정예 금빛, 보스 붉은 금빛) + 그 위에 변종 이름(철갑·질풍 등).
## 보통 적은 이름을 그리지 않는다. Enemy._draw에서 부른다.

const NAME_PX := 28
const BOSS_PX := 34
const AFFIX_PX := 22
const BOSS_COLOR := Color(1.0, 0.55, 0.35)


static func shows_name(e: Enemy) -> bool:
	return e.data != null and (e.data.is_elite or e.data.is_boss) and e.data.display_name != ""


## 이름 글자가 차지하는 자리 (월드 좌표, EnemyBars가 겹침을 본다). 이름이 없으면 빈 자리.
static func rect(e: Enemy) -> Rect2:
	if not shows_name(e):
		return Rect2()
	var shown := BossIntroDraw.name_only(e.data.display_name)
	var px := BossBanner.fit_px(shown, BOSS_PX if e.data.is_boss else NAME_PX, 360.0)
	var w := UiStyle.TITLE_FONT.get_string_size(Loc.t(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return Rect2(e.global_position + Vector2(-w * 0.5, -e.body_radius * 3.2 - 10.0 - px), Vector2(w, px + 22.0))


static func draw(e: Enemy) -> void:
	var y := -e.body_radius * 3.2 - 10.0  # 체력 막대(EnemyBars) 바로 위
	if shows_name(e):
		var boss := e.data.is_boss
		var shown := BossIntroDraw.name_only(e.data.display_name)  # 칭호는 소개 카드에만 (사용자 12-10 안 가)
		var dim := float(e.get_meta(EnemyBars.DIM, 1.0))  # 중장끼리 이름이 겹치면 겨눈 것만 또렷
		var px := BossBanner.fit_px(shown, BOSS_PX if boss else NAME_PX, 360.0)  # 긴 이름·영어가 360 칸을 넘지 않게
		UiStyle.text(e, UiStyle.TITLE_FONT, Vector2(-180, y), shown, px,
			Color(BOSS_COLOR if boss else UiStyle.GOLD, dim), 360.0, Color(0, 0, 0, 0.9 * dim), 8)
		y -= px + 4.0
	var traits := String(e.get_meta(&"trait_label", ""))
	if traits != "":  # 중간 우두머리 성질 (어려움 이상, MidBossTraits)
		UiStyle.text(e, UiStyle.TITLE_FONT, Vector2(-120, y), traits, AFFIX_PX, UiStyle.GOLD, 240.0, Color(0, 0, 0, 0.75), 5)
		y -= AFFIX_PX + 2.0
	if e.affix and e.affix.label != "":
		UiStyle.text(e, UiStyle.TITLE_FONT, Vector2(-60, y), e.affix.label, AFFIX_PX, e.affix.rim_color, 120.0,
			Color(0, 0, 0, 0.75), 5)
