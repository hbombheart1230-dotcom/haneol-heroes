class_name HornWakeData
extends Resource
## 뿔나팔이 아군을 깨우는 그림 (36, HornWakeFx, 깨우는 난이도에서만): 부는 동안 소리 결이 입에서 자라 깨우는 순간 깨어난 적에게 닿고,
## 깨어난 적의 발 그림자에 짧은 붓 자국이 찍힌다. 고리도 빨강도 아니다 (피해·예고로 읽히지 않게). 획 재료는 있는 바람 그림.

@export_group("소리 결")
## 머리가 말린 결 (첫 가닥 하나만)과 나머지 곧은 결.
@export var curl: AuraStrokeSet
@export var plain: AuraStrokeSet
## 가닥마다 [입에서 떨어져 시작하는 거리(px), 휨 (길이의 몫), 굵기 배율, 자라기 시작하는 때 (부는 시간의 몫)]. 줄 수 = 가장 많은 가닥 수.
@export var ways: Array[Vector4] = [Vector4(34, 0.18, 1.0, 0.0), Vector4(48, -0.1, 1.0, 0.18), Vector4(40, 0.06, 0.65, 0.34)]
## 입 높이 (몸 반지름의 몫, 위로).
@export var mouth_up: float = 1.6
## 부는 동안 자라는 몫. 남은 몫은 깨우는 순간 arrive초에 뻗어 닿는다.
@export var grown: float = 0.7
@export var arrive: float = 0.08
## 부는 시간의 이 몫이 지나서야 기절한 적이 생기면 결은 없다 (자라다 만 채 튀어나오지 않게).
@export var start_by: float = 0.3
## 불다 끊기면 이만큼(초)에 옅어진다.
@export var cut: float = 0.15
## 깨어난 적까지 거리의 이 몫까지 (몸 아래층이라 발밑으로 들어간다).
@export var reach: float = 0.95
@export_group("발밑 자국")
@export var foot: AuraStrokeSet
@export var foot_max: int = 10
## 자국 길이 (몸 반지름의 몫), 발 자리 (몸 반지름의 몫, 아래로: 그림자가 0.7).
@export var foot_len: float = 3.6
@export var foot_down: float = 1.15
## 획 그림에서 굵은 곳의 가운데 (길이의 몫): 여기가 발 아래에 온다.
@export var foot_mid: float = 0.36
## 자국마다 폭 배율 (차례로 돌아감).
@export var foot_widths: PackedFloat32Array = PackedFloat32Array([1.0, 0.65, 1.3, 0.85, 1.1])
