class_name CommitSwitchData
extends Resource
## 대장 결정타 켬/끔. 게임은 늘 켬 (12-17 사용자 확정). 끄면 EnemyAttackData.commit을 모두 무시 (20.2 그대로) —
## 다른 장치만 보는 시험과 시뮬(HH_COMMIT=0, 디버그 빌드만)이 쓴다.

const PATH := "res://data/combat/commit_switch.tres"

@export var enabled: bool = true

static var _cache: CommitSwitchData


static func get_default() -> CommitSwitchData:
	if _cache == null:
		_cache = load(PATH) as CommitSwitchData if ResourceLoader.exists(PATH) else CommitSwitchData.new()
	return _cache
