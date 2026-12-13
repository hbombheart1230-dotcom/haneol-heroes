class_name TraitTips
extends RefCounted
## 재주 적을 처음 만났을 때 이름 + 한 줄 안내 (EnemyData.meet_tip → FirstTimeTip, 처음 한 번만). 12-09 사용자: 재주가 드물고 안 보인다.
## 예고 시작(EnemyActions.on_windup)·분신(EnemyClones.split)·내닫기 따라 하기(EnemyDashCopy)에서 부른다.


static func meet(e: Enemy) -> void:
	if e == null or e.data == null or e.data.meet_tip == &"":
		return
	FirstTimeTip.notify(e.data.meet_tip)
