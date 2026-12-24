class_name FightRhythm
extends RefCounted
## 우두머리·중간 우두머리 싸움의 박자 확인 (test_boss_balance_sim, test_mid_boss): 막힘·묶임을 문제 목록으로 돌려준다.
## 막힘 = 칠 수 없는 시간(cant_act)을 뺀 공격 간격 (gaps_free). 맨 간격(gaps)은 무대 무적 박자(staged)만 뺀다 (휘청은 포함). 그런데 휘청을 빼기만 하면 소환물이 우두머리를 계속 휘청이게 묶어도
## 통과하므로, 휘청 비율(boss_stun / time)과 맨 간격(gaps) 상한을 함께 둔다.

## 싸움 시간 중 우두머리가 휘청인 몫 상한.
const STUN_MAX := 0.35
## 휘청을 빼지 않은 공격 간격 상한(초): 이보다 길게 한 번도 치지 못하면 묶인 것 (무대 무적 박자는 묶임이 아니라 뺀다, 12-14).
const RAW_GAP_MAX := 15.0


## 우두머리가 칠 수 없는 시간인가 (gaps_free에서 뺀다): 휘청·기절, 넘어짐, 멈춤, 그리고 무대 무적 박자 (phase_invuln —
## 단계 전환 '치지도 맞지도 않는 한 박자'·광폭 외침(보스 틀 frenzy_invuln 7초)·솟아오르기). 휘청 비율(boss_stun)에는 넣지 않는다.
## 필살 답 창(answer_window)도 뺀다.
static func cant_act(e: Enemy) -> bool:
	return e.is_stunned() or (e.reaction != null and e.reaction.is_down()) or e.is_frozen() or e.phase_invuln > 0.0 or answer_window(e)


## 필살을 걸고 답을 기다리는 동안인가 (묵포공 덩굴 10초, 이만주 덫 9.4초): 도토리를 던지고 덮치지만 공격 예고로는 안 세어져 '막힘'으로
## 잡혔다 (진짜 판 36판에서 확인, 12-25). 창 동안 평소대로 싸우는 틀(와키 군기, FIGHT)은 빼지 않는다. 창이 안 끝나면 맨 간격 상한이 잡는다.
static func answer_window(e: Enemy) -> bool:
	return BossPilsalAnswer.answering(e) and BossBigBeat.gathering(e)


## 무대 무적 박자만 (영웅이 건 휘청·넘어짐·멈춤이 아닌데 phase_invuln): 단계 전환·광폭 외침·솟아오르기. 묶임(gaps)에서 뺀다.
static func staged(e: Enemy) -> bool:
	return e.phase_invuln > 0.0 and not (e.is_stunned() or (e.reaction != null and e.reaction.is_down()) or e.is_frozen())


## 보스 예고 시작 때 (boss_sim): 지난 타 뒤 raw초 간격을 맨 간격(gaps, 무대 박자 뺌)·막힘(gaps_free, 칠 수 없던 시간 모두 뺌)으로.
static func add_gap(res: Dictionary, raw: float, cant: float, stage: float) -> void:
	res["gaps"].append(snappedf(raw - stage, 0.01))
	res["gaps_free"].append(snappedf(raw - cant, 0.01))


static func stun_ratio(r: Dictionary) -> float:
	return float(r.get("boss_stun", 0.0)) / maxf(float(r["time"]), 0.1)


static func longest_gap(r: Dictionary) -> float:
	var g: Array = r.get("gaps", [])
	return 0.0 if g.is_empty() else float(g.max())


## 같은 공격을 또 했나 (이어치기 아닐 때): 게임이 고를 때 쓰는 꼴(BossPatternPicker.shape_of)이 같을 때. 기술 이름이 둘 다 있는데 다르면 다른 공격이다
## (와키 부채바람 → 사슬 끝 베기). 데이터의 kind만 보면 연타 끝의 내려치기(pick_kind로 연타 종류)와 뛰어들기·침이 모두 '내려치기'라
## 서로 다른 공격을 같다고 했다 (오이당, 12-25).
static func same_attack(prev: EnemyAttackData, cur: EnemyAttackData) -> bool:
	if prev.follow_up == cur or (prev.move_name != "" and cur.move_name != "" and prev.move_name != cur.move_name):
		return false
	return BossPatternPicker.shape_of(prev) == BossPatternPicker.shape_of(cur)


## 문제 목록 (비면 통과). free_max = 휘청을 뺀 간격 상한.
## 광폭 외침·답 창은 간격에서 이미 빠지므로 free_max에 더하지 않는다 (전엔 틀 대장에 외침 7초를 또 더해 16초 막혀도 통과했다, 12-25).
static func problems(r: Dictionary, label: String, free_max: float, raw_max: float = RAW_GAP_MAX, stun_max: float = STUN_MAX) -> Array[String]:
	var out: Array[String] = []
	for g in r.get("gaps_free", []):
		if float(g) >= free_max:
			out.append("%s stalled %.2fs" % [label, g])
	if longest_gap(r) >= raw_max:
		out.append("%s locked %.2fs" % [label, longest_gap(r)])
	if stun_ratio(r) > stun_max:
		out.append("%s stunned %.0f%%" % [label, stun_ratio(r) * 100.0])
	return out
