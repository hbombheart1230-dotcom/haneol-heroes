class_name DifficultyPick
extends RefCounted
## 전장 고르기 아래 줄 오른쪽 끝(엄지 자리)의 난이도 단추: 누를 때마다 보통 → 어려움 → 지옥 → 보통.
## 고른 값은 GameSettings.difficulty_id에 저장되고, 판 시작 때 RunConfig.difficulty_level로 넘어간다.
## 목록·이름·풀이는 data/difficulty/list.tres. 그림만 여기서 그린다 (붉은 먹은 적 위험 전용이라 쓰지 않음).

const WIDTH := 170.0
const HEIGHT := 96.0


static func rect(vp: Vector2) -> Rect2:
	return Rect2(vp.x - 24.0 - WIDTH, vp.y - 150.0, WIDTH, HEIGHT)


## 단추를 한 번 누름: 다음 단계로 바꾸고 저장. 바뀐 단계의 id.
static func press() -> StringName:
	var list := DifficultyList.get_default()
	GameSettings.difficulty_id = list.next_id(GameSettings.difficulty_id)
	GameSettings.save_settings()
	return GameSettings.difficulty_id


static func draw(c: CanvasItem, r: Rect2, pressed: bool) -> void:
	var e := DifficultyList.get_default().entry(GameSettings.difficulty_id)
	if e == null:
		return
	UiStyle.panel(c, r, UiStyle.LACQUER_RED if pressed else UiStyle.LACQUER, UiStyle.GOLD)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 28), "난이도", 18,
		Color(UiStyle.PAPER, 0.75), r.size.x, Color(0, 0, 0, 0.6), 3)
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.position.x, r.position.y + 64), e.title, 36, UiStyle.GOLD, r.size.x)
	UiStyle.text(c, UiStyle.BODY_FONT, Vector2(r.position.x, r.position.y + 88), "눌러서 바꾼다", 14,
		Color(UiStyle.PAPER, 0.55), r.size.x, Color(0, 0, 0, 0.6), 2)
