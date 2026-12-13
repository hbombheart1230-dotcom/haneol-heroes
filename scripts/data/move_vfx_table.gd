class_name MoveVfxTable
extends Resource
## 중장·정예 공용 기술 그림 표 (메인 12-13 '같은 기술은 어느 전장에서나 같은 그림'): 서랍 번호(EnemyAttackData.move_tag,
## 예 &"칼1")마다 SkillVfxData 하나. 그림은 회색 붓 그림이고 군대 색(EnemyFxSet.move_ramp)으로 물들여 그린다.
## 서랍 목록·뜻은 노트 shared_move_library_12-13.md 표 1. 찾는 순서는 EnemyAttackFx.pick (제 칸 → 이 표 → 군대 벌 꼴 칸).
## 그림 하나에 decal(원·초승달 — 내려찍기·충격파·부채꼴·쏘기)과 strip(띠 — 찌르기·돌진·끌기)을 함께 둘 수 있다.

const PATH := "res://data/vfx/moves/move_vfx.tres"

@export var moves: Dictionary[StringName, SkillVfxData] = {}
## 시험 스위치 '중장 기술 그림' 기술별(참) / 모양별(거짓 = 표를 안 보고 군대 벌의 꼴 칸, 예전 그대로).
@export var by_move: bool = true

## 시험용: 다른 표.
static var data_override: MoveVfxTable = null


static func data() -> MoveVfxTable:
	if data_override:
		return data_override
	return load(PATH) as MoveVfxTable if ResourceLoader.exists(PATH) else null


## 서랍 번호의 그림 (스위치가 모양별이거나 번호가 없으면 null).
func vfx(tag: StringName) -> SkillVfxData:
	return moves.get(tag) if by_move and tag != &"" else null
