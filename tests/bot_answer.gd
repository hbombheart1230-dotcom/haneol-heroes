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
## 이 창의 답을 안내 글을 읽어 알았다 (reader 손): 글이 READ_SEC 떠 있은 뒤에야 안 창이 된다 (astra 2차: 그 전에 풀렸으면 모르고 푼 것).
static var _read_now := false
static var _read_tried := false
static var _hint_at := INF
static var _roll := 0.0
static var _hints := 0
static var _ok0 := 0
static var _bad0 := 0
## 창마다 센 풀이 (astra 12-23 6번): 안 창·모른 창 × 답함·못 함·판정 없음. 판 단위 '안 판의 성공'이 아니라 그 창을 알았는가로 가른다.
static var per := {}
## 숨죽이기 창 (갈다합): 4번을 쥔 채 들어간 창 수 · 아는 손이 그 손을 뗀 수 (astra 12-23 3번).
static var still_hold := 0
static var still_release := 0
static var _still_marked := false
## 이 틱의 이동을 답 풀이가 맡았다 (낙관·침·대숲·올가미·봉화 — BotDecision이 대장에 붙기·내닫아 치기를 쉰다). 서서 기다리는 것도 포함.
static var solving := false
## 그 답 풀이로 (답 물체·군기로 걷기 포함) 실제로 걷는 중 = 엄지가 이동에 묶임 (astra 2차: '푸는 중'과 '움직이는 중'을 가른다 — 서서 기다리면 평소대로 친다).
static var walking := false
## 답 풀이 틱 셈: [걷는 틱, 서서 기다린 틱, 기다리며 낸 탭] (기다리는 동안 정말 치는지 본다).
static var solve := [0, 0, 0]
## 게임 기록의 마지막 값 (대장이 사라진 뒤에도 [bot] 줄에 남게).
static var seen := {"ok": 0, "fail": 0, "small": 0, "c_ok": 0, "c_miss": 0, "kind": "none"}


static func reset() -> void:
	windows = 0
	known = 0
	went = 0
	per = {"known_ok": 0, "known_fail": 0, "known_none": 0, "blind_ok": 0, "blind_fail": 0, "blind_none": 0}
	still_hold = 0
	still_release = 0
	_still_marked = false
	_read_now = false
	_read_tried = false
	_hint_at = INF
	_hints = 0
	solving = false
	walking = false
	solve = [0, 0, 0]
	BotAnswerMove.reset()
	_open = false
	_knows_now = false
	_went_now = false
	seen = {"ok": 0, "fail": 0, "small": 0, "c_ok": 0, "c_miss": 0, "kind": "none"}


## 순수 판단 (시험용): 이 손이 이번 창의 답을 아는가. failed = 그 판에서 필살에 당한 수, roll = 창마다 하나 (0~1).
## "read" (reader 손, 메인 12-23): 사람 손과 같되 (당한 뒤 앎) 안내 글이 뜬 창이면 read_p 확률로 읽고 안다 (hint = 이 창에 안내 글이 떴나).
static func knows(mode: String, failed: int, roll: float, hint: bool = false, read_p: float = 0.0) -> bool:
	match mode:
		"always":
			return true
		"after_fail":
			return failed >= 1
		"read":
			return failed >= 1 or read(hint, roll, read_p)
		"rare":
			return roll < BotProfile.ANSWER_RARE
	return false


## 순수: 안내 글을 읽어 아는가.
static func read(hint: bool, roll: float, read_p: float) -> bool:
	return hint and roll < read_p


## 순수 (시험용): 글이 READ_SEC 떠 있은 그 틱에 읽기가 '안 창'을 만드는가 — 그 전에 이미 판정이 났으면 (모르고 풂·당함) 아니고,
## 돌진 반격 창(시마즈)은 읽어도 할 행동이 없어 아니다 (표에 '읽기 효과 없음').
static func read_takes(roll: float, read_p: float, judged: bool, counter_kind: bool) -> bool:
	return not judged and not counter_kind and roll < read_p


## 순수 (시험용): 엄지가 이동에 묶였나 = 이동 입력이 있다.
static func thumb(move_input: Vector2) -> bool:
	return move_input.length_squared() > 0.0001


## 군기를 창 밖에서 미리 꺾는가: 답을 아는 손만 (rare는 창 안에서만 — 미리 꺾는 것은 '아는' 행동).
static func pre_break(mode: String, failed: int) -> bool:
	return mode == "always" or (mode in ["after_fail", "read"] and failed >= 1)


## 매 틱 (BotDecision, 피할 일이 없을 때만 움직임을 쓰도록 move = 그때만 true). 반환 = 칠 답 물체 (없으면 null).
static func tick(boss: Enemy, p: Player, now: float, move: bool) -> Enemy:
	if boss == null or not is_instance_valid(boss):
		return null
	solving = false
	walking = false
	_read(boss)
	var mode := BotHands.s("answer")
	var failed := int(seen["fail"]) + int(seen["c_miss"])
	# 큰 필살 창: 답 물체 창 (작은 필살 빼고) · 셈 막대 창 (BossBreakCheck) · 돌진 반격 창 (PilsalCounterAnswer) — astra 3차: 셋을 모두 창으로 센다
	var obj := BossPilsalAnswer.answering(boss) and not boss.has_meta(BossPilsalAnswer.SMALL)
	var big := obj or BossBreakCheck.checking(boss) or PilsalCounterAnswer.on(boss)
	var hints := int(boss.get_meta(BossPilsalAnswer.HINTS, 0))
	if big and not _open:
		windows += 1
		_open_at = now
		_went_now = false
		_roll = BotRng.f(&"answer", [windows])
		_read_now = false
		_read_tried = false
		_hint_at = INF
		_knows_now = knows(mode, failed, _roll)  # 읽는 손도 여는 순간엔 '당한 뒤'만 — 읽어서 아는 것은 아래에서 1초 뒤
		known += 1 if _knows_now else 0
		_ok0 = int(seen["ok"]) + int(seen["c_ok"])
		_bad0 = failed
	if big:
		if _hint_at == INF and hints > _hints:
			_hint_at = now
		if mode == "read" and not _knows_now and not _read_tried and now - _hint_at >= BotProfile.READ_SEC:
			_read_tried = true
			var judged := int(seen["ok"]) + int(seen["c_ok"]) > _ok0 or failed > _bad0
			if read_takes(_roll, BotProfile.read_p(), judged, PilsalCounterAnswer.on(boss)):
				_knows_now = true
				_read_now = true
				known += 1
	if _open and not big:
		_close()
	if not big:
		_hints = hints
	_open = big
	if not move:
		return null
	if obj and _knows_now and now - _open_at >= delay():
		if not boss.has_meta(&"pilsal_beacon") and _reflect(boss, p) and not _went_now:
			_went_now = true
			went += 1
		if BotAnswerMove.tick(boss, p, now):
			solving = true
			walking = thumb(p.move_input)
			solve[0 if walking else 1] += 1
			if not _went_now:
				_went_now = true
				went += 1
			return null
		var t := SimAnswerWalk.tick(boss, p, true)
		if t:
			walking = thumb(p.move_input)  # 답 물체로 걷는 중 (닿아 서면 친다)
			if not _went_now:
				_went_now = true
				went += 1
			return t
	if pre_break(mode, failed) or OS.get_environment("HH_AP_FLAG") == "1":
		var f := SimAnswerWalk.flag_tick(boss, p, true)
		walking = f != null and thumb(p.move_input)  # 군기로 걷는 중
		return f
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


## 이 창을 알아보고 움직이기까지 (초): 읽어서 안 창은 안 순간부터 (글이 READ_SEC 떠 있은 뒤에야 안 창이 됨), 아니면 그 손의 react 최대 + ANSWER_READ.
static func delay() -> float:
	if BotHands.ANS_READER:
		return BotProfile.READ_SEC  # 한 칸 실험: 읽는 손처럼 글 1초 뒤
	return 0.0 if _read_now else float(BotHands.P["react"][1]) + BotProfile.ANSWER_READ


## 창이 닫혔다: 그 창의 판정을 안 창/모른 창으로 나눠 센다 (게임 기록의 답함·못 함이 창 동안 늘었나).
static func _close() -> void:
	var ok := int(seen["ok"]) + int(seen["c_ok"]) > _ok0
	var bad := int(seen["fail"]) + int(seen["c_miss"]) > _bad0
	per[verdict_key(_knows_now, ok, bad)] += 1


## 순수 (시험용): 창 하나의 칸 이름.
static func verdict_key(knew: bool, ok: bool, bad: bool) -> String:
	return ("known_" if knew else "blind_") + ("ok" if ok else ("fail" if bad else "none"))


## 판 끝: 열린 채 끝난 창도 센다 (대장이 창 안에서 쓰러짐 등).
static func finish() -> void:
	if _open:
		_close()
		_open = false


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
	return _open and _knows_now and now - _open_at >= delay()


## 숨죽이기 창에서 4번을 쥐고 있나 (BotDecision이 매 틱): 창마다 한 번 센다. off = 아는 손이 손을 떼는 틱 — 쥔 4번을 놓고 (손가락을 뗌) 센다.
static func still_charge(boss: Enemy, charge: SimCharge, sim: BossSim, off: bool) -> void:
	if not BotAnswerMove.still(boss) or not _open:
		_still_marked = false
		return
	if not charge.holding():
		return
	if not _still_marked:
		_still_marked = true
		still_hold += 1
	if off:
		charge.release(sim)
		still_release += 1


## [bot] 줄 칸.
static func report() -> Dictionary:
	var d := seen.duplicate()
	d.merge({"windows": windows, "known": known, "went": went, "per": per, "still_hold": still_hold, "still_release": still_release, "read_p": BotProfile.read_p(), "solve": solve, "latch": BotAnswerMove.latch})
	return d
