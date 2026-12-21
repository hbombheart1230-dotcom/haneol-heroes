class_name BossTuneTable
extends Resource
## 대장 맞추기 (12-22): 대장마다 보통에서 공격 주기·걷기를 장별 목표에 맞추는 빠르기 곱.
## 12-22 사용자 "속도 수치 자체부터": 예고 간격 1장 3.6 · 2장 3.4 · 3장 3.2초, 걷기 150 · 160 · 170 (이기는 비율은 결과로만 봄).
## 열쇠 = 우두머리 EnemyData.id, 값 = BossSpeedData (걷기·회복·쉬는 틈 곱; 예고는 1). 체력·피해·기술 모양·필살은 그대로.
## BossSpeed.apply가 전체 '대장 빠르기' 단계보다 먼저 건다 (곱이 겹침). 없는 대장은 그대로.

@export var tunes: Dictionary[StringName, BossSpeedData] = {}


func of(id: StringName) -> BossSpeedData:
	return tunes.get(id, null) as BossSpeedData
