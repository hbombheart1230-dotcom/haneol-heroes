class_name PropOccluderData
extends Resource
## 앞 가림 (2026-12-03 가장자리·큰 소품 시안 B): 배경 지도에 그려진 큰 소품과 흩뿌린 큰 그림 소품이 그 뒤(위쪽)에 선 영웅을
## 덮게 한다. 지도 소품은 지도 그림 그 자리를 가림 틀로 오려 그린다 (따로 그림을 저장하지 않음, tools/art/cut_occluders.py).
## 영웅이 밑동보다 위(뒤)에 있고 그 칸 안일 때만 켠다 — 같은 화소라 켜도 바닥은 그대로, 영웅만 반쯤 가려진다.

## 지도와 같은 UV의 흑백 가림 틀 (흰색 = 가림). 비면 지도 소품 가림 없음.
@export var mask: Texture2D
## 지도 소품 칸: (왼, 위, 오른, 밑동 y) 세계 좌표. 밑동 아래(땅)는 가리지 않는다.
@export var boxes: PackedVector4Array = PackedVector4Array()
## 흩뿌린 그림 소품 중 막히는 것(StageTheme.solid_props)도 가린다.
@export var include_props: bool = true
## 가렸을 때 불투명도 (1이면 완전히 가림 — 영웅이 안 보이니 반쯤만).
@export_range(0.0, 1.0) var alpha: float = 0.45
## 켜고 끄는 데 걸리는 시간 (초).
@export var fade_time: float = 0.15
## 칸 좌우 여유 (영웅 그림 폭 절반쯤).
@export var side_pad: float = 30.0
## 영웅 그림 키 — 발이 칸 위쪽보다 이만큼 위여도 머리가 칸에 걸친다.
@export var hero_height: float = 120.0
## 그리는 층 (영웅·적 0 위, 적 체력띠 5 아래).
@export var z: int = 1
