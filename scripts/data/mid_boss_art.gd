class_name MidBossArt
extends RefCounted
## 중간 우두머리 (사용자 12-13 "추천", 12-14 스위치 접음): boss_feel이 있고 is_boss가 아닌 적은
## 3D 설정(data/live3d/<id>.tres)이 있으면 실시간 3D (대장과 같은 live3d 길). 잡몹·정예는 구운 그림.


## 중간 우두머리인가 (boss_feel 있고 대장 아님).
static func is_mid(d: EnemyData) -> bool:
	return d != null and d.boss_feel != null and not d.is_boss
