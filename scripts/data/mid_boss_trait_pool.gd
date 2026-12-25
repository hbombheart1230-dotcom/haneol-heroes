class_name MidBossTraitPool
extends Resource
## 중간 우두머리 성질 묶음 (갈래별): 근접·원거리·부르는 쪽. MidBossTraits.role_of로 갈래를 정한다.

@export var melee: Array[MidBossTraitData] = []
@export var ranged: Array[MidBossTraitData] = []
@export var summoner: Array[MidBossTraitData] = []
## 부르는 쪽 중간 우두머리 id (북잡이·무당·뿔나팔수). 돌격 대장도 단계마다 무리를 부르므로 데이터 모양으로는 못 가른다.
@export var summoner_ids: PackedStringArray = PackedStringArray()  # 생성자 꼴 (배열 글자 기본값은 내보내기에서 값이 빠진다, test_export_packed_defaults)
## 난이도 단계(RunConfig.difficulty_level: 0 보통·1 어려움·2 지옥)마다 성질 수. 표 끝을 넘으면 마지막 값.
@export var count_by_level: PackedInt32Array = PackedInt32Array([0, 1, 2])
## 이어치기 성질(발 걸기·한 발 더)을 이 확률로 낸다 (TraitLink). 한 적이 내면 link_apart초 뒤까지 다른 적은 쉰다.
@export var link_chance: float = 0.34
@export var link_apart: float = 0.6


func count_at(level: int) -> int:
	if count_by_level.is_empty() or level < 0:
		return 0
	return count_by_level[mini(level, count_by_level.size() - 1)]


const PATH := "res://data/enemies/traits/mid_boss_traits.tres"


static func get_default() -> MidBossTraitPool:
	return load(PATH) as MidBossTraitPool


func count_for(level: int) -> int:
	return count_at(level)


func of(role: StringName) -> Array[MidBossTraitData]:
	match role:
		&"ranged":
			return ranged
		&"summoner":
			return summoner
	return melee
