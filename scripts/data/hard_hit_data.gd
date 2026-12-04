class_name HardHitData
extends Resource
## 단단한 적(정예·중간 우두머리·우두머리)을 큰 타(평타 3타·기술)로 맞힐 때의 '묵직함' (영웅마다, 비면 꺼짐).
## 사용자 2026-12-04 v3 "광개토 = 무게, 한 방이 크다": 피해 숫자는 그대로 — 멈춤·밀침·먹 튐·소리·맞을 때 멈춤 길이만.

## 한 번 묵직한 멈춤 (초, 화면 전체 GameTime.stop) — gap초 안에 거듭 맞혀도 한 번.
@export var stop: float = 0.04
@export var stop_scale: float = 0.05
@export var gap: float = 0.25
## 맞은 적을 이만큼(px) 더 밀친다 (우두머리는 밀림 저항대로 덜, ComboSteps.push_out).
@export var push_px: float = 0.0
## 맞은 자리 먹 튐 (붓 그림)과 무거운 소리.
@export var vfx: SkillVfxData
@export var sfx: StringName = &""
## 0 이상이면 이 영웅이 칠 때 중간 우두머리 개별 멈춤 배율 (공용 EnemyAIData.mid_freeze_scale 대신). -1이면 공용 그대로.
@export var mid_freeze_scale: float = -1.0
