class_name BossHitTierRow
extends Resource
## 대장을 칠 때 한 단계의 손맛 값 (BossHitTierData의 한 줄). 영웅의 휘두름·4타·기술 세기는 그대로, 대장 몸에 닿는 순간만.

@export_group("소리")
## 평소 명중 소리 (몸통 + 영웅 재질 + 큰 타 확인음)를 그대로 내나.
@export var body: bool = true
## body가 꺼져 있어도 4타·기술이 닿으면 평소 소리를 그대로 (결정타의 손맛은 죽이지 않는다).
@export var heavy_body: bool = true
## body가 꺼졌을 때: 영웅 재질 소리 (HeroData.hit_sfx) 하나씩 번갈아, 이 높낮이·크기(dB 더함)로. 높고 작게 = 짧고 마른 소리. 높낮이 0 = 재질 소리 없음.
@export var layer_pitch: float = 1.0
@export var layer_db: float = 0.0
## 덧소리: 한 타에 하나씩 번갈아 (연타에 귀가 피곤하지 않게 2~3가지). 비면 없음.
@export var extra: Array[StringName] = []
@export var extra_pitch: float = 1.0
@export var extra_db: float = 0.0
## 같은 덧소리가 다시 나기까지 (초).
@export var extra_gap: float = 0.08

@export_group("몸")
## 맞은 대장만 멈칫 (우두머리는 떨림) 길이 배율. 세상 전체 멈춤은 건드리지 않는다.
@export var shake_mult: float = 1.0
## 움찔·기울기·눌림 배율 (HitReaction).
@export var flinch_mult: float = 1.0

@export_group("먹 튐")
## 먹 방울 수 배율 (0이면 없음, 그 밖에는 적어도 하나).
@export var drops_mult: float = 1.0
## 맞은 방향에서 옆으로 비끼는 각도 (도, 좌우 번갈아). 0 = 맞은 쪽 뒤로 뿜음.
@export var drops_glance_deg: float = 0.0
## 방울 굵기·빠르기 배율, 퍼지는 각 (rad, 0 미만 = 평소 값). 휘청·기꺾은 굵은 먹이 맞은 쪽 뒤로 좁게 뿜는다 (메인 12-23 "낱장으로도 보이게").
@export var drops_size: float = 1.0
@export var drops_speed: float = 1.0
@export var drops_spread: float = -1.0
## 먹이 나오는 자리: 몸 가운데에서 맞은 방향(영웅 반대쪽)으로 몸 반지름의 이 몫만큼 — 영웅 머리 위로 튀지 않게 (메인 12-23).
@export var drops_origin: float = 0.0

@export_group("숫자")
## 피해 숫자 크기·옅기 배율 (크기 0 = 숫자 없음).
@export var number_scale: float = 1.0
@export var number_alpha: float = 1.0

@export_group("화면")
## 4타·기술이 닿았을 때만 화면 흔들림 더함 (0 = 없음).
@export var heavy_trauma: float = 0.0

@export_group("맞은 데만 번쩍 (BossHitSpot)")
## 맞은 자리 둘레 반지름 (px, 화면), 마르는 시간 (초), 세기 (0~1, 0 = 없음).
@export var spot_radius: float = 0.0
@export var spot_time: float = 0.08
@export var spot_glow: float = 0.0
## 맞은 데 번쩍이 온 세기로 머무는 시간 (초) — 그 뒤 spot_time 동안 마른다. 영웅의 하얀 획이 옅어진 뒤에도 몸이 밝은 것이 보이게 (메인 12-23).
@export var spot_hold: float = 0.0
