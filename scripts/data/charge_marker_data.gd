class_name ChargeMarkerData
extends Resource
## 궁극기(충전 기술)를 모으는 동안 발밑에 깔리는 영웅별 표시: 그림 두 겹이 돌며 충전만큼 커지고 진해진다,
## 모으는 동안 작은 입자, 다 모이면 번쩍. HeroData.charge_marker에 붙인다 (없으면 공통 붓 고리).

@export_group("그림")
## 바깥 그림과 안쪽 그림 (반대로 돈다), 각 색.
@export var art: Texture2D
@export var art2: Texture2D
@export var tint: Color = Color(1, 1, 1, 1)
@export var tint2: Color = Color(1, 1, 1, 0.8)
## 지름(px): 충전 0일 때와 다 찼을 때. 안쪽 그림은 바깥의 inner_scale배.
@export var size_min: float = 90.0
@export var size_max: float = 190.0
@export var inner_scale: float = 0.6
## 회전 속도(라디안/초, 바깥·안쪽).
@export var spin: float = 1.5
@export var spin2: float = -2.5
## 투명도: 충전 0 → 다 찼을 때.
@export var alpha_min: float = 0.45
@export var alpha_max: float = 0.95

@export_group("입자·번쩍임")
## 모으는 동안 이 간격(초)마다 작은 입자 (물방울·불똥·별·꽃잎).
@export var spark_vfx: SkillVfxData
@export var spark_interval: float = 0.12
## 다 모인 순간 터지는 이펙트와 번쩍임 (시간·커지는 배율·밝기).
@export var full_vfx: SkillVfxData
@export var full_flash_time: float = 0.3
@export var full_flash_scale: float = 1.5
@export var full_flash_bright: float = 1.8
## 다 모인 순간 소리 (SoundBank 종류, 비우면 없음).
@export var full_sfx: StringName = &""
## 다 모인 순간 진동 (HapticBook charge_full, 무늬 '지금'일 때 한 번짜리 ms·세기, 0이면 없음). 0.4.5 C2.
@export var full_haptic_ms: int = 0
@export var full_haptic_amp: float = 0.0

@export_group("모으는 마디 (ChargeScaling.stages)")
## 발밑 고리 아래 마디 점: 반지름(px, 고리 바깥), 점 크기, 빈 마디 고리 색·찬 마디 색 (먹 바탕 위).
@export var pip_radius: float = 70.0
@export var pip_size: float = 7.0
@export var pip_empty: Color = Color(0.95, 0.91, 0.82, 0.6)
@export var pip_full: Color = Color(0.95, 0.91, 0.82, 0.95)
## 마디를 넘는 순간 소리 (마디마다 아주 조금 오른다 — 맑은 종의 계단은 오락실 소리, 12-25. 세종만 편경 .tres)와 고리가 잠깐 커지는 배율·시간.
@export var stage_sfx: StringName = &"mat_blade"
@export var stage_pitch_step: float = 0.04
@export var stage_pulse_scale: float = 1.18
@export var stage_pulse_time: float = 0.14

## 칸(0~stages)마다 고리가 머무는 크기 배율: 2칸부터 커진 채로 있어 지금 몇 칸인지 계속 보인다 (사용자 12-29 "기모으는 차이가 없는데?"). 비면 1.
@export var stage_size: PackedFloat32Array = PackedFloat32Array()
## 2칸이 차는 순간 다 찼을 때의 터짐(full_vfx)을 이 배율 크기로 한 번. 0이면 없음.
@export var stage_pop: float = 0.0

@export_group("조준 길 (SkillDef.charge_aim)")
## 이동 입력이 이 크기(0~1) 이상일 때만 방향을 바꾼다.
@export var aim_min_input: float = 0.35
## 먹선 길: 시작 거리(px, 발밑 고리 밖), 가운데 먹선 굵기, 화살촉 크기, 색 (띠·먹선), 투명도 (충전 0 → 다 참).
@export var aim_start: float = 46.0
@export var aim_line_width: float = 4.0
@export var aim_head: float = 26.0
@export var aim_fill: Color = Color(0.95, 0.91, 0.82, 0.28)
@export var aim_ink: Color = Color(0.09, 0.09, 0.11, 0.85)
@export var aim_alpha_min: float = 0.55
@export var aim_alpha_max: float = 1.0
## 어두운 바닥에서도 보이게 (35, 사용자 노량 '조준 선이 아예 안 보여'): 먹 획 옆에 한지색 획을 나란히 겹쳐 두 빛깔 한 획으로.
## 먹을 가운데 얹으면 어두운 바닥에서 두 줄로 보여서 서로 반대쪽으로 비켜 놓는다. 알파 0 = 예전처럼 먹 획만.
@export var aim_rim: Color = Color(0.95, 0.91, 0.82, 0.95)
## 굵기 (예전 먹 획 = 1): 한지색 획, 먹 획. 두 획 가운데 사이의 거리 (예전 굵기 비율).
@export var aim_rim_k: float = 1.15
@export var aim_core_k: float = 0.7
@export var aim_split: float = 0.42
## 원 조준: 한지색 고리(바깥)와 먹 고리(안)의 반지름 차 (반지름 비율).
@export var aim_ring_split: float = 0.035

@export_group("쿨타임 중 모으기")
## 모으기 기술이 아직 쿨타임일 때 꾹 누르면 (떼도 나가지 않음): 고리·마디·조준 길을 이 배율로 흐리게,
## 입자·다 찬 번쩍임·마디 소리는 내지 않고, 고리 아래에 남은 시간(숫자만)을 쓴다 (사용자 7ce32eb 결정 (c)).
## 색 규칙: 붉은 인주색은 적 위험 전용이라 쓰지 않는다 (한지색 글자 + 먹 테두리).
@export var wait_dim: float = 0.35
@export var wait_font_px: int = 42
@export var wait_color: Color = Color(0.95, 0.91, 0.82, 0.95)
@export var wait_outline: Color = Color(0.09, 0.09, 0.11, 0.9)
@export var wait_outline_px: int = 8
## 글자 자리: 발밑 고리 지름 × wait_ring_k (그림의 칠해진 아래쪽 끝, 바닥이라 납작) + wait_gap(px).
@export var wait_ring_k: float = 0.22
@export var wait_gap: float = 4.0

@export_group("부채 끝 칼빛 (도는 고리 대신, 12-18 사용자 '완전한 원은 순신 안 씀')")
## 켜면 도는 고리 그림(art·art2)을 그리지 않고, 모으기 기술 부채(cone_deg·radius)의 양 끝 선을 따라 칼빛이
## 모일수록 길고 굵게 차오른다 (ChargeEdgeLight). 다 모인 순간 = 겨눈 쪽 곧은 칼빛 한 줄 (full_flash_time 동안).
@export var edge_light: bool = false
## 켜면 양옆 부채 끝 칼빛(흰 가시)을 그린다. 순신 칼바람은 12-27에 끔 (다 모인 순간의 곧은 한 줄은 그대로).
@export var edge_sides: bool = true
@export var edge_color: Color = Color(0.92, 0.95, 1.0, 1.0)
## 칼빛 밑 먹 (순신 남색, 번진 가장자리·붓결).
@export var edge_ink: Color = Color(0.16, 0.22, 0.34, 0.85)
## 양 끝 칼빛 굵기(px): 충전 0 → 다 참.
@export var edge_width: Vector2 = Vector2(17, 40)
## 양 끝 칼빛 길이 (부채 반경 비율): 충전 0 → 다 참.
@export var edge_reach: Vector2 = Vector2(0.25, 1.0)
@export var full_line_color: Color = Color(0.95, 0.97, 1.0, 1.0)
@export var full_line_width: float = 46.0
## 다 모인 순간 양 끝 획이 가운데로 모이는 시간 (초).
@export var edge_merge_time: float = 0.05
