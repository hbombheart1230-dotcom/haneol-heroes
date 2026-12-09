class_name BossBreakCheck
extends RefCounted
## 무력화 체크 (레이드 C안 시험 12-09, BossBreakData.check_time > 0일 때만): 큰 박자가 걸리면 우두머리가 check_time초 기를 모으고
## (그동안 갑옷 check_armor, 게이지 0에서 다시, 깎기 ×check_chip_k) 그 안에 무력화하면 큰 기술이 취소되고 쓰러짐 창 + 무력화.
## 못 깨면 큰 박자가 그대로 나간다. 0이면 아무것도 안 함 (지금 규칙).

const UNTIL := &"boss_check_until"
## 체크를 못 깼다: 이 큰 박자가 끝날 때까지 피해 ×check_fail_mult.
const FAILED := &"boss_check_failed"
static var probe_ok := 0  # probe 전용
static var probe_fail := 0  # probe 전용


## 큰 박자가 걸렸다 (BossBigBeat._arm). 체크 길이(초)를 돌려준다 (꺼졌으면 0).
static func start(e: Enemy, label: String = "", d: BossBreakData = BossBreak.DATA) -> float:
	if d.check_time <= 0.0 or not BossBreak.applies(e, d) or BossBreak.broken(e):
		return 0.0
	e.set_meta(UNTIL, EnemyAttack.now_sec() + d.check_time)
	e.poise.gauge = 0.0
	e.remove_meta(BossBreak.LOCK_UNTIL)
	EnemyDamage.update_mult(e)
	print("[vs-check] start %s" % e.data.id)  # probe 전용
	BigBeatCueView.show_for(e, d.check_time, label)
	return d.check_time


static func checking(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and EnemyAttack.now_sec() < float(e.get_meta(UNTIL, -INF))


## 무력화가 열렸다 (BossBreak.open): 체크 중이었으면 성공 — 큰 박자를 접고 쓰러짐 창으로.
static func on_break(e: Enemy) -> void:
	if not checking(e):
		return
	e.remove_meta(UNTIL)
	probe_ok += 1
	print("[vs-check] ok %s" % e.data.id)  # probe 전용
	BigBeatCueView.succeed(e)
	var b := BossBigBeat.of(e)
	if b and b.state == BossBigBeat.State.RUN:
		b.finish_now()


## 매 틱 (BossBreak.tick): 시간이 다 됐으면 실패 기록 + 갑옷 되돌리기.
static func tick(e: Enemy) -> void:
	if e.has_meta(UNTIL) and not checking(e):
		e.remove_meta(UNTIL)
		e.set_meta(FAILED, true)
		probe_fail += 1
		print("[vs-check] fail %s" % e.data.id)  # probe 전용
		BigBeatCueView.fail(e)
		EnemyDamage.update_mult(e)
	elif e.has_meta(FAILED) and not BossBigBeat.active(e):
		e.remove_meta(FAILED)


## 받는 피해 배율 (못 깬 큰 박자 동안 check_fail_mult, 아니면 1).
static func fail_mult(e: Enemy, d: BossBreakData = BossBreak.DATA) -> float:
	return d.check_fail_mult if e and is_instance_valid(e) and e.has_meta(FAILED) and BossBigBeat.active(e) else 1.0
