class_name BranchCrackLook
extends Resource
## 땅 갈라짐 그림 수치만 (BranchCrackLayer가 그린다, 동작 BranchRuleCrack과 나눔 — 효과 쪽이 바꿔 끼움).
## 먹 갈색 마른 붓 금 (채움 없음) — 적 예고(빨강 채움·테)와 모양·색이 다르게. 몸 아래 층.

@export var tex: Texture2D
@export var color: Color = Color(0.1, 0.075, 0.06, 0.55)
## 금 굵기 (px)·꺾임 수·꺾임 폭 (px).
@export var thick: float = 9.0
@export var bends: int = 4
@export var bend_px: float = 7.0
## 나타남 (초): 앞에서 끝으로 금이 달려 나간다.
@export var open_time: float = 0.12
## 끝 이 비율부터 가장자리부터 마르듯 사라짐 (굵기 먼저, 알파 늦게).
@export var erode_from: float = 0.6
## 다시 솟을 때 굵기 배율.
@export var surge_thick: float = 1.6
@export var z: int = -1
