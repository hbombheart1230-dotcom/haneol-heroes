class_name EnemyFxSet
extends Resource
## 군대 한 벌의 지휘관 공격 이펙트 (정예·중장·대장, 겉모습만 — 판정·시간은 EnemyAttackData 그대로).
## 공격 꼴(EnemyAttackData.Kind)마다 세 칸: 예고 꾸밈(windup) · 휘두름 자취(strike) · 맞닿음 터짐(impact, 바닥 자국은 그 ground_*).
## 배열 순서 = Kind (SLAM, SHOOT, SHOCKWAVE, CONE, CHARGE, PULL, THRUST). 빈 칸(null)이면 그 꼴은 없음.
## 공격 하나에 제 칸(EnemyAttackData.windup_vfx…)이 있으면 그것이 이 벌보다 먼저다. 색: 빨강(예고 전용)·금(무력화 전용) 금지.

enum Slot { WINDUP, STRIKE, IMPACT }

@export var windup: Array[SkillVfxData] = []
@export var strike: Array[SkillVfxData] = []
@export var impact: Array[SkillVfxData] = []
## 뛰어내려 찍기(SLAM + leap, 제 몸이 예고 자리에 떨어짐)의 맞닿음: 몸 아래 바닥에서 바깥으로 번지는 고리 (가운데는 몸이 가리니).
## 비면 impact의 SLAM 칸을 몸 아래에.
@export var landing: SkillVfxData
## 그림 크기 배율 (덩치: 정예 < 중장 < 대장). 판정에 맞추는 그림은 판정 그대로.
@export var size_scale: float = 1.0
## 맞는 순간 세기 (휘두름 자취·맞닿음 터짐·우두머리 표시 터짐만, 예고는 그대로): 1 = 그대로, 1보다 크면 그만큼 크게 +
## 한 겹 더 겹쳐 진하게 + 빛 세게 (EnemyAttackFx.boosted). 구루시마 시험 스위치 '구루시마 효과' 지금 1 / 강하게 (메인 12-13).
@export var hit_boost: float = 1.0
## 맞닿음 터짐(내려찍기·부채꼴 끝·돌진·찌르기·끌기 끝 = 영웅 자리)을 몸 아래 바닥 층에 — 영웅 몸을 덮지 않게
## (Codex 12-13 대마도 두목·갈로한·갈다합). 바닥 층이 덮이는 무대(명량 갑판)에서는 끄고 둔다.
@export var impact_under_bodies: bool = false


func get_slot(slot: Slot, kind: int) -> SkillVfxData:
	var arr: Array[SkillVfxData] = windup if slot == Slot.WINDUP else (strike if slot == Slot.STRIKE else impact)
	return arr[kind] if kind >= 0 and kind < arr.size() else null
