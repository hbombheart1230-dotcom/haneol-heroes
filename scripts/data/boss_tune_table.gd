class_name BossTuneTable
extends Resource
## 대장 맞추기 (12-22 사용자 '맞추는 게 먼저야' → 제안대로): 대장마다 보통 난이도를 띠에 맞추는 빠르기 곱.
## 띠 = 봇이 대장을 만난 판 중 이기는 몫 — 1장 70~80%, 2장 60~70%, 3장 50~60%.
## 열쇠 = 우두머리 EnemyData.id, 값 = BossSpeedData (걷기·회복·쉬는 틈 곱; 예고는 1). 체력·피해·기술 모양·필살은 그대로.
## BossSpeed.apply가 전체 '대장 빠르기' 단계보다 먼저 건다 (곱이 겹침). 없는 대장은 그대로.

@export var tunes: Dictionary[StringName, BossSpeedData] = {}


func of(id: StringName) -> BossSpeedData:
	return tunes.get(id, null) as BossSpeedData
