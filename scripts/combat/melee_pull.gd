class_name MeleePull
extends RefCounted
## 평타 내려치기 직전 끌어당기기 (MeleePullData). AutoAttack._melee가 예고를 낼 때 한 번 부른다.


## 이번 타가 끌기 타면 둘레 적을 당긴다. delay = 칼이 닿기까지(초). 반환: 끌기 시작한 적 수.
static func on_windup(atk: AutoAttack, from: Vector2, dir: Vector2, enemy_list: Array, delay: float) -> int:
	var d := atk.stats()
	var p := d.melee_pull if d else null
	if p == null or p.step <= 0 or atk.chain_step != p.step or p.px <= 0.0:
		return 0
	var reach := d.melee_range * ComboSteps.at(d.step_range_mults, atk.chain_step, 1.0)
	var at := from + dir.normalized() * reach * p.reach_share
	var t := minf(p.time, delay - p.end_before)
	if t <= 0.02:
		return 0
	var n := 0
	for e in enemy_list:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.is_queued_for_deletion() or en.health == null or en.health.is_dead():
			continue
		if en.data == null or not en.data.auto_target or en.launch.active():
			continue  # 이미 날아가는 적(마무리·큰 기술의 크게 날리기)은 그대로 둔다 (검토 1)
		if p.grunts_only and (en.data.is_elite or en.data.is_boss):
			continue
		if p.skip_bosses and CritterSwat.is_boss_tier(en):
			continue
		if (en.global_position - from).dot(dir) < 0.0:
			continue  # 영웅 뒤 적은 영웅을 뚫고 끌지 않는다 (검토 3)
		if ShieldScreen.covers(en, from):
			continue  # 방패 벽 뒤의 활병은 벽을 뚫고 끌려오지 않는다
		var off := at - en.global_position
		var dist := off.length()
		if dist > p.radius:
			continue
		var room := dist - en.body_radius * en.size_mult
		var want := minf(p.px, room)
		if want <= 1.0:
			continue
		var k := (en.data.knockback_scale) * (en.poise.knockback_mult() if en.poise else 1.0)
		if want * k <= 1.0:
			continue
		en.launch.start(off / dist, want * k, 0.0, t, 0.0, p.lift_px * AirJuggle.lift_scale(en))  # 높이는 잡몹만
		n += 1
	return n
