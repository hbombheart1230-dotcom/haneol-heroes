class_name DashTrailData
extends Resource
## 내닫기 흔적 (영웅마다 결, HeroData.dash_trail, PlayerGroundFx): 지나간 길에 먹 붓 획이 그어졌다 바래고,
## 길 위로 영웅 결 조각(순신 물방울·광개토 번개 조각·세종 금빛 글자 조각·사임당 먹 튐)이 몇 번 튄다.
## F3 (사용자: "내닫기 때도 흔적 같은 게 없네"). 붉은 인주는 쓰지 않는다 (적 위험 전용).

## 흔적 모양 (사용자 "영웅 특성 살려서 파도·번개·별·먹붓으로, 색감도"): 먹 붓 획 · 물결 · 번개 · 별가루.
## 그리기는 DashTrailDraw.
enum Style { BRUSH, WAVE, BOLT, STARS }
@export var style: Style = Style.BRUSH
## 물결: 높이(px), 한 물결 길이(px).
@export var wave_amp: float = 14.0
@export var wave_len: float = 110.0
## 번개: 마디 수, 옆 흔들림(px).
@export var bolt_segments: int = 7
@export var bolt_jitter: float = 20.0

## 붓 획: 밑 먹 색, 결 색(속), 굵기(px), 바래는 시간(초), 머리(도착 쪽) 굵기 몫.
@export var ink_color: Color = Color(0.06, 0.05, 0.06, 0.45)
@export var stroke_color: Color = Color(0.55, 0.8, 1.0, 0.75)
@export var width: float = 44.0
@export var life: float = 0.55
@export var core: float = 0.45
## 길 위로 튀는 결 조각 (비면 없음)과 튀는 수.
@export var flavor_vfx: SkillVfxData
@export var flavor_count: int = 3
## 사임당식 붓획 (12-20 광개토 '응'): 있으면 style 대신 brush_tex 띠가 brush 값으로 그어지고(0.24초 칠함 곡선, 붓끝 머리,
## 꼬리부터 마름) 밑 먹(ink_color)이 같이 깔린다. 색은 brush_vfx 그림 색 차례 (비면 기본). 비면 style 그대로.
@export var brush: SwingStripData
@export var brush_tex: Texture2D
@export var brush_vfx: SkillVfxData
@export var brush_bright: float = 1.0
## 이보다 짧은 내닫기(px)는 획을 남기지 않는다.
@export var min_length: float = 40.0
