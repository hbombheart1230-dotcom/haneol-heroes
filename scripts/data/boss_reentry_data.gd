class_name BossReentryData
extends Resource
## 빠졌다가 다시 들어오기 (BossReentry, 메인 12-23 — 사용자: 대장이 영웅 코앞에 서서 맞아 주기만 함).
## 틀 대장이 연타를 마쳤거나 영웅의 4타·큰 기술을 읽으면 뒤로 훌쩍 빠져 노려보다가, 제 돌진·도약으로 (없으면 따라붙는 내닫기로)
## 다시 들어온다. 다시 들어오는 공격의 예고는 그대로. 물러나는 동안에도 맞는다 (무적 없음). 못 걷는 거인(FixedGiant)은 뺀다.

@export var enabled: bool = true
## 이 id(EnemyData.id)의 대장은 뺀다.
@export var skip_ids: PackedStringArray = PackedStringArray()

@export_group("얼마나 자주 (초, 지난 번이 끝난 뒤부터)")
@export var every_min: float = 8.0
@export var every_max: float = 12.0
## 광폭이면 더 자주.
@export var frenzy_every_min: float = 5.0
@export var frenzy_every_max: float = 7.0
## 싸움이 시작되고 첫 번은 이만큼(초) 지난 뒤부터.
@export var first_after: float = 4.0

@export_group("물러남")
@export var back_px_min: float = 240.0
@export var back_px_max: float = 270.0
## 연타 뒤 물러남은 영웅이 이 거리(px) 안일 때만 — 이미 멀리 달아난 영웅에게서 더 물러나면 영영 못 따라붙는다 (와키 1,200px에서 또 물러남, 12-23).
@export var back_within: float = 420.0
## 물러나는 시간 (초): 빠르기 = 거리 ÷ 이 값.
@export var back_time: float = 0.25

@export_group("노려봄 (초, 물러난 뒤 서서)")
@export var glare_min: float = 0.5
@export var glare_max: float = 1.0
## 광폭이면 이 값까지만.
@export var frenzy_glare_max: float = 0.6

@export_group("영웅 읽기 (4타 신호·큰 기술)")
@export var read_on: bool = true
## 영웅이 이 거리(px) 안에서 4타 신호를 띄우거나 큰 기술을 쓴 지 read_window초 안이면 주기와 상관없이 빠진다.
@export var read_reach: float = 260.0
@export var read_window: float = 0.35
## 읽어서 빠지는 것도 지난 번이 끝난 뒤 이만큼(초)은 쉰다.
@export var read_gap: float = 4.0
## 읽을 몫 (0~1, 계기마다 한 번 정함 — 늘 읽으면 큰 기술이 늘 빗나감).
@export var read_share: float = 0.5

@export_group("다시 들어오기")
## 이 종류의 제 기술로 들어온다 (EnemyAttackData.Kind: 4 돌진, 6 찌르기) + 도약(leap). 닿는 거리가 모자라면 안 고른다.
@export var enter_kinds: PackedInt32Array = PackedInt32Array([4, 6])
## 고른 기술의 닿는 거리(trigger_range)가 영웅까지 거리보다 이만큼(px) 짧아도 된다 (걸어 들어오며 시작).
@export var enter_slack: float = 40.0
## 제 기술이 없어 따라붙는 내닫기로 들어올 때 영웅과 남기는 거리 (px, 평소 stop_dist 220 대신 — 물러난 거리가 그보다 짧아서).
@export var enter_dash_stop: float = 110.0
## 노려봄이 끝난 틱에 들어오지 못하면 (공격 쉼이 조금 남음 등) 이만큼(초)은 틱마다 다시 해 본다.
@export var enter_retry: float = 0.3
