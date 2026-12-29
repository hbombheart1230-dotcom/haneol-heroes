class_name EnemyNameTag
extends RefCounted
## 네임드(정예·보스) 머리 위 이름표: 적 이름(정예 금빛, 보스 붉은 금빛) + 그 위에 변종 이름(철갑·질풍 등).
## 보통 적은 이름을 그리지 않는다. Enemy._draw에서 부른다.

const NAME_PX := 28
## 중장 이름 (사용자 12-25 '체력 게이지가 너무 커, 가리지 않게'): 위쪽 띠에도 이름이 있어 작게.
const MID_NAME_PX := UiStyle.NOTE_PX
## 중장 이름 글자색 (한지빛, 밝은 바닥에서도 읽히게 먹 테와 함께).
const MID_NAME_COLOR := Color(0.96, 0.92, 0.8)
const BOSS_PX := 34
const AFFIX_PX := UiStyle.NOTE_PX
const BOSS_COLOR := Color(1.0, 0.55, 0.35)


## 중장의 막대 윗변 높이 (적 기준 y, EnemyBars가 적는다): 그림 머리 위. 예전 자리(몸 반지름 × 3.2)는 큰 그림의 가슴에 걸려 이름이 몸 뒤로 숨었다.
const TAG_Y := &"name_tag_y"
## 중장 머리 위 막대 + 이름의 높이 (px): 방패·북 같은 머리 위 표식은 이만큼 더 위로.
const STACK := 47.0


## 이름을 EnemyBars가 몸 그림 위에 그리는 적 (대장, 12-29: 큰 대장 이름이 제 몸 뒤에 숨었다). 자리·크기는 그대로고 층만 다르다.
const OVER := &"name_over_body"
## 큰 글("경지 오름"·"광폭 · 무적")이 이름 자리에 떠 있는 동안 이름·성질 글이 쉬는 적 (EnemyBars가 단다).
const REST := &"name_rests"


static func base_y(e: Enemy) -> float:
	return float(e.get_meta(TAG_Y, -e.body_radius * 3.2))


static func stack(e: Enemy) -> float:
	return STACK + InkUiStyle.default().heavy_bar_lift if e.has_meta(TAG_Y) else 0.0


## 이름 글자 크기: 보스 크게, 중장(EnemyBars가 자리를 적은 것) 작게, 그 밖의 네임드 보통.
static func name_px(e: Enemy) -> int:
	if e.data != null and e.data.is_boss:
		return BOSS_PX
	return MID_NAME_PX if e.has_meta(TAG_Y) else NAME_PX


static func shows_name(e: Enemy) -> bool:
	return e.data != null and (e.data.is_elite or e.data.is_boss) and e.data.display_name != ""


## 이름 글자가 차지하는 자리 (월드 좌표, EnemyBars가 겹침을 본다). 이름이 없으면 빈 자리.
static func rect(e: Enemy) -> Rect2:
	if not shows_name(e):
		return Rect2()
	var shown := BossIntroDraw.name_only(e.data.display_name)
	var px := BossBanner.fit_px(shown, name_px(e), 360.0)
	var w := UiStyle.TITLE_FONT.get_string_size(Loc.t(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return Rect2(e.global_position + Vector2(-w * 0.5, base_y(e) - 10.0 - px), Vector2(w, px + 22.0))


## 이름 한 줄을 at(적 자리, 그리는 곳 기준)에. 반환: 글자 크기.
static func draw_name(c: CanvasItem, e: Enemy, at: Vector2, a: float = 1.0) -> int:
	if not shows_name(e):
		return 0
	var boss := e.data.is_boss
	var shown := BossIntroDraw.name_only(e.data.display_name)  # 칭호는 소개 카드에만 (사용자 12-10 안 가)
	var px := BossBanner.fit_px(shown, name_px(e), 360.0)  # 긴 이름·영어가 360 칸을 넘지 않게
	UiStyle.text(c, UiStyle.TITLE_FONT, at + Vector2(-180, base_y(e) - 10.0), shown, px,
		Color(BOSS_COLOR if boss else (MID_NAME_COLOR if e.has_meta(TAG_Y) else UiStyle.GOLD), a), 360.0, Color(0, 0, 0, 0.9 * a), 8)
	return px


static func draw(e: Enemy) -> void:
	if e.has_meta(REST):
		return
	var y := base_y(e) - 10.0  # 체력 막대(EnemyBars) 바로 위
	if shows_name(e):
		var px := NAME_PX
		if not (e.has_meta(TAG_Y) or e.has_meta(OVER)):  # 중장·대장 이름은 EnemyBars가 몸 그림 위에 그린다
			px = draw_name(e, e, Vector2.ZERO)
		y -= px + 4.0
	var traits := String(e.get_meta(&"trait_label", ""))
	if traits != "":  # 중간 우두머리 성질 (어려움 이상, MidBossTraits)
		UiStyle.text(e, UiStyle.TITLE_FONT, Vector2(-120, y), traits, AFFIX_PX, UiStyle.GOLD, 240.0, Color(0, 0, 0, 0.75), 5)
		y -= AFFIX_PX + 2.0
	if e.affix and e.affix.label != "":
		UiStyle.text(e, UiStyle.TITLE_FONT, Vector2(-60, y), e.affix.label, AFFIX_PX, e.affix.rim_color, 120.0,
			Color(0, 0, 0, 0.75), 5)
