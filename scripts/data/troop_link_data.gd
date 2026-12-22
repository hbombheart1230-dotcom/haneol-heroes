class_name TroopLinkData
extends Resource
## 합이 보이게 '먹 깃' (메인 12-22, 23용 한산 시안): 버퍼의 신호 → 전해짐 → 받음 → 끊김을 같은 짧은 붓 획으로 (TroopLink·TroopLinkLayer).
## 판정·수치·예고는 그대로 — 그림만. 고리·빨강·보라 없음.

enum Level { NOW, SIGNS, LINE_ON_BEAT }

## NOW = 지금 그대로 · SIGNS = 가 (먹 깃) · LINE_ON_BEAT = 나 (가 + FormationData.on_drum 대형이 북 마지막 박자에 겨눔).
@export var level: Level = Level.NOW
@export_group("몸짓")
## 북 치는 동작 (있는 시트 동작), 박자보다 이만큼 먼저 시작, 보이는 시간(초).
@export var pose: StringName = &"attack"
@export var pose_lead: float = 0.2
@export var pose_time: float = 0.45
@export_group("깃")
## 순간마다 보이는 시간(초).
@export var signal_time: float = 0.25
@export var fly_time: float = 0.2
@export var get_time: float = 0.35
@export var break_time: float = 0.4
## 획 길이 = 몸 반지름 × 이 배율, 굵기 = 길이 × width_k. 전해지는 획은 fly_px.
@export var length_k: float = 1.3
@export var width_k: float = 0.26
@export var fly_px: float = 84.0
## 한지빛 가장자리(px), 진하기 (발뒤꿈치 획은 heel_alpha).
@export var edge_px: float = 2.0
@export var alpha: float = 0.95
@export var heel_alpha: float = 0.6
@export_group("상한")
## 한 번에 날아가는 깃, 받은 적 표시(영웅 가까운 순), 받은 적 다시 고르는 간격(초).
@export var max_fly: int = 4
@export var max_marked: int = 8
@export var refresh: float = 0.1
