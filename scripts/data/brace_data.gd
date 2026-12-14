class_name BraceData
extends Resource
## 버티기 (Brace, 12-10 하나로 합침 — 보스 틀 욕심 벌 BossFrameGreed + 정예 버티기 EliteBrace): 영웅이 쉬지 않고 이어 때리면
## 몸 둘레를 털어 내는 충격파 (붉은 예고, 밀치기만 — 묶기·기절 없음). 우두머리와 정예는 이 데이터로만 다르다.
## 우두머리: BossFrameData.brace (data/combat/boss_frame.tres), 정예: CommanderThreatData.brace (data/combat/commander_threat.tres).

## 이만큼(초) 이어 맞으면 털어 낸다.
@export var streak_time: float = 1.2
## 맞음 사이가 이 초보다 길면 연타가 끊긴다.
@export var streak_gap: float = 0.75
## 한 번 턴 뒤 다시 털 때까지 (초).
@export var cooldown: float = 4.0
## 털기 공격 (충격파). 비면 끔.
@export var attack: EnemyAttackData
## 그 사이 내닫기를 시작했거나 내닫는 중이면 연타를 새로 센다 (우두머리 욕심 벌).
@export var dash_resets: bool = true
## 털 때 맞은 멈춤·새 예고 미룸(hold)을 털고 곧장 (정예: 멈춤 동안에도 턴다).
@export var unfreeze: bool = false
## 영웅이 무적(내닫기·회피·맞은 뒤)이면 털지 않는다 — 서 있는 것만 벌한다.
@export var vulnerable_only: bool = true
## 영웅이 털기 공격 trigger_range 안일 때만.
@export var use_range: bool = true
