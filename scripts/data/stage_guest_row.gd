class_name StageGuestRow
extends Resource
## 떠도는 적장 한 줄 (StageGuestData.rows, 사용자 12-08 "적장·중간·정예 섞기는 이질감 없게, 어려움·지옥에서 적들도 다르게"):
## 다른 영웅 줄에서 시대를 건너온 객귀 하나. 판 시작에 난이도별 확률로 한 번 굴려 나오면 그 판에 한 번.
## 졸병은 객귀이 되지 않는다 (주적이 전장의 얼굴). 보통은 확률 0으로 둔다 (보통 띠 그대로).

enum Slot { ELITE, MID }

@export var enemy: EnemyData
## ELITE = 물결 사이 드문 객귀 정예 (wave번째 물결이 돌 때 한 번 솟아오름), MID = 중간 셋 가운데 replace_id 자리를 바꿔 낌.
@export var slot: Slot = Slot.ELITE
## 난이도(0 보통·1 어려움·2 지옥)별 나올 확률. 칸이 모자라면 마지막 값.
@export var chance: PackedFloat32Array = PackedFloat32Array([0.0, 0.35, 0.5])
## ELITE: 이 물결(1부터)이 돌 때 나온다.
@export var wave: int = 4
## MID: 중간 셋 가운데 바꿀 적 id.
@export var replace_id: StringName = &""
## 소개 한 줄 (시대를 건너온 까닭, 예 "바다 건너 끌려온 왜 수군 부장"). 우두머리 소개 카드 틀이 들어오면 그쪽으로.
@export var intro: String = ""


func chance_for(mode: int) -> float:
	if chance.is_empty():
		return 0.0
	return chance[clampi(mode, 0, chance.size() - 1)]
