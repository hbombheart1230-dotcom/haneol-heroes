class_name ContactRule
extends RefCounted
## 몸이 닿았을 때 영웅이 받는 접촉 피해 (Player._touching_damage). EnemyData.contact_only_attacking이 켜진 적(대장 넷)은
## 돌진 중이거나 공격이 예고·휘두른 뒤(READY가 아닌) 동안에만 제 contact_damage, 그 밖엔 0.


static func damage(e: Enemy) -> int:
	if e == null:
		return 0
	if PilsalSlumpIn.sliding(e):  # 기꺾여 무너져 오는 대장: 지나가며 치지 않는다
		return 0
	if PilsalQuiet.quiet(e):  # 숨죽이기 창: 곁의 졸병에 닿아도 안 다침
		return 0
	if e.data and e.data.contact_only_attacking and not attacking(e):
		return 0
	return e.contact_damage


static func attacking(e: Enemy) -> bool:
	return e.is_charging() or (e.attack != null and e.attack.state != EnemyAttack.State.READY)
