class_name HeroFlinchTier
extends Resource
## 영웅 맞는 반응 한 단계 (HeroFlinchData.small·big): 맞은 쪽으로 밀림·움찔 자세·한지색 번쩍·타격음.
## 입력은 막지 않는다 (밀림은 걷기 위에 더해지는 반동 Player.apply_recoil, 자세는 그림만).

## 맞은 반대쪽으로 밀리는 거리(px)·시간(초). 0이면 안 밀림.
@export var knock_px: float = 16.0
@export var knock_time: float = 0.08
## 움찔 자세 길이(초): 맞은 쪽 반대로 젖힘(px)·기울기(도)·찌그러짐 (가로, 세로), 시작이 가장 크고 줄어든다.
@export var pose_time: float = 0.12
@export var lean_px: float = 6.0
@export var tilt_deg: float = 7.0
@export var squash: Vector2 = Vector2(1.08, 0.92)
## 몸 위에 덮는 한지색 실루엣 번쩍 시간(초, 게임 시간 — 큰 한 방 멈춤(BigHitFeelData.stop_time) 동안은 늘어난다).
@export var flash_time: float = 0.06
## 타격음 (소리 묶음 이름, 비면 없음)과 높낮이.
@export var sfx: StringName = &"thud"
@export var sfx_pitch: float = 1.15
## 함께 울릴 소리 (큰 한 방: 북, 비면 없음).
@export var sfx_extra: StringName = &""
## 맞은 자리 먹 방울 수 (0이면 없음).
@export var drops: int = 0
