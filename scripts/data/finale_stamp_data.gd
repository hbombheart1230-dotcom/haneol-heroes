class_name FinaleStampData
extends Resource
## 우두머리 격파 '승리' 찍힘 (FinaleStamp, BossFinaleFx가 부른다): 큰 북 한 번, 우두머리 자리에서 먹이 번지고, 화면 가운데 붓글씨가 찍힌다.
## 값은 data/ui/finale_stamp.tres. 붉은 인주는 적 위험 전용이라 글자는 한지색·금색 (영웅 쪽 승리).

@export var text: String = "승리"
@export var font_px: int = 230
@export var color: Color = Color(0.97, 0.93, 0.82)
@export var edge_color: Color = Color(0.86, 0.68, 0.32)
## 길이: 기본값은 예전 값. data/ui/finale_stamp.tres에 약 1.5배 (사용자 2026-11-30 "지금보다 길게": 늦춤 0.75, 머묾 1.95, 사라짐 0.7, 먹 1.35; 찍힘 0.18 그대로).
## 마지막 일격 뒤 이만큼(초, 실제 시간) 있다가 찍힌다. 큰 북은 같은 때.
@export var delay: float = 0.5
## 찍히는 시간(크게 시작해 제 크기로)과 시작 배율, 머무는 시간, 사라지는 시간.
@export var stamp_time: float = 0.18
@export var stamp_scale: float = 1.7
@export var hold_time: float = 1.3
@export var fade_time: float = 0.45
## 화면 세로 위치 (0~1).
@export var y_at: float = 0.66
## 큰 북 소리 종류 (SoundBank).
@export var drum_sfx: StringName = &"gugak_buk"
## 먹 번짐: 우두머리 자리에서 퍼지는 먹 얼룩 수와 퍼지는 거리(px), 걸리는 시간(초).
@export var ink_count: int = 9
@export var ink_reach: float = 230.0
@export var ink_time: float = 0.9
