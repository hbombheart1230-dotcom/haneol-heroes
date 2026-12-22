class_name HitRecordAnswer
extends RefCounted
## 맞은 기록의 필살 답 줄 (22.1 후보, 메인 12-22): 우두머리 필살 답(PilsalAnswerData)을 영웅이 하는 것을 읽기만 해서 적는다.
## 게임 코드에 신호·훅을 더하지 않는다 — 매 프레임 우두머리의 답 상태(meta)를 훑어 바뀐 것만 낸다 (HitRecordLog._process).
## 낸 줄: tag = 답 종류(seals 도장·far 멀리 있는 것·reflect 되받기·hook 사슬 끊기·banners 군기·counter 반격·lasso 올가미 감기·still 숨죽이기·beacon 봉화),
##   kind 칸 = ok 답을 마쳤다(기꺾) / part 답 물체 하나를 깼다(아직 남음) / miss 시간이 지났다·반격 못 맞힘·속음,
##   wind 칸 = 답 창이 열린 뒤 몇 초 (반격은 반격 창이 열린 뒤), enemy 칸 = 우두머리 id.
## 답 창이 없는 작은 필살(SMALL)은 답이 없으니 적지 않는다. 와키 군기를 미리 다 꺾는 길(BossFlagSweep)도 답 창 밖이라 적지 않는다.

const KINDS := {PilsalAnswerData.Kind.SEALS: "seals", PilsalAnswerData.Kind.FAR: "far", PilsalAnswerData.Kind.REFLECT: "reflect",
	PilsalAnswerData.Kind.HOOK: "hook", PilsalAnswerData.Kind.BANNERS: "banners", PilsalAnswerData.Kind.COUNTER: "counter",
	PilsalAnswerData.Kind.LASSO: "lasso", PilsalAnswerData.Kind.STILL: "still", PilsalAnswerData.Kind.BEACON: "beacon"}


## 우두머리 하나의 지금 답 상태 (읽기만). 답이 없는 우두머리는 빈 Dictionary.
static func snap_of(e: Enemy) -> Dictionary:
	var d := BossPilsalAnswer.data_of(e)
	if d == null or not KINDS.has(d.kind):
		return {}
	var open := -1.0
	if PilsalCounterAnswer.on(e):
		open = float(e.get_meta(PilsalCounterAnswer.WIN_FROM, -1.0))
	return {"tag": KINDS[d.kind], "enemy": String(e.data.id),
		"answering": BossPilsalAnswer.answering(e) and not e.has_meta(BossPilsalAnswer.SMALL),
		"left": BossPilsalAnswer.left(e) if BossPilsalAnswer.answering(e) else 0,
		"ok": int(e.get_meta(BossPilsalAnswer.OK, 0)), "fail": int(e.get_meta(BossPilsalAnswer.FAIL, 0)),
		"c_ok": int(e.get_meta(PilsalCounterAnswer.OKS, 0)), "c_miss": int(e.get_meta(PilsalCounterAnswer.MISSES, 0)) + int(e.get_meta(PilsalCounterAnswer.FOOLS, 0)),
		"c_open": open}


## st(우두머리마다 기억) + 지금 상태 snap + 지금 시각(EnemyAttack.now_sec) → 새로 생긴 줄들 [{tag, enemy, kind, secs}]. 순수.
static func step(st: Dictionary, snap: Dictionary, now: float) -> Array:
	var out: Array = []
	if snap.is_empty():
		return out
	if st.is_empty():  # 처음 본 상태: 이미 쌓인 셈은 새 일이 아니다
		st.merge({"ok": snap["ok"], "fail": snap["fail"], "c_ok": snap["c_ok"], "c_miss": snap["c_miss"], "left": 0, "open": -1.0})
	var secs: Variant = (now - float(st["open"])) if float(st["open"]) >= 0.0 else 0.0
	if int(snap["ok"]) > int(st["ok"]):
		out.append(_ev(snap, "ok", secs))
		st["ok"] = snap["ok"]
		st["open"] = -1.0
		st["left"] = 0
	elif int(snap["fail"]) > int(st["fail"]):
		out.append(_ev(snap, "miss", secs))
		st["fail"] = snap["fail"]
		st["open"] = -1.0
		st["left"] = 0
	elif bool(snap["answering"]):
		if float(st["open"]) < 0.0:
			st["open"] = now
			st["left"] = snap["left"]
		elif int(snap["left"]) < int(st["left"]):
			out.append(_ev(snap, "part", secs))
			st["left"] = snap["left"]
	else:
		st["open"] = -1.0
	var cs: Variant = (now - float(snap["c_open"])) if float(snap["c_open"]) >= 0.0 else ""
	if int(snap["c_ok"]) > int(st["c_ok"]):
		out.append(_ev(snap, "ok", cs))
		st["c_ok"] = snap["c_ok"]
	if int(snap["c_miss"]) > int(st["c_miss"]):
		out.append(_ev(snap, "miss", cs))
		st["c_miss"] = snap["c_miss"]
	return out


static func _ev(snap: Dictionary, result: String, secs: Variant) -> Dictionary:
	return {"tag": snap["tag"], "enemy": snap["enemy"], "kind": result, "secs": secs}
