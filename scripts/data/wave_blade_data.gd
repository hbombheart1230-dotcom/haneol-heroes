class_name WaveBladeData
extends Resource
## 순신 짝패 '물결 탄 칼바람'의 값 (32, 메인 12-26): 파도격의 길을 타고 나가는 큰 초승달 셋 (WaveBlades · WaveBladeFx).

@export_group("초승달")
## 칼바람의 초승달 값 그대로 (32 한 붓 규칙): 파도 붓의 물빛·굵기 몫을 여기서 받는다. 짝패의 색과 재질은 따로 없다.
@export var storm: YiCrescentData
## 파도격의 물결 그림(흰 물마루 + 쪽빛, SkillVfxData.strip)을 그대로 휘어 쓴다. 끄면 칼바람의 붓 그림.
@export var wave_art: bool = true
## 칼바람 획보다 두꺼운 배율과 비침 (YiBowStroke.bow: 0 = 안쪽까지 꽉 참, 1 = 안쪽이 많이 비침): 크고 셋뿐이라 떼 속에서 읽히게.
@export var thick_k: float = 1.25
@export var thin: float = 0.1
## 물결 그림의 가장 큰 물마루가 놓이는 자리 (길의 몫): 한쪽으로 치우치고 양 끝은 가늘다 (가운데면 좌우가 똑같아 무늬로 보인다).
@export var fold: float = 0.76
## 차례로 나가는 초승달의 보이는 폭 (px, 길을 가로지르는 쪽). 셋째가 가장 크다.
@export var across: PackedFloat32Array = PackedFloat32Array([116.0, 140.0, 184.0])
## 휜 깊이 (폭의 몫).
@export var bend_k: float = 0.4
## 맞는 폭 ÷ 보이는 폭 (적 몸 가운데까지).
@export var hit_k: float = 0.96
## 날의 층: 떼와 대장 몸 위 (한 몸 위에 0.1초를 넘지 않는다).
@export var blade_z: int = 5
@export_group("길과 때")
## 파도격의 마지막 타 뒤 첫 초승달이 물결 끝에 서기까지, 초승달 사이 (초).
@export var after: float = 0.0
## 초승달이 물결 끝에 맺혀 있다 떨어져 나가기까지 (초), 그 물결 끝의 자리 (파도격 길의 처음에서 px, 초승달마다).
@export var peel: float = 0.06
@export var lift: PackedFloat32Array = PackedFloat32Array([130.0, 40.0, 40.0])
## 첫 초승달을 밀어 올리는 물결 한 획의 폭 (초승달 폭의 몫)과 남는 초.
@export var crest_w: float = 0.85
@export var crest_time: float = 0.12
## 그동안 파도격의 다른 칼 띠는 이 몫만 남고 빨리 마른다 (PadoSkill.SOFT).
@export var others: float = 0.4
@export var gap: float = 0.17
## 나가는 빠르기 (초당 px): 대장 몸 위를 지나는 것이 0.1초를 넘지 않게.
@export var speed: float = 1600.0
## 영웅에서 가장 먼 끝 (px)과 화면 가장자리에서 남기는 px.
@export var reach: float = 340.0
@export var edge_margin: float = 12.0
## 영웅 바로 뒤로 이만큼 붙은 적까지.
@export var back: float = 20.0
@export_group("피해")
## 파도격 한 번 총 피해의 몫, 초승달마다 배율 (셋째가 가장 세다).
@export var ratio: float = 0.3
@export var share: PackedFloat32Array = PackedFloat32Array([0.9, 0.9, 1.2])
## 졸병이 받는 배율 (대장·중장은 1).
@export var crowd_k: float = 2.2
@export_group("길 끝")
## 길 끝에서 마르는 초 (대장 몸 위에 머물지 않게 짧게), 셋째가 닿을 때의 흔들림과 물소리.
@export var end_dry: float = 0.1
@export var end_shake: float = 0.25
@export var end_sfx: StringName = &"mat_water"
