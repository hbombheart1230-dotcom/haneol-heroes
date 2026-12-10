class_name CoachTargets
extends RefCounted
## 조작 안내 화면이 밝힐 HUD 자리 (순수 계산): 물결 줄은 조작 안내 중 HUD가 숨기므로(hold_stage_title) 여기 없다. 숫자를 박지 않고 HUD가 쓰는 같은 값에서 읽어
## 폰·폴드 접힘·폴드 펼침 어느 화면 크기에서도 맞는다.


## 왼쪽 위 영웅 묶음 (초상·체력 띠·경지·처치 수).
static func hero_badge() -> Rect2:
	return Rect2(6.0, 6.0, HeroBadge.RIGHT + 4.0, HeroBadge.BOTTOM)


## 오른쪽 아래 기술: 단추를 켰으면 큰 둥근 단추, 아니면 기술 셋 표시 줄.
static func skills(vp: Vector2, button_enabled: bool, button_center: Vector2, button_radius: float) -> Rect2:
	if button_enabled:
		return Rect2(button_center - Vector2.ONE * button_radius, Vector2.ONE * button_radius * 2.0)
	return SkillButtonDrawer.status_rect(vp)


## 오른쪽 위 설정 톱니 (SettingsButton이 그리는 자리·크기, 기본 반지름 34).
static func settings(vp: Vector2) -> Rect2:
	var side := 34.0 * SettingsButton.ART_SCALE
	return Rect2(SettingsButton.center_in(vp) - Vector2.ONE * side * 0.5, Vector2.ONE * side)


static func rect_of(target: StringName, vp: Vector2, button_enabled: bool, button_center: Vector2, button_radius: float) -> Rect2:
	match target:
		&"hero_badge":
			return hero_badge()
		&"skills":
			return skills(vp, button_enabled, button_center, button_radius)
		&"settings":
			return settings(vp)
	return Rect2()


## 이름표를 놓을 자리: 밝힌 곳 아래(없으면 위)에 폭 w·높이 h, 화면 안으로 끼운다.
static func label_rect(hole: Rect2, vp: Vector2, w: float, h: float, drop: float = 0.0) -> Rect2:
	var x := clampf(hole.get_center().x - w * 0.5, 12.0, vp.x - w - 12.0)
	var y := hole.end.y + 14.0 + drop
	if y + h > vp.y - 12.0:
		y = hole.position.y - 14.0 - h
	return Rect2(x, clampf(y, 12.0, vp.y - h - 12.0), w, h)
