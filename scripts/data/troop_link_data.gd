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
@export var signal_time: float = 0.32
@export var fly_time: float = 0.28
@export var get_time: float = 0.45
@export var break_time: float = 0.6
## 획 길이 = 몸 반지름 × 이 배율, 굵기 = 길이 × width_k. 전해지는 획은 fly_px.
@export var length_k: float = 2.2
@export var width_k: float = 0.3
@export var fly_px: float = 130.0
## 먹 심의 굵기 몫 (나머지가 한지빛 가장자리: 어두운 바닥에서도 읽히게), 진하기 (발뒤꿈치 획은 heel_alpha).
@export var core_k: float = 0.5
@export var alpha: float = 0.95
@export var heel_alpha: float = 0.8
## 층 z: 몸(0) 위, 영웅 검기(4)·영웅 곁 예고 채움(21)·예고 테(22) 아래. 획은 몸 바깥에서 시작해 제 몸을 덮지 않는다.
@export var layer_z: int = 1
@export_group("상한")
## 한 번에 날아가는 깃, 받은 적 표시(영웅 가까운 순), 받은 적 다시 고르는 간격(초).
@export var max_fly: int = 4
@export var max_marked: int = 8
@export var refresh: float = 0.1
