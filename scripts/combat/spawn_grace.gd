class_name SpawnGrace
extends RefCounted
## 새로 나온 적의 접촉 피해 유예 (CombatFeelData.spawn_contact_grace, 사용자 0.4.4): 바닥 등장 예고를 끈 뒤로는
## 적이 영웅 바로 옆(벽에 붙은 영웅·화면 맞춤)에 나와도 보이는 예고가 없으니, 나온 뒤 grace초 동안 몸에 닿아도 피해 0.
## 접촉 피해가 있는 적만 (중간 우두머리 장 넷). 시간은 생성기 tick(delta)로 센다 — 시뮬·실제 같은 박자.
## 생성기 meta에 [적, 남은 초, 원래 피해] 목록을 둔다 (생성기 파일 400줄).

const META := &"spawn_grace"


## spawn_at 직후: 접촉 피해가 있으면 0으로 두고 grace초 뒤 되돌린다.
static func hold(sp: Node, e: Enemy) -> void:
	var grace := Feedback.feel_data().spawn_contact_grace
	if e == null or e.contact_damage <= 0 or grace <= 0.0:
		return
	var list: Array = sp.get_meta(META, [])
	list.append([e, grace, e.contact_damage])
	sp.set_meta(META, list)
	e.contact_damage = 0


## 생성기 tick마다: 다 된 적의 접촉 피해를 되돌린다 (그 사이 바뀌었으면 — 0이 아니면 — 건드리지 않는다).
static func tick(sp: Node, delta: float) -> void:
	if not sp.has_meta(META):
		return
	var list: Array = sp.get_meta(META)  # 같은 배열을 그 자리에서 줄인다 (tick마다 새 배열 없음)
	for i in range(list.size() - 1, -1, -1):
		var item: Array = list[i]
		if not is_instance_valid(item[0]):
			list.remove_at(i)
			continue
		item[1] -= delta
		if item[1] <= 0.0:
			var e: Enemy = item[0]
			if e.contact_damage == 0:
				e.contact_damage = item[2]
			list.remove_at(i)


## 이 적이 아직 유예 중인가 (시험·디버그).
static func holding(sp: Node, e: Enemy) -> bool:
	for item in sp.get_meta(META, []):
		if item[0] == e:
			return true
	return false
