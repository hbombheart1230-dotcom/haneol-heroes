class_name MidBossTraitPool
extends Resource
## 중간 우두머리 성질 묶음 (갈래별): 근접·원거리·부르는 쪽. MidBossTraits.role_of로 갈래를 정한다.

@export var melee: Array[MidBossTraitData] = []
@export var ranged: Array[MidBossTraitData] = []
@export var summoner: Array[MidBossTraitData] = []
## 부르는 쪽 중간 우두머리 id (북잡이·무당·뿔나팔수). 돌격 대장도 단계마다 무리를 부르므로 데이터 모양으로는 못 가른다.
@export var summoner_ids: PackedStringArray = []


func of(role: StringName) -> Array[MidBossTraitData]:
	match role:
		&"ranged":
			return ranged
		&"summoner":
			return summoner
	return melee
