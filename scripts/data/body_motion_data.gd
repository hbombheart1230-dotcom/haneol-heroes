class_name BodyMotionData
extends Resource
## 기술 쓸 때 영웅 몸이 직접 치는 모습 (사용자 2026-12-08 '영웅이 직접 치는' 모션, 순신 1번 4타·반격에서 고름).
## 그림만 바꾼다: 판정·피해·플레이어 자리(맞는 자리, 카메라)는 그대로이고 몸 그림(PlayerView)만 돌거나 번쩍 옮겨 간다.
## SkillDef.body_motion에 붙인다. 시험판 비교 스위치(data/feel/test_toggles.tres)에서 비우면 예전 시전 동작 그대로.
## 실행은 BodyMotion.

enum Kind {
	SPIN,  ## 몸 돌려 베기: anims[0] 동작 + spin_sec초 동안 바라보는 쪽부터 한 바퀴 (휘감는 그림과 같은 쪽으로).
	BLINK,  ## 순간이동 세 벰: 벰마다 그 쪽으로 blink_px 앞에 번쩍(지나간 길 붓 자국) + anims[k] 동작, 끝나면 제자리.
	LEAP,  ## (조사용) 뛰어올라 내리찍기: anims[0] 뜀 0.12초 동안 몸 그림 leap_px 위로, 내려오며 anims[1].
}

@export var leap_px: float = 48.0
@export var kind: Kind = Kind.SPIN
## 몸 동작 이름 (SPIN은 [0]만, BLINK는 벰 k마다 anims[k % 크기]).
@export var anims: Array[StringName] = [&"attack3"]
@export_group("몸 돌려 베기 (SPIN)")
## 한 바퀴 시간(초)과 나눠 도는 칸 수 (8 = 8방향 시트).
@export var spin_sec: float = 0.32
@export var spin_steps: int = 8
@export_group("순간이동 세 벰 (BLINK)")
## 벰 하나에 머무는 시간(초). 벰의 판정 시각(cut_gap)과 따로 — 몸이 읽힐 만큼 (견본 12-07: cut_gap 0.08의 두 배).
@export var blink_step: float = 0.16
## 시전 자리에서 벰 쪽으로 몸이 나타나는 거리(px).
@export var blink_px: float = 120.0
## 마지막 벰 뒤 제자리로 돌아오기까지 더 기다리는 시간(초).
@export var blink_return: float = 0.05
## 번쩍 옮겨 갈 때 지나간 길 붓 자국 (비면 영웅 회피 자취 그림 DashStyleData.path_strip).
@export var streak_tex: Texture2D
@export var streak_width: float = 34.0
@export var streak_time: float = 0.18
