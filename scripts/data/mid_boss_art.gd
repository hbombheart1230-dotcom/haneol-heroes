class_name MidBossArt
extends Resource
## 중간 우두머리 그림 (시험 화면 '중간 우두머리 그림: 3D / 구운 그림', 사용자 12-13 "추천"): 중간 우두머리
## (boss_feel이 있고 is_boss가 아닌 적)는 실시간 3D가 기본 (대장과 같은 live3d 길). 잡몹·정예는 구운 그림 (다시 굽기).
## '구운 그림'이면 중간 우두머리는 3D 설정이 있어도 구운 시트로 (EnemySprite3D.live_data가 null). 대장은 늘 3D.

const PATH := "res://data/feel/mid_boss_art.tres"
## true = 3D (기본·출시), false = 구운 그림 (시험 비교용).
@export var live3d: bool = true

static var _data: MidBossArt


## 중간 우두머리인가 (boss_feel 있고 대장 아님).
static func is_mid(d: EnemyData) -> bool:
	return d != null and d.boss_feel != null and not d.is_boss


## 이 적을 3D로 그려도 되나 (중간 우두머리만 스위치를 본다).
static func allows(d: EnemyData) -> bool:
	if not is_mid(d):
		return true
	if _data == null:
		_data = load(PATH) as MidBossArt
	return _data == null or _data.live3d
