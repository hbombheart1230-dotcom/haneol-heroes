class_name BotAnswer
extends RefCounted
## 손 봇의 필살 답 (12-22 메인): 답을 '아는' 손만 답을 한다 — 잘하는·기계 손은 늘, 사람·내닫기 위주 손은 그 판에서 필살에 한 번 당한 뒤부터,
## 못하는 손은 창마다 드물게 (BotProfile.ANSWER_RARE), 마구 치는 손은 절대 (BotProfile 칸 answer).
## 답을 푸는 움직임은 있는 도구 그대로: 답 물체(도장·화약통·사슬·군기)는 SimAnswerWalk.tick (가장 가까운 산 답 물체로 걷고 멀면 내닫아 가서 침),
##   와키 군기를 창 밖에서 미리 꺾기는 SimAnswerWalk.flag_tick. 둘 다 '아는' 동안만 켠다 (force).
## 도구가 없는 답 (표에 '도구 없음'으로 적는다 — 이 손들의 필살 결과는 그 대장에서 믿지 않는다):
##   되받기(REFLECT, 오시와케 불화살) — _reflect가 답 탄 쪽으로 내닫는다 (코드로만 읽은 풀이라 답함 수로 확인하기 전엔 믿지 않는다).
##   돌진 반격(COUNTER, 시마즈 반격판) — 반격 창이 열리면 반격 쓰는 손이 그대로 낸다 (따로 아는 판단 없음).
##   셈 막대(check_time 3초, 답 자료 없는 틀) — 대장을 치는 것이 답이라 모든 손이 한다 (마구 치는 손 포함, 게임 규칙 그대로).
## 답 창을 알아보는 데 걸리는 시간 = 그 손의 react 최대 + BotProfile.ANSWER_READ. 화면 밖 답 물체는 게임이 표식·가장자리 화살표로 알려 줌 (누출로 보지 않음, 14절).
## 셈: 창 수·안 창 수·답 물체로 간 창 수는 여기서, 답함/못 함은 게임 기록(BossPilsalAnswer.OK/FAIL, PilsalCounterAnswer)에서 읽는다.

static var windows := 0
static var known := 0
static var went := 0
static var _open := false
static var _open_at := 0.0
static var _knows_now := false
static var _went_now := false
## 이 틱에 치지 않는 답(낙관·침)으로 움직이는 중 (BotDecision이 대장에 붙기·내닫아 치기를 쉰다).
static var moving := false
## 게임 기록의 마지막 값 (대장이 사라진 뒤에도 [bot] 줄에 남게).
static var seen := {"ok": 0, "fail": 0, "small": 0, "c_ok": 0, "c_miss": 0, "kind": "none"}


static func reset() -> void:
	windows = 0
	known = 0
	went = 0
	_open = false
	_knows_now = false
	_went_now = false
	seen = {"ok": 0, "fail": 0, "small": 0, "c_ok": 0, "c_miss": 0, "kind": "none"}


## 순수 판단 (시험용): 이 손이 이번 창의 답을 아는가. failed = 그 판에서 필살에 당한 수, roll = 창마다 하나 (0~1).
static func knows(mode: String, failed: int, roll: float) -> bool:
	match mode:
		"always":
			return true
		"after_fail":
			return failed >= 1
		"rare":
			return roll < BotProfile.ANSWER_RARE
	return false


## 군기를 창 밖에서 미리 꺾는가: 답을 아는 손만 (rare는 창 안에서만 — 미리 꺾는 것은 '아는' 행동).
static func pre_break(mode: String, failed: int) -> bool:
	return mode == "always" or (mode == "after_fail" and failed >= 1)


## 매 틱 (BotDecision, 피할 일이 없을 때만 움직임을 쓰도록 move = 그때만 true). 반환 = 칠 답 물체 (없으면 null).
static func tick(boss: Enemy, p: Player, now: float, move: bool) -> Enemy:
	if boss == null or not is_instance_valid(boss):
		return null
	moving = false
	_read(boss)
	var mode := BotHands.s("answer")
	var failed := int(seen["fail"]) + int(seen["c_miss"])
	# 큰 필살 창: 답 물체 창 (작은 필살 빼고) · 셈 막대 창 (BossBreakCheck) · 돌진 반격 창 (PilsalCounterAnswer) — astra 3차: 셋을 모두 창으로 센다
	var obj := BossPilsalAnswer.answering(boss) and not boss.has_meta(BossPilsalAnswer.SMALL)
	var big := obj or BossBreakCheck.checking(boss) or PilsalCounterAnswer.on(boss)
	if big and not _open:
		windows += 1
		_open_at = now
		_went_now = false
		_knows_now = knows(mode, failed, BotRng.f(&"answer", [windows]))
		known += 1 if _knows_now else 0
	_open = big
	if not move:
		return null
	if obj and _knows_now and now - _open_at >= float(BotHands.P["react"][1]) + BotProfile.ANSWER_READ:
		if not boss.has_meta(&"pilsal_beacon") and _reflect(boss, p) and not _went_now:
			_went_now = true
			went += 1
		if BotAnswerMove.tick(boss, p, now):
			moving = true
			if not _went_now:
				_went_now = true
				went += 1
			return null
		var t := SimAnswerWalk.tick(boss, p, true)
		if t:
			if not _went_now:
				_went_now = true
				went += 1
			return t
	if pre_break(mode, failed) or OS.get_environment("HH_AP_FLAG") == "1":
		return SimAnswerWalk.flag_tick(boss, p, true)
	return null


## 되받기 (REFLECT, 오시와케 불화살 — 12-22 다른 세션 표 pilsal_answer_how_12-22.md, 코드로만 읽은 풀이·돌려 본 적 없음):
## 답 탄(그룹 BossPilsalAnswer.GROUP의 EnemyArrow)이 REFLECT_LEAD초 안에 닿을 거리면 탄 쪽으로 내닫는다 (닿을 때 내닫는 중이면 되받아짐). 내닫았으면 true.
const REFLECT_LEAD := 0.12


static func _reflect(boss: Enemy, p: Player) -> bool:
	if p.is_dashing() or not boss.is_inside_tree():
		return false
	for n in boss.get_tree().get_nodes_in_group(BossPilsalAnswer.GROUP):
		var a := n as EnemyArrow
		if a == null or not is_instance_valid(a):
			continue
		var to := a.global_position - p.global_position
		if to.length() <= a.speed * REFLECT_LEAD + ArrowDeflect.catch_px() and p.dash.can_consume():
			return p.request_dash(to.normalized())
	return false


static func _read(boss: Enemy) -> void:
	var d := BossPilsalAnswer.data_of(boss)
	seen["kind"] = String(PilsalAnswerData.Kind.find_key(d.kind)).to_lower() if d else "gauge"
	# 답함/못 함: 답 자료가 있는 틀은 답 기록, 셈 막대 틀은 셈 기록 (BossBreakCheck) — 한 대장은 둘 중 하나만 쓴다
	seen["ok"] = int(boss.get_meta(BossPilsalAnswer.OK, 0)) + int(boss.get_meta(BossBreakCheck.OK, 0))
	seen["fail"] = int(boss.get_meta(BossPilsalAnswer.FAIL, 0)) + int(boss.get_meta(BossBreakCheck.FAIL, 0))
	seen["small"] = int(boss.get_meta(BossPilsalAnswer.SMALLS, 0))
	seen["c_ok"] = int(boss.get_meta(PilsalCounterAnswer.OKS, 0))
	seen["c_miss"] = int(boss.get_meta(PilsalCounterAnswer.MISSES, 0)) + int(boss.get_meta(PilsalCounterAnswer.FOOLS, 0))


## 숨죽이기 창에서 손을 뗄 때인가 (아는 손, 알아본 뒤): BotDecision이 맨 앞에서 묻고, 참이면 그 틱은 아무 입력도 안 한다 (셈은 여기서 이어 감).
static func hands_off(boss: Enemy, p: Player, now: float) -> bool:
	if not BotAnswerMove.still(boss):
		return false
	tick(boss, p, now, false)
	return _open and _knows_now and now - _open_at >= float(BotHands.P["react"][1]) + BotProfile.ANSWER_READ


## [bot] 줄 칸.
static func report() -> Dictionary:
	var d := seen.duplicate()
	d.merge({"windows": windows, "known": known, "went": went})
	return d
