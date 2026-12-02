class_name PlayerHurt
extends RefCounted
## 영웅 맞기 (Player에서 나눔, 파일 400줄 규칙 — build/plan/file_size_review.md P1): 접촉·공격 피해, 버팀·막기·무적·숨 돌릴 틈.
## 상태(_hurt_cd·_hurt_total)와 hurt 신호는 Player에 그대로, 여기는 처리 로직만.


## 접촉 피해. amount는 이번 프레임 닿아 있는 적들 중 최대 피해량(없으면 0). 반환: 실제로 피해를 받았으면 true.
static func contact(p: Player, delta: float, amount: int, cause: StringName) -> bool:
	p._hurt_cd = maxf(p._hurt_cd - delta, 0.0)
	if amount <= 0 or p.health == null or p.is_dead() or p.is_invulnerable():
		return false
	return p._take_hit(amount, cause)


## 적 공격 타격. 무적이면 무시.
static func hit(p: Player, amount: int, cause: StringName) -> bool:
	if amount <= 0 or p.health == null or p.is_dead() or p.is_invulnerable():
		return false
	return p._take_hit(amount, cause)


## 피해 공통: 무적 + 주변 적 밀어내기 + 연출. cause = 맞은 원인(HitLog). 막기로 막았으면 false (빗나감, 제어 없음).
## 탐침 (probe/c13-* 가지만, 합치지 않음): 큰 한 방(최대 체력 25% 이상)이 아닌 피해에 곱함. 1이면 그대로.
static var probe_mult: float = float(OS.get_environment("HH_ENEMY_DMG")) if OS.get_environment("HH_ENEMY_DMG") != "" else 1.0


## 탐침 (probe/gw-why만, 합치지 않음): HH_GW_PROBE=nobrace,noswing,nopull 끄기 + 막은 피해 세기 ([gw-probe] 줄).
static var GW_MODE: String = OS.get_environment("HH_GW_PROBE")
static var gw := {}


static func gw_add(k: String, v: float) -> void:
	gw[k] = float(gw.get(k, 0.0)) + v


static func gw_line() -> String:
	var t := gw.duplicate()
	gw.clear()
	return str(t)


static func take(p: Player, amount: int, cause: StringName) -> bool:
	if probe_mult != 1.0 and amount < p.health.max * 0.25:
		amount = roundi(amount * probe_mult)
	var raw := amount
	if p.swing_guarded():  # 광개토: 휘두르는 동안 버팀 (HeroData.swing_guard)
		amount = maxi(roundi(amount * p.hero.swing_guard.damage_taken_mult), 1)
		gw_add("swing_saved", raw - amount)
	var mid := amount
	amount = p.brace.apply(amount)
	gw_add("brace_saved", mid - amount)
	gw_add("raw", raw)
	gw_add("hits", 1)
	if PlayerGuard.block(p):  # 막기 (판 안 패): 한 번 막고 깨진다
		return false
	p.health.damage(amount)
	p.hit_log.note(cause)
	var react := Feedback.feel_data().reaction_data()
	p._hurt_total = HurtResponse.invuln_for(amount, p.health.max, p.hurt_invuln_time, react)
	p._hurt_cd = p._hurt_total
	if p.is_inside_tree() and not p.is_dead():
		HurtResponse.breathe(p.global_position, p.get_tree().get_nodes_in_group(Enemy.GROUP), react)
	Feedback.player_hurt()
	p.hurt.emit(amount)
	return true
