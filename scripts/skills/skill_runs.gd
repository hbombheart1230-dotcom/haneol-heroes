class_name SkillRuns
extends RefCounted
## 진행 중인 기술 목록 (SkillCaster에서 나눔): 여러 프레임 기술(SkillRun)을 프레임마다 돌리고, 끝나면 알린다.
## 그만둔 진행(SkillRun.cancelled)은 끝나도 알리지 않는다 (쓰러짐·구역 넘기 뒤 점수·소리 없게).

## [[slot, SkillRun], ...]
var list: Array = []


func add(slot: int, run: SkillRun) -> void:
	list.append([slot, run])


## 한 프레임: 끝난 진행은 빼고, 끝날 때 알릴 것(announce_hits < 0, 그만두지 않음)은 on_done.call(slot, hits).
func tick(delta: float, on_done: Callable) -> void:
	for entry in list.duplicate():
		var run: SkillRun = entry[1]
		if run.tick(delta):
			list.erase(entry)
			if run.announce_hits < 0 and not run.cancelled:
				on_done.call(entry[0], run.hits)


## 그만둘 수 있는 진행만 그만둔다 (ZoneHop: 구역을 넘기 전). 다른 기술(SkillRun.cancel = false)은 이어진다.
func cancel() -> void:
	for entry in list.duplicate():
		if (entry[1] as SkillRun).cancel():
			list.erase(entry)


func size() -> int:
	return list.size()
