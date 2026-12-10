class_name PlayerStats
extends RefCounted
## 영웅 수치 입히기 (Player에서 나눔, 파일 400줄 규칙 — build/plan/file_size_review.md P1): 고른 영웅의 수치를 Player에 옮기고,
## 성장으로 바뀐 수치를 다시 읽는다. 상태는 Player에 그대로 (시험·다른 코드가 읽는다), 여기는 옮기는 로직만.


static func apply(p: Player, h: HeroData) -> void:
	p.hero = h
	p.dash_runner = DashStyleRunner.new(h.dash_style) if h.dash_style else null
	p.move_speed = h.move_speed
	p.move_accel_time = h.move_accel_time
	p.move_decel_time = h.move_decel_time
	p.dash_distance = h.dash_distance
	p.dash_duration = h.dash_duration
	p.max_dash_charges = h.max_dash_charges
	p.dash_recharge_time = h.dash_recharge_time
	p.hurt_invuln_time = h.hurt_invuln_time
	p.evade_invuln_time = h.evade_invuln_time
	if p.health:
		p.health.max = h.max_hp
		p.health.current = h.max_hp


## 성장으로 hero 수치가 바뀐 뒤 다시 읽는다 (체력은 늘어난 만큼 회복, 대시 충전은 늘어난 만큼 채움).
static func refresh(p: Player, old_max_hp: int) -> void:
	var hero := p.hero
	if hero == null:
		return
	p.move_speed = hero.move_speed
	p.dash_distance = hero.dash_distance
	p.dash_duration = hero.dash_duration
	p.hurt_invuln_time = hero.hurt_invuln_time
	p.evade_invuln_time = hero.evade_invuln_time
	p.dash_recharge_time = hero.dash_recharge_time
	p.dash.recharge_time = maxf(hero.dash_recharge_time, 0.01)
	if hero.max_dash_charges != p.max_dash_charges:
		var diff := hero.max_dash_charges - p.max_dash_charges
		p.max_dash_charges = maxi(hero.max_dash_charges, 1)
		p.dash.max_charges = p.max_dash_charges
		p.dash.charges = clampi(p.dash.charges + maxi(diff, 0), 0, p.max_dash_charges)
	if p.health and hero.max_hp != old_max_hp:
		p.health.max = hero.max_hp
		p.health.current = clampi(p.health.current + maxi(hero.max_hp - old_max_hp, 0), 1, p.health.max)
