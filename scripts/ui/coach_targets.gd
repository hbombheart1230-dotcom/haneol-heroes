class_name CoachTargets
extends RefCounted
## 조작 안내 화면이 밝힐 HUD 자리 (순수 계산): 숫자를 박지 않고 HUD가 쓰는 같은 값에서 읽어
## 폰·폴드 접힘·폴드 펼침 어느 화면 크기에서도 맞는다.


## 왼쪽 위 영웅 묶음 (초상·체력 띠·경지·처치 수).
static func hero_badge() -> Rect2:
	return Rect2(6.0, 6.0, HeroBadge.RIGHT + 4.0, HeroBadge.BOTTOM)


## 위 가운데 물결 진행 점 줄 (HUD._draw_wave_track과 같은 가운데·줄 높이).
static func wave_row(vp: Vector2) -> Rect2:
	var st := InkUiStyle.default()
	var cx := (BossBarDrawer.TOP_FREE.x + vp.x - 70.0) * 0.5
	var half := st.wave_max_width * 0.5 + 70.0
	return Rect2(cx - half, st.wave_row_y - 34.0, half * 2.0, 68.0)


## 오른쪽 아래 기술: 단추를 켰으면 큰 둥근 단추, 아니면 기술 셋 표시 줄.
static func skills(vp: Vector2, button_enabled: bool, button_center: Vector2, button_radius: float) -> Rect2:
	if button_enabled:
		return Rect2(button_center - Vector2.ONE * button_radius, Vector2.ONE * button_radius * 2.0)
	return SkillButtonDrawer.status_rect(vp)


static func rect_of(target: StringName, vp: Vector2, button_enabled: bool, button_center: Vector2, button_radius: float) -> Rect2:
	match target:
		&"hero_badge":
			return hero_badge()
		&"wave_row":
			return wave_row(vp)
		&"skills":
			return skills(vp, button_enabled, button_center, button_radius)
	return Rect2()


## 이름표를 놓을 자리: 밝힌 곳 아래(없으면 위)에 폭 w·높이 h, 화면 안으로 끼운다.
static func label_rect(hole: Rect2, vp: Vector2, w: float, h: float) -> Rect2:
	var x := clampf(hole.get_center().x - w * 0.5, 12.0, vp.x - w - 12.0)
	var y := hole.end.y + 14.0
	if y + h > vp.y - 12.0:
		y = hole.position.y - 14.0 - h
	return Rect2(x, clampf(y, 12.0, vp.y - h - 12.0), w, h)
