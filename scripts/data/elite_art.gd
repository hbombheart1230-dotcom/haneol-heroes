class_name EliteArt
extends Resource
## 정예 그림 (시험 화면 '정예 그림: 3D / 지금', 사용자 12-13 "응"): 정예(is_elite, 중간 우두머리·대장 아님) 중
## 3D 설정(data/live3d/<id>.tres)이 있는 적은 실시간 3D가 기본 (중간 우두머리와 같은 live3d 길).
## '지금'이면 구운 시트로 (EnemySprite3D.live_data가 null). 중간 우두머리는 MidBossArt가 따로 본다.

const PATH := "res://data/feel/elite_art.tres"
## true = 3D (기본·출시), false = 지금 구운 그림 (시험 비교용).
@export var live3d: bool = true

static var _data: EliteArt


## 그냥 정예인가 (중간 우두머리·대장이 아닌 정예).
static func is_plain_elite(d: EnemyData) -> bool:
	return d != null and d.is_elite and d.boss_feel == null and not d.is_boss


## 이 적을 3D로 그려도 되나 (그냥 정예만 스위치를 본다).
static func allows(d: EnemyData) -> bool:
	if not is_plain_elite(d):
		return true
	if _data == null:
		_data = load(PATH) as EliteArt
	return _data == null or _data.live3d
