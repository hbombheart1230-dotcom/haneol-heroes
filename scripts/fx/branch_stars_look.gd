class_name BranchStarsLook
extends Resource
## 별 잇기 그림 수치만 (BranchStarsLayer가 그린다, 동작 BranchRuleStars와 나눔). 가늘고 옅은 먹 선 + 작은 먹 별 (메인 12-14:
## 적을 가리지 않게). 금·빨강·흰 X. 몸 아래 층.

@export var line_tex: Texture2D
@export var star_tex: Texture2D
@export var line_color: Color = Color(0.14, 0.18, 0.32, 0.32)
@export var star_color: Color = Color(0.2, 0.26, 0.46, 0.6)
@export var line_px: float = 4.0
@export var star_px: float = 18.0
## 별 끝 이 비율부터 작아지며 사라짐.
@export var erode_from: float = 0.6
@export var z: int = -1
