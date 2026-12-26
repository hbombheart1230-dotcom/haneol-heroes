class_name WaveBladeData
extends Resource
## 순신 짝패 '물결 탄 칼바람'의 값 (32, 메인 12-26): 파도격의 길을 타고 나가는 큰 초승달 셋 (WaveBlades · WaveBladeFx).

@export_group("초승달")
## 긋는 획 (29의 푸른 칼바람 초승달 말투, BladeCutFx). 나가는 동안 떠 있는 초는 길이 ÷ 빠르기로 정한다.
@export var cut: BladeCutData
## 차례로 나가는 초승달의 보이는 폭 (px, 길을 가로지르는 쪽). 셋째가 가장 크다.
@export var across: PackedFloat32Array = PackedFloat32Array([92.0, 112.0, 146.0])
## 휜 깊이 (폭의 몫).
@export var bend_k: float = 0.42
## 맞는 폭 ÷ 보이는 폭 (적 몸 가운데까지).
@export var hit_k: float = 0.96
@export_group("길과 때")
## 파도격의 마지막 타 뒤 첫 초승달까지, 초승달 사이 (초).
@export var after: float = 0.04
@export var gap: float = 0.17
## 나가는 빠르기 (초당 px): 대장 몸 위를 지나는 것이 0.1초를 넘지 않게.
@export var speed: float = 1250.0
## 영웅에서 가장 먼 끝 (px)과 화면 가장자리에서 남기는 px.
@export var reach: float = 340.0
@export var edge_margin: float = 12.0
## 영웅 바로 뒤로 이만큼 붙은 적까지.
@export var back: float = 20.0
@export_group("피해")
## 파도격 한 번 총 피해의 몫, 초승달마다 배율 (셋째가 가장 세다).
@export var ratio: float = 0.2
@export var share: PackedFloat32Array = PackedFloat32Array([0.9, 0.9, 1.2])
@export_group("물보라")
## 지나간 자리에서 두 갈래로 갈라지는 흰 물보라: 마르는 초, 벌어지는 빠르기, 진하기.
@export var spray_dry: float = 0.26
@export var spray_open: float = 11.0
@export var spray_a: float = 0.9
## 셋째가 길 끝에서 부서질 때 흩어지는 획.
@export var crash: BladeCutData
@export var crash_shake: float = 0.25
@export var crash_sfx: StringName = &"mat_water"
