class_name BossElementSet
extends Resource
## 대장 한 명(과 그 진영 중장·정예)의 원소 붓 획 (12-20, 사용자 12-18 원소 표). 꼴마다 한 칸, 빈 칸은 예전 그림.
## 스위치 '대장 원소'(BossElementSwitch)가 새로일 때만 쓴다.

## 원소 이름 (표시·시험용: wind, typhoon, fire …).
@export var element: StringName = &""
## 부채꼴 베기 (CONE): 판정 호를 따라 휘어 쓸리는 획.
@export var cone: ElementStrokeData
## 부채꼴 베기의 덩어리 그림 (12-20 메인 C): '지금' 그림을 바람으로 바꾼 판 — 획과 같이 그림. null = 획만.
@export var cone_art: SkillVfxData


## 이 꼴의 휘두름 획 (없으면 null = 예전 그림).
func strike_for(kind: int) -> ElementStrokeData:
	if kind == EnemyAttackData.Kind.CONE:
		return cone
	return null
