class_name SimWorld
extends RefCounted
## BossSim 손으로 굴리는 세계 한 틱 (BossSim에서 나눔, 동작 같음): 기술 박자 타격·소환물, 영웅 탄, 적·예고·화살과 접촉 피해.
## BossSim._tick_rakes·_tick_shots·_tick_world가 한 줄로 부른다.


## 기술 박자 타격 한 틱 (WaveRake): 손으로 굴리는 동안 물리 틱이 돌지 않아, 예전엔 첫 타 뒤 타들이 시뮬에서 빠졌다.
static func tick_rakes(s: BossSim) -> void:
	for c in s.suite.get_children():
		if c is WaveRake and not c.is_queued_for_deletion():
			c.set_physics_process(false)
			(c as WaveRake)._physics_process(BossSim.DT)
		elif BossSim.TICK_SUMMONS and (c is SummonCritter or c is OrbitGlyphs or c is DamageZone) and not c.is_queued_for_deletion():
			c.set_physics_process(false)  # 내 편 소환물·장판 (사임당 풀벌레, 세종 정음진 글자 고리, 먹 웅덩이)
			c._physics_process(BossSim.DT)
			if c.is_queued_for_deletion():
				c.free()


## 영웅 탄 한 틱: 움직이고, 적 피격 원(BossSim.HURT_R)에 닿으면 HitBox2D가 하듯 피해를 준다 (손으로 굴리면 영역 겹침이 갱신되지 않음).
static func tick_shots(s: BossSim, list: Array) -> void:
	for c in s.suite.get_children():
		if not (c is Projectile) or c.is_queued_for_deletion():
			continue
		var pr := c as Projectile
		pr._physics_process(BossSim.DT)
		if pr.is_queued_for_deletion() or pr.ignore_collisions:
			continue
		var seen: Dictionary = s._proj_hits.get_or_add(pr.get_instance_id(), {})
		for e in list:
			if is_instance_valid(e) and not seen.has(e) and not e.health.is_dead() \
					and pr.hit_reach(e.global_position) <= BossSim.HURT_R:  # 판정 원·캡슐 (Projectile.hit_reach)
				seen[e] = true
				pr._on_area_entered(e.get_node("HurtBox2D"))
				if pr.ignore_collisions:
					break


## 적·예고·화살 한 틱. 받은 피해를 공격 종류별로 센다.
static func tick_world(s: BossSim, list: Array, res: Dictionary) -> void:
	var player := s.player
	for c in s.spawner.get_children():
		if c.is_queued_for_deletion():  # 손으로 굴리는 동안은 프레임이 끝나지 않아 지운 노드가 남아 있다
			continue
		var before := player.health.current
		var key := ""
		if c is Enemy and is_instance_valid(c) and not (c as Enemy).health.is_dead():
			var e := c as Enemy
			var kind: int = e.attack.data.kind if e.attack else -1
			e._physics_process(BossSim.DT)
			var dv := e.get_node_or_null("DrumVolley") as DrumVolley  # 북잡이의 북 (손으로 굴리는 동안 자식 틱이 안 돈다 — 어려움 성질 박자도)
			if dv:
				dv.tick(BossSim.DT)
			key = ("boss_" if e == s.boss else "minion_") + str(kind)
		elif c is SpawnWarning or c is BossStaging or c is BossMark or c is Lifetime or c is TideLinger:  # 함께 터질 표시·세운 것 수명도 판 틱으로
			c._physics_process(BossSim.DT)
		elif c is EnemyArrow:
			if (c as EnemyArrow).step(BossSim.DT):
				c.free()
			key = "arrow"
		if player.health.current < before:
			res["by"][key] = int(res["by"].get(key, 0)) + before - player.health.current
			if res.has("hits"):  # 패턴 보고용 (물결 시뮬 결과에는 없다)
				res["hits"][key] = int(res["hits"].get(key, 0)) + 1
	# 접촉 피해 (시뮬레이션 영웅에는 감지 영역이 없어 손으로 잰다)
	var touch := 0
	for e in (list if s.contact else []):
		if is_instance_valid(e) and not e.health.is_dead() \
				and e.global_position.distance_to(player.global_position) <= BossSim.SENSOR + e.body_radius * e.size_mult:
			touch = maxi(touch, ContactRule.damage(e))  # 게임과 같은 접촉 규칙 (대장은 공격 중에만)
	var hp := player.health.current
	player.apply_contact_damage(0.0, touch)
	if player.health.current < hp:
		res["by"]["contact"] = int(res["by"].get("contact", 0)) + hp - player.health.current
