class_name EarthCrackData
extends Resource
## 광개토 뇌진격 '지진' (사용자 20.13 '가', 12-18): 사임당 틀 — 가운데 쾅 자국 하나 + 사방 갈라짐 붓획이 한 박자에 그어진다.
## 층 둘(가운데 자국·갈라짐), 둘 다 적 밑 바닥 층. 금빛 없음 (금은 반격 정복자 몫). 그림은 Codex image_gen (assets/vfx/gw/quake_*).
## 단계 성장 = 범위(판정 반경이 자람)·갈래 수·길이만 (새 덩어리 없음).

@export_group("갈라짐")
@export var crack_tex: Texture2D
## 갈래 굵기(px, 밑동). 끝으로 갈수록 그림이 가늘어진다.
@export var width_px: float = 30.0
## 단계별 갈래 수 (GrowthStep 단계 0~4).
@export var branches_by_stage: PackedInt32Array = PackedInt32Array([5, 6, 7, 8, 9])
## 단계별 길이 (닿는 끝 반경 배수).
@export var len_by_stage: PackedFloat32Array = PackedFloat32Array([0.9, 0.97, 1.04, 1.12, 1.2])
## 갈래 길이 흔들림 (±몫), 꺾임 마디 수·꺾임 각(도), 갈래 사이 각 흔들림(갈래 간격 몫).
@export var len_jitter: float = 0.28
@export var joints: int = 6
@export var bend_deg: float = 24.0
@export var spread_jitter: float = 0.35
## 곁가지: 이 몫의 갈래에 중간에서 짧은 곁가지 (길이 몫·굵기 몫).
@export var fork_share: float = 0.5
@export var fork_len: float = 0.38
@export var fork_width: float = 0.6
## 밑동이 가운데에서 떨어진 거리 (가운데 자국 반지름 몫).
@export var start_k: float = 0.55
@export_group("가운데 쾅")
@export var slam_tex: Texture2D
## 자국 지름 (닿는 끝 반경 배수, 단계 따라 반경이 자라면 같이).
@export var slam_k: float = 0.95
## 쾅 순간 크기 (1보다 작으면 0.06초에 제 크기로 튀어나옴).
@export var slam_pop: float = 0.8
@export_group("박자 (한 박자)")
## 갈라짐이 다 그어지는 시간 · 머묾 · 마름 (초).
@export var draw: float = 0.15
@export var hold: float = 0.4
@export var dry: float = 0.45
@export var tint: Color = Color(1, 1, 1, 1)
