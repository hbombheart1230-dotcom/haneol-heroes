class_name EmberCrackData
extends Resource
## 뼈를 따라가는 잉걸 금 (12-20 소다 '불타는 배 거인' 안 A, 메인 '잉걸 금만'): 갑옷 틈에 검붉은 꺾인 붓 금이 숨 쉬듯 밝아졌다 어두워진다.
## 불꽃(주황·노랑)은 시마즈 '불' 몫이라 쓰지 않는다. 연기는 어두운 바닥에서 안 읽혀(시안 판 12-20) 뺐다.
## 자리 = 3D 뼈의 화면 자리 + 화면 px 어긋남 (Live3DRig.screen_px). 크기는 3D 화면(SubViewport) px — 그림 크기를 그대로 따라간다.

## 금이 나는 뼈와 그 뼈에서의 어긋남 (3D 화면 px). 두 배열은 같은 길이.
@export var bones: PackedStringArray = PackedStringArray()
@export var offsets: PackedVector2Array = PackedVector2Array()
## 금 한 줄: 마디 수, 마디 길이 (px, 금마다 seg_len ~ seg_len × (1 + seg_var)).
@export var segments: int = 3
@export var seg_len: float = 18.0
@export var seg_var: float = 0.4
## 번진 테·가운데 빛 굵기 (px)와 색.
@export var glow_width: float = 7.0
@export var core_width: float = 3.0
@export var glow_color: Color = Color(0.58, 0.07, 0.04, 0.55)
@export var core_color: Color = Color(0.88, 0.26, 0.08, 0.9)
## 숨 쉬기: 밝기 = min_k ~ 1 사이를 금마다 다른 빠르기로 (초당 바퀴).
@export var min_k: float = 0.55
@export var breathe_hz: float = 0.5
