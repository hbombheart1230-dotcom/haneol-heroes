class_name PlayerHurt
extends RefCounted
## 영웅 맞기 (Player에서 나눔, 파일 400줄 규칙 — build/plan/file_size_review.md P1): 접촉·공격 피해, 버팀·막기·무적·숨 돌릴 틈.
## 상태(_hurt_cd·_hurt_total)와 hurt 신호는 Player에 그대로, 여기는 처리 로직만.


## 접촉 피해. amount는 이번 프레임 닿아 있는 적들 중 최대 피해량(없으면 0). 반환: 실제로 피해를 받았으면 true.
static func contact(p: Player, delta: float, amount: int, cause: StringName) -> bool:
	p.late.tick(p)  # 늦은 회피 창이 지난 맞음을 굳힌다
	p._hurt_cd = maxf(p._hurt_cd - delta, 0.0)
	if amount > 0 and p.health != null and not p.is_dead() and not p.is_invulnerable():
		p.bite.dash_out()  # 먼저 누른 내닫기 (BladeBite). 무적이면 닿아 있기만 해도 박힘이 끊기지 않게 그대로
	if amount <= 0 or p.health == null or p.is_dead() or p.is_invulnerable():
		return false
	var prev := HitLog.cur  # 우두머리 돌진처럼 적 쪽에서 부르면 그 적이 이미 들어 있다
	if prev == null and is_instance_valid(p.contact_src):
		HitLog.cur = p.contact_src  # 맞은 기록: 닿은 적
	var ok := p._take_hit(amount, cause)
	HitLog.cur = prev
	return ok


## 적 공격 타격. 무적이면 무시.
static func hit(p: Player, amount: int, cause: StringName) -> bool:
	if amount > 0 and p.health != null and not p.is_dead():
		p.bite.dash_out()  # 먼저 누른 내닫기 (BladeBite)
	if amount <= 0 or p.health == null or p.is_dead() or p.is_invulnerable():
		return false
	return p._take_hit(amount, cause)


## 피해 공통: 무적 + 주변 적 밀어내기 + 연출. cause = 맞은 원인(HitLog). 막기로 막았으면 false (빗나감, 제어 없음).
static func take(p: Player, amount: int, cause: StringName) -> bool:
	if p.swing_braced():  # 광개토: 휘두르는 동안 버팀 (HeroData.swing_guard, 내닫기 다 썼을 때만이면 그때만)
		amount = maxi(roundi(amount * p.hero.swing_guard.damage_taken_mult), 1)
	amount = p.brace.apply(amount)
	if PlayerGuard.block(p):  # 막기 (판 안 패): 한 번 막고 깨진다
		return false
	var late := p.late.wants(p)  # 늦은 회피 봐주기 (LateDodge): 창 안에 내닫으면 이 한 대를 되돌린다
	var dying := late and p.late.begin(p, amount)  # 죽는 한 대는 창이 지난 뒤에 깎는다
	p.hit_log.note(cause)  # 깎기 전에 (쓰러지는 신호가 마지막 원인을 보게)
	var missing_after := p.health.max - maxi(p.health.current - amount, 0)
	if not dying:
		p.health.damage(amount)
	if p.hero and p.hero.rally and not dying and not p.is_dead():  # 되찾기 (광개토 G안 12-13): 맞은 몫 일부를 옅게 남긴다 (쓰러지는 타는 안 남김)
		p.rally.on_hurt(p.hero.rally, amount, missing_after, cause)
	var react := Feedback.feel_data().reaction_data()
	p._hurt_total = HurtResponse.invuln_for(amount, p.health.max, p.hurt_invuln_time, react)
	p._hurt_cd = p._hurt_total
	if not late and not p.is_dead():
		shake_off(p)
	Feedback.player_hurt(float(amount) / maxf(p.health.max, 1.0))
	if not p.is_dead():  # 맞는 순간 멈춤·밀림·움찔 (죽는 타는 쓰러짐 연출이 맡음)
		p.hurt_beat.fire(p, p.hit_log.src, GameTime.now_ms())
	p.hurt.emit(amount)
	return true


## 맞은 뒤 적 쪽 일: 되찾는 틈을 노리는 정예 (StageSmarts, 어려움부터)와 숨 돌릴 틈 밀어내기. 봐줄 수 있는 타면 창이 지난 뒤 LateDodge가 부른다.
static func shake_off(p: Player) -> void:
	if p.hero and p.hero.rally:
		StageSmarts.on_hero_hurt(p)
	if p.is_inside_tree():
		HurtResponse.breathe(p.global_position, p.get_tree().get_nodes_in_group(Enemy.GROUP), Feedback.feel_data().reaction_data())


## 가벼운 맞음 (불길·독 늪 같은 바닥 지속 피해 — 16.1 "맞은지도 모르겠는데 죽어"): 무적·밀쳐내기·숨 돌릴 틈은 없이
## (불 속에 서서 무적이 되지 않게) 알림만 — 짧은 번쩍·지글 소리·짧은 진동·옅은 가장자리 (DeathBeatData 가벼운 맞음).
## 원인은 세지 않고 마지막 원인만 남긴다 (세기는 부르는 쪽이 HitLog.note로 따로).
static func light(p: Player, amount: int, cause: StringName) -> bool:
	if amount <= 0 or p.health == null or p.is_dead() or p.is_invulnerable():
		return false
	p.hit_log.mark(cause)
	p.health.damage(amount)
	Feedback.player_light_hurt()
	p.light_hurt.emit(amount)
	return true
