class_name ZoneHopMarkData
extends Resource
## 구역 넘기 표시 그림새 (ZoneHopMark, ZoneHopFeel.mark). 비면 예전 금빛 꺾쇠.
## 사용자 (0.4.3): "스테이지 넘어가는 화살표도 작화풍에 맞춰서 바꿔줘" → 수묵·먹 붓 그림풍. 붉은 인주는 적 위험 전용이라 안 쓴다.
## 밤바다 갑판(어두운 남색)에서 먹색은 묻히므로 획은 한지·금빛 쪽 밝은 색, 먹은 밑 번짐·테로만.

enum Look { CHEVRON, BRUSH_ARROW, STEPS, BANNER }
## 붓 발자국 끝 넘는 자리 획: 물결(배·바다) / 흙먼지(들판·목책) / 돌계단(궁궐 마당·월대) / 풀(풀숲).
enum Spot { WAVES, DUST, STAIRS, GRASS }

## CHEVRON = 예전 꺾쇠 / BRUSH_ARROW = 먹 붓 화살 획 / STEPS = 붓 발자국·물결 획 / BANNER = 깃발 소품.
@export var look: Look = Look.CHEVRON
## 밝은 획 색 (한지), 가는 속심 색 (금빛), 밑 번짐 먹 색.
@export var stroke_color: Color = Color(0.94, 0.9, 0.8, 0.95)
@export var core_color: Color = Color(0.78, 0.6, 0.18, 1.0)
@export var ink_color: Color = Color(0.06, 0.05, 0.06, 0.55)

@export_group("먹 붓 화살")
## 화살 길이·굵기(px), 머리 획 길이 몫, 앞뒤로 미끄러지는 폭(px).
@export var arrow_length: float = 170.0
@export var arrow_thick: float = 34.0
@export var head_frac: float = 0.4
@export var arrow_slide: float = 26.0

@export_group("붓 발자국")
## 영웅에서 난간까지 발자국 수·크기(px)·좌우 벌림(px), 불이 지나가는 빠르기(초당 한 바퀴).
@export var steps: int = 5
@export var step_size: float = 40.0
@export var step_side: float = 26.0
@export var step_flow: float = 0.8
## 첫 발자국은 영웅에서 step_start(px) 앞, 마지막은 끝 획 step_stop(px) 앞. 난간이 없으면 끝 자리는 화살 거리 + no_rail_reach(px).
@export var step_start: float = 70.0
@export var step_stop: float = 60.0
@export var no_rail_reach: float = 80.0
## 넘는 자리 획 종류 (그 땅에 맞게)와 색.
@export var spot: Spot = Spot.WAVES
@export var spot_color: Color = Color(0.94, 0.9, 0.8, 0.95)
## 넘는 자리 획 길이(px)·굵기(px)·줄 수.
@export var wave_length: float = 220.0
@export var wave_thick: float = 30.0
@export var wave_rows: int = 2
## 돌계단 층 수, 풀잎 수·굵기(px).
@export var stair_layers: int = 3
@export var grass_blades: int = 9
@export var grass_thick: float = 7.0

@export_group("깃발")
## 깃대 높이(px), 깃발 너비·높이(px), 펄럭임 빠르기(초당), 깃발 색.
@export var pole_height: float = 230.0
@export var flag_w: float = 120.0
@export var flag_h: float = 78.0
@export var flag_wave: float = 1.4
@export var flag_color: Color = Color(0.78, 0.6, 0.18, 0.95)

@export_group("안내 글")
## 글은 영웅 발밑 아래 text_below(px)에 (머리 위 대사·패 글, 화살 그림과 안 겹치게).
@export var text_below: float = 120.0
## 글 밑 먹 띠 (영웅 대사 먹 띠와 같은 그림): 높이 몫·좌우 여백(px)·옅은 번짐 진하기.
@export var band_height: float = 1.25
@export var band_pad_x: float = 60.0
@export var band_color: Color = Color(0.06, 0.05, 0.06, 0.78)
@export var band_soft_alpha: float = 0.3
