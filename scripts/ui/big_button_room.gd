class_name BigButtonRoom
extends RefCounted
## 큰 기술 단추를 켠 설정에서 아래쪽 그림·글이 그 단추 뒤에 깔리지 않게 (12-29): 단추 위 끝의 높이. 끈 설정(기본)에서는 아무것도 안 바꾼다.

const UP := 410.0  ## 화면 아래 끝에서 단추 위 끝까지 (TouchController: 가운데 300 + 반지름 110)
const GAP := 14.0


## 아래쪽에서 쓸 수 있는 가장 낮은 y (화면 px). 끈 설정이면 화면 아래 끝.
static func floor_y(screen_h: float) -> float:
	return screen_h - UP - GAP if GameSettings.skill_button_enabled else screen_h


## 화면 높이의 몫 top~low에 선 오른쪽 그림 묶음을 단추 위까지에 담는 크기 몫 (위 끝을 붙잡고 줄인다, 1 = 그대로).
static func fit(top: float, low: float, screen_h: float) -> float:
	if not GameSettings.skill_button_enabled or low <= top:
		return 1.0
	return clampf((floor_y(screen_h) / maxf(screen_h, 1.0) - top) / (low - top), 0.4, 1.0)
