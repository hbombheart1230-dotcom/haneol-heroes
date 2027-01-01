class_name CritterBossRules
extends RefCounted
## 풀벌레의 대장급 규칙 (SummonCritter의 규칙을 나눈 것): 함께 앉는 자리, 떨쳐진 뒤, 물 때 느림.


## 이 대장급에 자리가 없는지 (seat_max): 이미 앉은 벌레는 그대로.
## seats = 한 번 고르는 동안 같이 쓰는 셈판 (적 → 앉은 수): 비어 있으면 벌레 무리를 한 번만 훑어 채운다 (적마다 다시 세지 않게).
static func seated_out(c: SummonCritter, en: Enemy, seats: Dictionary = {}) -> bool:
	if c.seat_max <= 0 or en == c.target or not CritterSwat.is_boss_tier(en):
		return false
	if seats.is_empty():
		seats[&"counted"] = true
		for n in c.get_tree().get_nodes_in_group(CritterSkill.GROUP):
			var o := n as SummonCritter
			if o != null and o != c and o.owner_node == c.owner_node and not o.is_queued_for_deletion() and is_instance_valid(o.target):
				seats[o.target] = int(seats.get(o.target, 0)) + 1
	return int(seats.get(en, 0)) >= c.seat_max


## 우두머리급이 몸에서 떨쳐 냄 (BossShake, CritterSwat 털기). 모으기가 켜져 센 적에 몰렸던 벌레는 죽지 않고 흩어져 남은 입을 둘레 졸병에게 쓴다
## (31: 몰린 벌레가 한 입 만에 다 죽어, 벌레 패를 모을수록 약해지던 것). 대장 곁 졸병을 물다 또 털려도 입이 남은 동안은 다시 흩어진다. 옆에 졸병이 없으면 예전처럼 사라진다.
static func shaken(c: SummonCritter, from: Enemy) -> void:
	var piled := c.scattered or c.troops_first or (is_instance_valid(c.target) and CritterSwat.is_boss_tier(c.target))  # 물던 적이 이 틱에 풀렸을 수 있다 (풀린 적을 형 있는 인자로 넘기지 않게)
	if piled and not c.little and not c.one and c.hits < c.bites and is_instance_valid(c.owner_node) and CritterPile.rule(c.owner_node) != null:
		var first := not c.scattered
		c.scattered = true
		c.troop_k = 1.0
		c.shy = true
		c.roam = true
		var to := c.pick_target()
		if to and not CritterSwat.is_boss_tier(to):
			if c.swat_vfx and first:  # 먹 튐은 처음 떨쳐질 때만
				Feedback.vfx_burst(c.swat_vfx, c.global_position)
			c.global_position = from.global_position + from.global_position.direction_to(to.global_position) * (from.body_radius * from.size_mult + c.shake_margin + 10.0)
			c._trail.clear()
			c._cd = 0.0
			return
	c.swatted()


## 우두머리급을 문 순간: 멈칫 대신 느림.
static func slow_on_bite(c: SummonCritter, t: Enemy) -> void:
	if c.boss_bite_slow < 1.0 and c.boss_soft and CritterSwat.is_boss_tier(t):
		var by_was := BossBreak.by
		BossBreak.by = MetaRef.valid(c.ctx.player) as Player  # 무력화 몫은 벌레 주인의 배율로 (부른 사임당)
		t.slow(c.boss_bite_slow, c.boss_bite_slow_time)  # 우두머리급: 멈칫 대신 느림
		BossBreak.by = by_was
