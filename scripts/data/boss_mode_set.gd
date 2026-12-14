class_name BossModeSet
extends Resource
## 우두머리 시험 설정 묶음 (BossModePick): boss_id 우두머리에 pick을 건다. pick은 시험판 설정 '시험' 화면(TestToggles)이 갈아 끼우고,
## 시뮬은 HH_WAKI_MODE(modes의 id)로 고른다. Play 빌드는 이 파일 값(기본 '빠름') 그대로.

@export var boss_id: StringName = &""
@export var modes: Array[BossModeData] = []
@export var pick: BossModeData
