class_name StrokeRevealData
extends Resource
## 붓 획 그어짐 수치 (StrokeReveal, 시험 12-16 안 가). on은 시험 스위치 (data/feel/test_toggles.tres) — 기본 끔.

@export var on: bool = false
## 획이 끝까지 칠해지는 시간(초).
@export var draw_on: float = 0.08
## 수명 끝 몇 몫 동안 마르며 갉아지는지 (그 전은 그대로 머묾).
@export var erode_share: float = 0.45
## 마름 세기 (셰이더 erode_gain): 그림이 대부분 불투명이라 1보다 커야 갉아짐이 보인다.
@export var erode_gain: float = 2.0
@export_group("셰이더")
@export var soft: float = 0.12
@export var jitter: float = 0.18
@export var front_ink: float = 0.45
## 젖은 앞머리·마른 가장자리 먹빛 (순신 쪽빛 '나'에 맞춘 짙은 먹).
@export var ink: Color = Color(0.06, 0.08, 0.11, 1.0)
@export var noise_uv: float = 2.3
## 용 몸 띠: 꼬리가 먼저 마르는 몫.
@export var dragon_tail_dry: float = 0.5
