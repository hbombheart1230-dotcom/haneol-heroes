class_name BossFlagSweep
extends RefCounted
## 군기 다 꺾기 (12-22, 군기가 필살의 힘인 틀만 사용자 "다 꺾고 나서 기꺾은 안 걸려?" → '응 고쳐'): 언제든 살아 있던 군기를 영웅이 모두 꺾으면
## 기세를 꺾었다 + 그로기 (BossPilsalAnswer.break_now — 필살 모으는 중이 아닐 때도). 꽂힌 한 판(살아 있는 것이 없을 때 꽂으면 새 판)에 한 번.
## 정리·적 화살로 쓰러진 것(BossFlag.NO_CREDIT)이 하나라도 있으면 없음. 수명이 다해 사라진 군기는 판을 끝내지 않는다.
## 필살 답 창 안이면 원래 길(BossPilsalAnswer.tick)이 맡는다. 이미 그로기·광폭 외침·무적이면 끝난 뒤 건다 (tick).
## 마지막 군기는 게이지 깎기(break_cut) 대신 이것 (두 번 걸리지 않게 — BossFlag.on_broken).

## 우두머리 meta: 이 판 {planted, ok, bad, done}.
const RUN := &"flag_sweep_run"
## 미뤄 둔 기꺾.
const DUE := &"flag_sweep_due"
## 기록 (시험·시뮬): 다 꺾기로 건 수.
const COUNT := &"flag_sweep_count"


## 이 우두머리에 거나: 군기가 필살의 힘인 틀만 (flag_powers_pilsal — 미리 꺾으면 필살만 막히던 틀, 와키 기본).
static func applies(e: Enemy) -> bool:
	var f := BossFrame.of(e)
	return f != null and f.flag_powers_pilsal


## 군기를 꽂았다 (BossFlag.on_plant). live_before = 이것 말고 살아 있던 수.
static func on_plant(e: Enemy, live_before: int) -> void:
	if not applies(e):
		return
	if live_before <= 0 or not e.has_meta(RUN) or bool((e.get_meta(RUN) as Dictionary)["done"]):
		e.set_meta(RUN, {"planted": 0, "ok": 0, "bad": false, "done": false})
	var r: Dictionary = e.get_meta(RUN)
	r["planted"] = int(r["planted"]) + 1


## 군기 하나가 쓰러졌다 (credit = 영웅이 꺾음). 이것으로 다 꺾기가 걸렸으면 true (게이지 깎기는 하지 않는다).
static func on_gone(e: Enemy, credit: bool) -> bool:
	if e == null or not is_instance_valid(e) or not e.has_meta(RUN) or not applies(e):
		return false
	var r: Dictionary = e.get_meta(RUN)
	if bool(r["done"]):
		return false
	if credit:
		r["ok"] = int(r["ok"]) + 1
	else:
		r["bad"] = true
	if not BossFlag.live(e).is_empty():
		return false
	r["done"] = true
	if not swept(int(r["planted"]), int(r["ok"]), bool(r["bad"])) or BossPilsalAnswer.answering(e):
		return false
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
	if busy(e):
		e.set_meta(DUE, true)
	else:
		BossPilsalAnswer.break_now(e)
	return true


## 순수: 이 판이 다 꺾기인가.
static func swept(planted: int, ok: int, bad: bool) -> bool:
	return planted > 0 and not bad and ok >= planted


## 지금 걸 수 없나 (그로기 중·광폭 외침·무적).
static func busy(e: Enemy) -> bool:
	return BossBreak.broken(e) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0


## 매 틱 (BossPilsalAnswer.tick): 미뤄 둔 기꺾을 끝난 뒤에 건다.
static func tick(e: Enemy) -> void:
	if not e.has_meta(DUE) or e.health == null or e.health.is_dead() or busy(e):
		return
	e.remove_meta(DUE)
	BossPilsalAnswer.break_now(e)
