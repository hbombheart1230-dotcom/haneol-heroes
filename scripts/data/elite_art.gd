class_name EliteArt
extends RefCounted
## 정예 (사용자 12-13 "응", 12-14 스위치 접음): 정예(is_elite, 중간 우두머리·대장 아님) 중
## 3D 설정(data/live3d/<id>.tres)이 있는 적은 실시간 3D (중간 우두머리와 같은 live3d 길).


## 그냥 정예인가 (중간 우두머리·대장이 아닌 정예).
static func is_plain_elite(d: EnemyData) -> bool:
	return d != null and d.is_elite and d.boss_feel == null and not d.is_boss
