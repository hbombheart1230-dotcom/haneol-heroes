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
		var done := run.tick(delta)
		if run.announce_early and run.announce_hits < 0 and not run.cancelled:  # 남는 별자리처럼 끝이 늦는 기술: 본 몫이 끝난 때 한 번 알림
			run.announce_hits = run.hits
			on_done.call(entry[0], run.hits)
		if done:
			list.erase(entry)
			_unfreeze(run)
			if run.announce_hits < 0 and not run.cancelled:
				on_done.call(entry[0], run.hits)


## 그만둘 수 있는 진행만 그만둔다 (ZoneHop: 구역을 넘기 전). 거짓을 돌려준 진행은 이어진다.
## 반환: 아직 아무 일도 일어나기 전에 그만둔 기술의 칸 (SkillRun.unfired, 쿨타임을 돌려줄 것, 18.2 보고).
func cancel() -> Array[int]:
	var unspent: Array[int] = []
	for entry in list.duplicate():
		var run := entry[1] as SkillRun
		var nothing_yet := run.unfired()  # 그만두기 전에 본다 (그만두면 끝난 것으로 바뀐다)
		if run.cancel():
			list.erase(entry)
			_unfreeze(run)
			if nothing_yet:
				unspent.append(int(entry[0]))
	return unspent


## 끝났든 그만뒀든 이 기술의 멈칫 표를 닫는다.
func _unfreeze(run: SkillRun) -> void:
	if run.freeze_token:
		CastFreeze.end(run.freeze_token, GameTime.now_ms(), CastFreezeData.get_default())


func size() -> int:
	return list.size()
