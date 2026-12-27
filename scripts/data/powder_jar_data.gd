class_name PowderJarData
extends Resource
## 던지는 화약 항아리의 생김새 (PowderJarFx, 30 소다 간판). 그림만 — 예고·피해·판정·때는 공격 자료(EnemyAttackData) 그대로.

@export var palette: FlowPaletteData
## 터지는 틀의 봉우리 (BossHitFx).
@export var hit: BossHitData
@export_group("항아리와 심지")
@export var px: float = 45.0  ## 배 반지름
@export_range(0.05, 0.6) var throw_at: float = 0.14  ## 예고의 이 몫에서 손을 떠난다
@export var lift: float = 60.0  ## 포물선의 가장 높은 곳 (손과 땅을 이은 줄 위로). 거인의 손은 화면 위 끝이라 높이 던지면 심지가 안 보인다
@export var turns: float = 1.4  ## 날아가며 도는 바퀴
@export var fuse: float = 170.0  ## 다 안 탄 심지. 남은 길이 = 남은 때
@export_group("깨진 조각")
@export var shard_life: float = 1.1
@export var shard_reach: float = 0.98  ## 판정 반지름의 몫
@export_group("불과 연기")
@export var fire_life: float = 0.5
@export var fire_reach: float = 1.2  ## 가장 긴 혀의 그물 끝 (판정 반지름의 몫). 눈에 보이는 끝은 이보다 조금 안쪽 — 원 끝(90~105%)에 닿게
@export var smoke_life: float = 0.95
@export_range(0.0, 1.0) var smoke_thick: float = 0.72
@export var smoke_dark: Color = Color(0.19, 0.18, 0.18)
@export var smoke_light: Color = Color(0.49, 0.47, 0.46)

@export_group("뭉친 터짐 (33 화약통)")
## 불의 혀 밑동이 밀려나는 몫 (작을수록 가운데에 남는다: 가운데가 뚫린 고리가 안 되게).
@export_range(0.0, 1.0) var fire_root: float = 0.82
## 불이 바깥으로 갈수록 끊겨 흩어지는 정도 (0 = 이어진 혀).
@export_range(0.0, 1.0) var fire_break: float = 0.0
## 먹 연기가 가운데부터 일찍 솟아 불 위를 덮는다 (0 = 불 밑, 늦게).
@export_range(0.0, 1.0) var smoke_core: float = 0.0


func life() -> float:
	return maxf(shard_life, maxf(fire_life, smoke_life))
