class_name FoldPaperData
extends Resource
## 접히는 종이 폭 수치 (FoldPaper, 묵포공 '그림 폭 접기'): 펼침·접힘의 때, 종이 용수철, 빛과 색. 판정·예고(BossMarkData)는 건드리지 않는다.

@export_group("때 (초)")
## 예고의 이 몫 동안 굴러 펼쳐진다 · 접힌 채 있는 시간 · 도로 말려 사라지는 시간 · 접힘이 영웅 곁에서 양 끝까지 번지는 시간.
@export_range(0.1, 1.0) var open_k: float = 0.5
@export var held: float = 0.6
@export var roll: float = 0.34
@export var spread: float = 0.12
## 치기 taut초 앞부터 팽팽해지고 (출렁임이 멎고 두 축이 당겨진다), 마지막 snap초에 두 쪽이 일어서 **치는 바로 그 틀에** 맞부딪친다 (30).
@export var taut: float = 0.3
@export var snap: float = 0.1
@export var clap_angle: float = 1.52
## 팽팽할 때 축이 밖으로 당겨지는 몫 · 맞부딪친 뒤 구겨져 남는 각 (라디안).
@export var stretch: float = 0.012
@export var crumple: float = 0.32
## 앞쪽 종이가 맞부딪친 채 있는 시간 (그 뒤 누워 안의 영웅이 보인다).
@export var clap: float = 0.07
## 앞쪽 종이가 영웅을 덮는 시간: 끼인 순간만, 그 뒤로 영웅은 종이 위에 (메인 12-23).
@export var cover: float = 0.12
@export_group("종이 용수철")
## 눕힌·접는 힘 · 흔들림 줄임 몫 (1 = 안 출렁임) · 이웃 마디와 당기는 힘 · 종이 끝이 뒤처지는 정도와 따라오는 빠르기.
@export var soft_k: float = 90.0
@export var fold_k: float = 900.0
@export var damp: float = 0.36
@export var couple: float = 260.0
@export var lag: float = 0.1
@export var catch_up: float = 20.0
## 맞부딪친 뒤 종이를 타고 양 끝으로 달리는 물결: 세기(라디안) · 길이 따라 물결 수 · 빠르기 · 잦아듦.
@export var wave: float = 0.3
@export var wave_n: float = 4.0
@export var wave_speed: float = 26.0
@export var wave_calm: float = 3.2
@export_group("모양")
## 접는 각 (라디안): 뒤쪽 · 앞쪽 맞부딪칠 때 · 앞쪽 누운 뒤. 선 종이의 높이를 화면 위로 보이는 몫.
@export var back_angle: float = 1.42
@export var front_angle: float = 1.3
@export var front_rest: float = 0.34
@export var lift: float = 0.85
@export_group("빛과 색")
## 빛이 오는 쪽 (폭 방향, 높이) — 면마다 밝기가 달라진다. 접힌 선 그늘의 세기, 뒷면 밝기.
@export var light: Vector2 = Vector2(-0.45, 0.89)
@export var shade: float = 0.44
@export var crease: float = 0.5
@export var back_lit: float = 0.94
@export var paper: Color = Color(0.94, 0.9, 0.79)
## 바닥 그림이 종이에 비치는 몫 (전장 그림이 있을 때, 0 = 빈 종이) · 종이가 들린 자리에 드러나는 어두운 바닥.
@export_range(0.0, 1.0) var floor_mix: float = 0.72
@export var bare: float = 0.5
@export var ink: Color = Color(0.08, 0.08, 0.075)
@export var wood: Color = Color(0.33, 0.2, 0.09)
@export var knob: Color = Color(0.88, 0.63, 0.16)
