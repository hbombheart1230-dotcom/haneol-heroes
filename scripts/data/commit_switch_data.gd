class_name CommitSwitchData
extends Resource
## 대장 결정타 켬/끔 (시험 스위치 '대장 결정타', 사용자 손맛 비교용 — 확정 뒤 정리). 끄면 EnemyAttackData.commit을 모두 무시 (20.2 그대로).
## 시뮬은 HH_COMMIT=0으로 끈다 (디버그 빌드만).

const PATH := "res://data/combat/commit_switch.tres"

@export var enabled: bool = true

static var _cache: CommitSwitchData


static func get_default() -> CommitSwitchData:
	if _cache == null:
		_cache = load(PATH) as CommitSwitchData if ResourceLoader.exists(PATH) else CommitSwitchData.new()
	return _cache
