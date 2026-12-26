class_name BossBreakCheck
extends RefCounted
## 무력화 체크 (BossFrameData.check_*, 틀이 걸린 우두머리만): 필살(큰 박자)이 걸리면 우두머리가 check_time초 기를 모은다.
## 그동안 게이지 0에서 다시, 받는 체력 피해 × check_armor, 깎기 × 영웅별 check_k, 무력화 뒤 잠금(lock_after)은 보지 않는다.
## 그 안에 무력화하면 필살이 취소되고 쓰러짐 창 + 그로기 (BossFrame.open_break). 못 깨면 필살이 그대로 나간다.
## 틀이 없으면 아무것도 안 함 (지금 규칙).

const UNTIL := &"boss_check_until"
## 셈 성공(필살 취소)·실패(필살 나감) 수 (시험·시뮬 기록).
const OK := &"boss_check_ok"
const FAIL := &"boss_check_fail"


## 필살이 걸렸다 (BossBigBeat._arm). 체크 길이(초)를 돌려준다 (틀이 없으면 0).
static func start(e: Enemy, label: String = "") -> float:
	var f := BossFrame.of(e)
	if f == null or f.check_time <= 0.0 or not BossBreak.applies(e) or BossBreak.broken(e):
		return 0.0
	e.set_meta(UNTIL, EnemyAttack.now_sec() + f.check_time)
	e.poise.gauge = 0.0
	e.remove_meta(BossBreak.LOCK_UNTIL)
	BossCcCover.clear(e)  # 셈 밖 덮개는 셈 안 묶임 몫을 못 지움
	BossFrame.tick(e, f)
	BigBeatCueView.show_for(e, f.check_time, label)
	BossCheckWindows.start(e, f)  # 창 모드: 뒤로 내닫고 흰 창 셈 (없으면 지금 규칙)
	return f.check_time


static func checking(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and EnemyAttack.now_sec() < float(e.get_meta(UNTIL, -INF))


## 무력화가 열렸다 (BossBreak.open, BossFrame.open_break 뒤): 체크 중이었으면 성공 — 필살을 접고 쓰러짐 창으로.
static func on_break(e: Enemy) -> void:
	if not checking(e):
		return
	e.remove_meta(UNTIL)
	e.set_meta(OK, int(e.get_meta(OK, 0)) + 1)
	BossCheckWindows.stop(e)
	BigBeatCueView.succeed(e)
	var b := BossBigBeat.of(e)
	if b and b.state == BossBigBeat.State.RUN:
		b.finish_now()


## 매 틱 (BossBreak.tick): 시간이 다 됐으면 실패 — 필살이 그대로 나간다.
static func tick(e: Enemy) -> void:
	if e.has_meta(UNTIL) and not checking(e):
		e.remove_meta(UNTIL)
		e.set_meta(FAIL, int(e.get_meta(FAIL, 0)) + 1)
		BossCheckWindows.stop(e)
		BigBeatCueView.fail(e)
		PilsalAnswerMiss.fail(e)  # 틀이 pilsal_must_hit이면 마지막 칼은 반드시 맞는다 (12-17)
	elif checking(e):
		BossCheckWindows.tick(e, BossFrame.of(e))


## 필살이 시작 전에 접혔다 (BossBigBeat._abort — 단계 넘김·광폭 외침이 기 모으기 중에): 체크도 조용히 끝낸다.
## 그 뒤 무력화는 체크 밖 휘청 (공짜 그로기 없음), 실패 북·흔들림도 없음. 받는 피해 배율도 평소로.
static func cancel(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or not e.has_meta(UNTIL):
		return
	e.remove_meta(UNTIL)
	BossCheckWindows.stop(e)
	BigBeatCueView.dismiss(e)
	var f := BossFrame.of(e)
	if f:
		BossFrame.tick(e, f)
