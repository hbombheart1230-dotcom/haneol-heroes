class_name PilsalPaperData
extends Resource
## 필살 마지막 타의 접히는 종이 수치 (PilsalPaper, 묵포공 12-23): 판정·예고(PilsalRange FOLD)는 건드리지 않는다.

@export_group("접힘")
## 한 폭의 너비(px) · 줄마다 폭 수 · 굳은 때부터 치는 때까지를 1로 볼 때 폭마다 접히기 시작하고 닿는 때 (바깥 폭부터, 마지막 = 치는 순간).
@export var panel: float = 240.0
@export var starts: PackedFloat32Array = PackedFloat32Array([0.0, 0.14, 0.29, 0.46])
@export var lands: PackedFloat32Array = PackedFloat32Array([0.22, 0.4, 0.6, 1.0])
## 마지막 폭은 이 각(라디안)까지 서서 머리 위에 머물다가 끝의 이 몫 동안 내리친다.
@export var hang: float = 1.75
@export var slam: float = 0.16
## 줄 길이(px) · 가운데가 먼저 넘어가고 양 끝이 늦는 정도 (굳은 뒤 시간의 몫).
@export var length: float = 1800.0
@export var spread: float = 0.05
@export_group("종이")
## 굽음 용수철: 세기 · 흔들림 줄임 · 도는 빠르기에 뒤처지는 정도 · 가장 크게 굽는 각.
@export var bend_k: float = 320.0
@export var damp: float = 0.22
@export var lag: float = 0.09
@export var bend_max: float = 0.8
## 닿은 뒤 종이를 타고 양 끝으로 달리는 물결 (라디안) · 잦아듦. 선 종이의 높이를 화면 위로 보이는 몫.
@export var wave: float = 0.2
@export var calm: float = 5.0
@export var lift: float = 0.8
@export_group("끝")
## 맞은 영웅을 덮는 시간 · 덮인 채 있는 시간 · 걷히는 시간 (끊기면 이만큼에 바로).
@export var cover: float = 0.3
@export var held: float = 0.55
@export var leave: float = 0.35
@export var shake: float = 0.4
@export_group("빛과 색")
@export var light: Vector2 = Vector2(-0.45, 0.89)
@export var shade: float = 0.46
@export var back_lit: float = 0.8
@export var crease: float = 0.5
@export var paper: Color = Color(0.94, 0.9, 0.79)
@export var ink: Color = Color(0.08, 0.08, 0.075)
@export var gold: Color = Color(0.88, 0.63, 0.16)
