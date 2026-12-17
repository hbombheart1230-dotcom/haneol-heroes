class_name BossElementData
extends Resource
## 대장 원소 한 벌 (세력별 자연 원소: 눈·얼음·눈보라·바람·태풍·불·흙·철·이끼·낙엽·벌떼, 사용자 12-17).
## 공격 꼴(EnemyAttackData.Kind) 칸마다 맞닿음 순간에 원소 겹 하나 — 방법 1 연속 그림(FlipbookCue) / 방법 2 코드 소품(ElementPropsData).
## 배열 순서 = Kind (SLAM, SHOOT, SHOCKWAVE, CONE, CHARGE, PULL, THRUST). 빈 칸이면 그 꼴엔 원소 겹 없음.
## 색: 빨강(예고)·금(무력화)·보라(사임당) 금지. 판정·시간은 그대로.

@export var element_name: String = ""
## 방법 1: 꼴마다 연속 그림 순간.
@export var cues: Array[FlipbookCue] = []
## 방법 2: 꼴마다 코드 소품.
@export var props: Array[ElementPropsData] = []
## 원소 자국 (두 방법 같이): 빨강 예고가 꺼진 자리에 깔리는 바닥 그림 — 벌의 mark_art 대신. 비면 벌 것 그대로.
@export var mark_art: Texture2D


func cue_for(kind: int) -> FlipbookCue:
	return cues[kind] if kind >= 0 and kind < cues.size() else null


func props_for(kind: int) -> ElementPropsData:
	return props[kind] if kind >= 0 and kind < props.size() else null
