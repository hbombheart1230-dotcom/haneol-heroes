class_name SimAnswerWalk
extends RefCounted
## 시뮬 봇: 큰 필살 답 창 동안 답 물체(사슬 등) 쪽으로 걷고, 멀면 내닫는다 (메인 12-22 구루시마 태풍 — 세종 ③).
## 봇이 바뀌면 옛 숫자와 비교가 안 되므로 이 측정에만 켜는 환경값: HH_AP_ANSWER=1. 기본 꺼짐 = 예전 봇 그대로.
## 지금/새로 두 가지에 같은 봇으로 재야 한다 (도구만, 게임 쪽은 바꾸지 않음).

static var ON: bool = OS.get_environment("HH_AP_ANSWER") == "1"
const NEAR := 70.0  ## 이 안이면 서서 친다 (사슬 몸 반경 26 + 칼 닿는 거리 안)
const DASH_FROM := 260.0  ## 이보다 멀면 내닫기 (밀려난 뒤 틈에 되돌아가기)


## 답 창이면 가장 가까운 살아 있는 답 물체 쪽으로 움직이고 그것을 돌려준다 (평타 대상으로). 아니면 null.
static func tick(boss: Enemy, p: Player, force := false) -> Enemy:
	if not (ON or force) or boss == null or p == null or not BossPilsalAnswer.answering(boss):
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
		BotLift.dash(p, dir)  # 봇의 손을 거친다 (12-26: 모으다 내닫던 샛길). 봇이 없는 판은 request_dash 그대로
	return best


## 군기 먼저 꺾기 (메인 12-22 와키 싸움 길이): HH_AP_FLAG=1에서만. 사람처럼 꽂힌 것을 FLAG_NOTICE초 뒤에 알아채고,
## 우두머리 예고 중이거나 내닫는 중이면 피하기 먼저 (null). 살아 있는 군기(BossFrame.PLANTS)가 없으면 null — 다른 대장·무대는 그대로.
static var FLAG_ON: bool = OS.get_environment("HH_AP_FLAG") == "1"
const FLAG_NOTICE := 0.5
const SEEN := &"sim_flag_seen"


static func flag_tick(boss: Enemy, p: Player, force := false) -> Enemy:
	if not (FLAG_ON or force) or boss == null or p == null or not boss.has_meta(BossFrame.PLANTS):
		return null
	if p.is_dashing() or (boss.attack and boss.attack.state == EnemyAttack.State.WINDUP):
		return null
	var now := EnemyAttack.now_sec()
	var best: Enemy = null
	var bd := INF
	for w: WeakRef in boss.get_meta(BossFrame.PLANTS):
		var f := w.get_ref() as Enemy
		if f == null or not is_instance_valid(f) or f.health == null or f.health.is_dead():
			continue
		if not f.has_meta(SEEN):
			f.set_meta(SEEN, now)
		if now - float(f.get_meta(SEEN)) < FLAG_NOTICE:
			continue
		var d := p.global_position.distance_to(f.global_position)
		if d < bd:
			bd = d
			best = f
	if best == null:
		return null
	var dir := (best.global_position - p.global_position).normalized()
	p.set_move_input(dir if bd > NEAR else Vector2.ZERO)
	if bd > DASH_FROM and p.dash.can_consume():
		BotLift.dash(p, dir)  # 봇의 손을 거친다 (12-26: 모으다 내닫던 샛길). 봇이 없는 판은 request_dash 그대로
	return best


## 봇 겨눌 곳 (game_autopilot): 필살 답 물체 (tick) → 살아 있는 군기 (flag_tick, 나중 것이 앞섬) → 대장.
static func target(boss: Enemy, p: Player) -> Enemy:
	var t: Enemy = boss
	var aw := tick(boss, p)
	t = aw if aw else t
	var fw := flag_tick(boss, p)
	return fw if fw else t

