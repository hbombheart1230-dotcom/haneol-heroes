class_name SettingsFoot
extends RefCounted
## 설정 맨 아랫줄 작은 단추들 (SettingsScreen에서 나눔, 400줄 규칙): [시험] [만든 이들] [개인정보처리방침] [기록 보내기].
## 양옆 둘은 시험판에만 보인다. 정식 판에는 가운데 둘만 남는다 (자리는 같다).

## 개인정보처리방침 페이지 (Play Console에 넣은 주소와 같다. 글은 privacy-policy 가지의 index.html, 한국어·영어 한 쪽).
const PRIVACY_URL := "https://hbombheart1230-dotcom.github.io/haneol-heroes/"
const PRIVACY := "개인정보처리방침"
const H := 46.0
const SIDE_W := 112.0
const SHARE_W := 130.0
const EDGE := 12.0
const GAP := 6.0
const CREDITS_PART := 0.42  # 가운데 자리에서 "만든 이들" 몫 (나머지는 글자가 긴 방침)

## 주소를 여는 일 (시험에서 바꿔 끼운다).
static var opener: Callable = OS.shell_open


static func test_rect(p: Rect2) -> Rect2:
	return Rect2(p.position.x + EDGE, _y(p), SIDE_W, H)


static func share_rect(p: Rect2) -> Rect2:
	return Rect2(p.end.x - EDGE - SHARE_W, _y(p), SHARE_W, H)


static func credits_rect(p: Rect2) -> Rect2:
	return Rect2(p.position.x + EDGE + SIDE_W + GAP, _y(p), _middle(p) * CREDITS_PART, H)


static func privacy_rect(p: Rect2) -> Rect2:
	var w := _middle(p) * (1.0 - CREDITS_PART)
	return Rect2(share_rect(p).position.x - GAP - w, _y(p), w, H)


static func _y(p: Rect2) -> float:
	return p.end.y - 56.0


## 가운데 두 단추가 나눠 갖는 폭.
static func _middle(p: Rect2) -> float:
	return p.size.x - 2.0 * EDGE - SIDE_W - SHARE_W - 3.0 * GAP


## 누른 자리의 단추를 한다. 했으면 true. 낮은 단추라 누르는 자리는 틈까지.
static func press(s: SettingsScreen, pos: Vector2) -> bool:
	var p := s.panel_rect()
	if credits_rect(p).grow_individual(5, 3, 5, 10).has_point(pos):
		s.credits.open()
	elif privacy_rect(p).grow_individual(5, 3, 5, 10).has_point(pos):
		opener.call(PRIVACY_URL)
	elif FrameLogShare.available() and share_rect(p).grow_individual(5, 3, 12, 10).has_point(pos):
		var why := FrameLogShare.send()
		s._share_text = why if why != "" else FrameLogShare.LABEL
		s.queue_redraw()
	elif TestToggles.enabled() and test_rect(p).grow_individual(12, 3, 5, 10).has_point(pos):
		s.tests.open()
	else:
		return false
	return true


static func draw(s: SettingsScreen) -> void:
	var p := s.panel_rect()
	_button(s, credits_rect(p), "만든 이들", UiStyle.BUTTON_PX)  # 출처 표시·저작권 고지
	_button(s, privacy_rect(p), PRIVACY, UiStyle.BUTTON_PX)
	if FrameLogShare.available():
		_button(s, share_rect(p), s._share_text, UiStyle.BUTTON_PX)
	if TestToggles.enabled():
		_button(s, test_rect(p), "시험", UiStyle.BUTTON_PX)


static func _button(s: SettingsScreen, r: Rect2, label: String, px: int) -> void:
	UiStyle.button(s, r, label, label_px(label, px, r.size.x - 16.0))


## button()에 넘길 값 (그려지는 글자는 0.85배)으로, 폭에 드는 크기 (UiStyle.fit_px는 영어만 줄여, 좁은 화면의 한국어도 여기서 줄인다).
static func label_px(label: String, px: int, width: float) -> int:
	while px * 0.85 > UiStyle.NOTE_PX + 1 and UiStyle.BODY_FONT.get_string_size(Loc.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * 0.85)).x > width:
		px -= 1
	return px
