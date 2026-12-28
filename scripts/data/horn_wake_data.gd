class_name HornWakeData
extends Resource
## 뿔나팔이 아군을 깨운 순간의 그림 (36, HornWakeFx): 부는 적에게서 깨어난 적 쪽으로 가는 소리 결 + 깨어난 적마다 발밑의 짧은 붓 자국.
## 고리도 빨강도 아니다 (피해·예고로 읽히지 않게). 수치만 여기, 획 재료는 strokes (그 전장 대장의 붓 획).

@export var strokes: AuraStrokeSet
@export_group("소리 결")
## 가장 많이 몇 가닥 (깨어난 적이 많으면 고르게 골라서).
@export var sound_max: int = 3
## 입 높이 (몸 반지름의 몫, 위로)와 거기서 떨어져 시작하는 거리(px).
@export var mouth_up: float = 1.6
@export var sound_from: float = 34.0
## 깨어난 적까지 거리의 이 몫까지만 뻗는다 (발밑 자국과 이어지되 덮지 않게).
@export var sound_reach: float = 0.8
## 획 굵기 배율 (strokes.width 기준)과 휨.
@export var sound_k: float = 1.0
@export var sound_bend: float = 0.18
@export_group("발밑 자국")
@export var foot_max: int = 10
## 자국 길이 (몸 반지름의 몫)와 굵기 배율, 발 자리 (몸 반지름의 몫, 아래로: 그림자가 0.7).
@export var foot_len: float = 4.2
@export var foot_k: float = 0.8
@export var foot_down: float = 0.9
## 소리가 닿은 뒤에 찍힌다 (초).
@export var foot_delay: float = 0.1
