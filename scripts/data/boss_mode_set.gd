class_name BossModeSet
extends Resource
## 우두머리 설정 묶음 (BossModePick): boss_id 우두머리에 pick을 건다 (12-14부터 모든 빌드가 이 파일 값 '아주 빠름').
## modes는 비교용 자료 (지금·빠름·아주 빠름).

@export var boss_id: StringName = &""
@export var modes: Array[BossModeData] = []
@export var pick: BossModeData
