class_name EventDropData
extends Resource
## 전장 사건에서 정말 떨어지는 것 (EventDropFx, 33): 성벽의 바위, 쓰러지는 대나무. 그림만 — 자리·때·판정은 BattleEventData.

enum Kind { ROCK, BAMBOO }

@export var kind: Kind = Kind.ROCK
## 치기 전 이 초부터 떨어진다 (칠 때 닿는다).
@export var fall_time: float = 0.45
@export_group("바위")
@export var tex: Texture2D
@export var tint: Color = Color.WHITE
## 바위 너비 ÷ 맞는 지름, 떨어지기 시작하는 높이 px, 깨진 돌조각.
@export var wide_k: float = 0.72
@export var high: float = 620.0
@export var bits: FlowBurstData
@export_group("대나무")
@export var stems: int = 3
@export var thick: float = 27.0
## 넘어진 뒤 누워 있는 초.
@export var stay: float = 0.8
