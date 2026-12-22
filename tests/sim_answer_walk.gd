class_name SimAnswerWalk
extends RefCounted
## 시뮬 봇: 큰 필살 답 창 동안 답 물체(사슬 등) 쪽으로 걷고, 멀면 내닫는다 (메인 12-22 구루시마 태풍 — 세종 ③).
## 봇이 바뀌면 옛 숫자와 비교가 안 되므로 이 측정에만 켜는 환경값: HH_AP_ANSWER=1. 기본 꺼짐 = 예전 봇 그대로.
## 지금/새로 두 가지에 같은 봇으로 재야 한다 (도구만, 게임 쪽은 바꾸지 않음).

static var ON: bool = OS.get_environment("HH_AP_ANSWER") == "1"
const NEAR := 70.0  ## 이 안이면 서서 친다 (사슬 몸 반경 26 + 칼 닿는 거리 안)
const DASH_FROM := 260.0  ## 이보다 멀면 내닫기 (밀려난 뒤 틈에 되돌아가기)


## 답 창이면 가장 가까운 살아 있는 답 물체 쪽으로 움직이고 그것을 돌려준다 (평타 대상으로). 아니면 null.
static func tick(boss: Enemy, p: Player) -> Enemy:
	if not ON or boss == null or p == null or not BossPilsalAnswer.answering(boss):
		return null
	var best: Enemy = null
	var bd := INF
	for w: Variant in boss.get_meta(BossPilsalAnswer.TARGETS, []):
		if not is_instance_valid(w) or (w as Enemy).health.is_dead():
			continue
		var d := p.global_position.distance_to((w as Enemy).global_position)
		if d < bd:
			bd = d
			best = w as Enemy
	if best == null:
		return null
	var dir := (best.global_position - p.global_position).normalized()
	p.set_move_input(dir if bd > NEAR else Vector2.ZERO)
	if bd > DASH_FROM and not p.is_dashing() and p.dash.can_consume():
		p.request_dash(dir)
	return best
