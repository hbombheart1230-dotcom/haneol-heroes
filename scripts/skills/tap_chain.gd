class_name TapChain
extends RefCounted
## 탭 연타 (SkillCaster에서 나눔): 탭 하나 = 평타 한 타 / 마무리 기술 / 기억, 손 평타 최소 간격, 기억해 둔 탭 내기.
## 상태(TapCombo)는 SkillCaster.combo에 그대로.


## 제자리 탭 하나: 평타 한 타, 연계가 찼으면 tap 기술 마무리, 너무 빠르면 잠깐 기억. 반환: 마무리면 TAP.
static func tap(c: SkillCaster) -> SkillCaster.Slot:
	var atk := c.auto_attack()
	var can := atk != null and atk.can_manual(c.tap_gap())
	if saves_finisher(c):  # 보이는 적이 없다: 동작은 나가고 넷째 기술은 아낀다
		if can:
			atk.manual_strike(c.combo.on_air_hit(atk.stats()), c.kit.ranged_taps)
		else:
			c.combo.buffer(c.kit.tap_buffer)
		return SkillCaster.Slot.NONE
	var early := _too_early(c)
	match c.combo.decide(c.kit.combo_hits, can, finisher_ok(c) and not early):
		TapCombo.Action.FINISH:
			if not ComboSteps.finisher_ready(atk, c.kit.finisher_after_strike):
				c.combo.buffer(c.kit.finisher_buffer)  # 3타가 닿을 때까지 기억 (F1)
				if atk:  # 그동안 자동 평타가 새 칼을 또 시작해 '닿은 뒤' 틈을 먹지 않게 (빠른 칼 3장: 틈 = 간격 − 닿는 지연 − 닿은 뒤 시간 ≈ 0.01초였다, 12-23)
					atk.hold_auto(c.kit.finisher_buffer)
				return SkillCaster.Slot.NONE
			c.combo.on_finish()
			c.combo.finish_at = EnemyAttack.now_sec()
			var locked := atk != null and atk.lock.active()
			if locked:  # 마무리도 연타 대상 쪽으로
				var to := atk.lock.target.global_position - c.player.global_position
				if to.length_squared() > 1.0:
					c.player.facing = to.normalized()
				atk.lock.release()
			if atk:  # 마무리 전진 (finisher_step_in_px, 없으면 0)
				atk.finisher_step(c.player.facing, c.enemy_source.call() if c.enemy_source.is_valid() else [], locked)
			c.finisher_bite = FinisherBite.for_hero(c.player.hero if c.player else null)  # 첫 닿음에 칼 박힘 (FinisherBite, 풀릴 때 쉭)
			CastFreeze.pre_open(GameTime.now_ms(), CastFreezeData.get_default())  # 누르는 순간 멈칫도 이 4타의 한 번 몫 (12-18)
			var basic_was := CastFreeze.suspend_basic()
			FinisherBite.on_cast(c.player, c.finisher_bite, c.hit_stop_enabled)  # 누르는 순간 짧은 멈칫 (기본 0 = 없음)
			CastFreeze.resume_basic(basic_was)
			var cd := c.cooldown_left(SkillCaster.Slot.TAP) if c.kit.combo_finisher_free 				else c.kit.tap.cooldown * c.kit.combo_finisher_cd_ratio  # 따로 도는 마무리는 단추 쿨타임을 그대로 둔다
			c.cast(SkillCaster.Slot.TAP, 0.0, c.kit.combo_finisher_mult, cd)
			c.finisher_bite = null
			if atk:  # 마무리 동작이 끝날 때까지 다음 1타(손·자동)가 끼어들지 않게
				atk.busy_for(recover(c))
			c.combo_count.emit(c.kit.combo_hits + 1)  # 마무리 = combo_hits + 1타 (광개토 3타)
			return SkillCaster.Slot.TAP
		TapCombo.Action.HIT:
			var keep := c.combo.streak >= c.kit.combo_hits  # 박자 앞이라 평타로 돌린 탭은 마무리 자리를 지킨다
			atk.manual_strike(c.combo.on_hit(c.kit.combo_hits, atk.stats()), c.kit.ranged_taps)
			if keep and early:
				c.combo.streak = c.kit.combo_hits
			_arm(c)  # 4타 자동: 손으로 찬 3타도 마무리를 기다린다
		TapCombo.Action.BUFFERED:  # 마무리 동작 중이면 풀릴 때까지 한 번 기억 (자동 평타가 먼저 먹지 않게)
			var keep := c.kit.tap_buffer + (atk.busy_left() if atk else 0.0)
			c.combo.buffer(keep)
			if atk:
				atk.hold_auto(keep)
	return SkillCaster.Slot.NONE


## 연타 마무리를 낼 수 있는지 (쿨타임 면에서): 따로 도는 마무리면 늘, 아니면 tap 기술 쿨타임이 끝났을 때.
static func finisher_ok(c: SkillCaster) -> bool:
	return c.kit != null and c.kit.tap != null and (c.kit.combo_finisher_free or c.is_ready(SkillCaster.Slot.TAP))


## 빠른 칼: 앞 마무리로부터 박자(quick_min_cycle) 안이면 마무리 대신 평타 (카드 0장이면 늘 거짓).
static func _too_early(c: SkillCaster) -> bool:
	return c.kit != null and c.kit.quick_cards > 0.0 and c.combo.streak >= c.kit.combo_hits and EnemyAttack.now_sec() - c.combo.finish_at < c.kit.quick_min_cycle


## 다음 탭이 마무리인 상태 (1·2·3을 이었고 낼 수 있음) — 준비 표시도 이것만 본다 (표시가 뜨면 반드시 마무리).
static func finisher_armed(c: SkillCaster) -> bool:
	return c.kit != null and c.combo.streak >= c.kit.combo_hits and finisher_ok(c) and not _too_early(c) and not saves_finisher(c)


## 1·2·3은 찼는데 보이는 적이 하나도 없어 넷째 기술을 아끼는 중인가 (AimKeep 끝까지 = 세종·사임당). 적이 보이면 바로 나간다.
static func saves_finisher(c: SkillCaster) -> bool:
	if c.kit == null or c.player == null or c.combo.streak < c.kit.combo_hits or not c.enemy_source.is_valid():
		return false
	var atk := c.auto_attack()
	return atk != null and AimKeep.mode(atk.stats()) == AimKeep.Mode.FULL and AimKeep.nobody_seen(c.player, atk.stats(), c.enemy_source.call())


## 마무리 뒤 평타를 막는 시간(초): kit.finisher_recover, 음수면 마무리 시전 동작 길이 (그림이 없으면 0).
static func recover(c: SkillCaster) -> float:
	if c.kit.finisher_recover >= 0.0:
		return c.kit.finisher_recover
	var sheet := c.player.hero.sprite_sheet if c.player and c.player.hero else null
	if sheet == null:
		return 0.0
	return CastAnim.of(c.kit.tap, sheet).seconds


## 손 평타 최소 간격(초): 평타 간격 × tap_min_gap_mult (공격속도 강화를 따른다).
static func gap(c: SkillCaster) -> float:
	var atk := c.auto_attack()
	if atk == null or c.kit == null:
		return 0.0
	var d := atk.stats()
	var next := ComboSteps.next_step(c.combo.step, d)  # 다음 타 번호의 박자 (빠름·빠름·묵직)
	return (d.ranged_interval if c.kit.ranged_taps else d.melee_interval) * ComboSteps.at(d.step_gap_mults, next, c.kit.tap_min_gap_mult)


## 기억해 둔 탭: 칠 수 있게 되면(또는 마무리가 준비되면) 바로 낸다.
static func flush(c: SkillCaster) -> void:
	if not c.combo.has_buffer() or c.player == null or c.player.is_dead():
		return
	var instant := c._instant_slot()  # 기억해 둔 탭도 반격·대시 연계가 열리면 그쪽이 먼저 (Codex 41741bc 지적)
	if instant != SkillCaster.Slot.NONE:
		c.combo.buffer(0.0)
		var held := c.auto_attack()
		if held:  # 기억해 둔 탭을 반격·대시 연계가 썼으면 자동 평타 쉼도 푼다 (탭 기억이 영웅별로 길어져서, F2 독립 검토)
			held.hold_auto(0.0)
		c.cast(instant)
		return
	var atk := c.auto_attack()
	var finish := finisher_armed(c)
	if finish or (atk and atk.can_manual(c.tap_gap())):
		tap(c)


## 영웅의 AutoAttack을 연타에 잇는다 (SkillCaster.auto_attack이 처음 한 번): 자동 평타를 연계 수에 넣을지는
## kit.combo_auto_counts, 손 평타가 닿으면(원거리는 쏘면) 연타 글씨, 내닫기는 연타를 끊는다 (다음 탭은 1타).
static func wire(c: SkillCaster, atk: AutoAttack) -> void:
	atk.melee_windup.connect(func(_d: Vector2) -> void: _auto_swing(c, atk))
	atk.ranged_windup.connect(func(_d: Vector2) -> void: _auto_swing(c, atk))
	atk.melee_swung.connect(func(_d: Vector2, hits: int) -> void: _manual_land(c, hits > 0 and atk.swing_manual))
	atk.projectile_fired.connect(func(_p: Projectile) -> void: _manual_land(c, atk.shot_manual))
	c.player.dash_started.connect(func(_d: Vector2) -> void:
		ComboSteps.cancel_swing(atk)
		c.combo.on_finish())  # 마무리가 새지 않게


static func _manual_land(c: SkillCaster, landed: bool) -> void:
	if landed and c.combo.streak > 0:
		c.combo_count.emit(c.combo.streak)


static func _auto_swing(c: SkillCaster, atk: AutoAttack) -> void:
	if c.kit == null or atk.last_manual:
		return
	if _auto_on(c) and c.combo.streak >= c.kit.combo_hits and finisher_ok(c):
		_arm(c)  # 이미 1·2·3이 찼다 (손·자동·섞임): 다시 1타로 세지 않고 마무리를 기다린다 (검토 12-08: 손 3타 뒤 자동 평타가 지우던 것)
		return
	if c.kit.combo_auto_counts or _auto_on(c):
		c.combo.on_auto_hit(c.kit.combo_hits)
		_arm(c)


## 4타 자동을 이 영웅에게 쓰는지 (스위치 켬 + 고른 영웅만 — 부른 동료 영웅은 아님, SkillCaster.auto_finish_on).
static func _auto_on(c: SkillCaster) -> bool:
	return c.auto_finish_on and AutoFinishData.get_default().on


## 1·2·3이 찼으면 마무리를 기다린다 (auto_finish). 손으로 찬 3타도 같은 끝 (탭으로 더 빨리 낼 수도 있다).
static func _arm(c: SkillCaster) -> void:
	if _auto_on(c) and c.combo.streak >= c.kit.combo_hits:
		c.combo.auto_left = AutoFinishData.get_default().wait
		var atk := c.auto_attack()
		if atk and finisher_ok(c):  # 마무리를 기다리는 동안 자동 평타는 새 칼을 시작하지 않는다 (닿은 뒤 마무리가 나갈 틈을 비움, 위와 같은 까닭)
			atk.hold_auto(c.kit.finisher_buffer)


## 4타 자동 (AutoFinishData, 매 프레임 SkillFlow): 3타가 닿았고 마무리가 준비됐고 마무리가 닿을 거리에 적이 있으면
## 손 탭 넷째와 같은 마무리 (tap). 준비가 안 됐으면(쿨타임) 이번 것은 버린다 — 평타로 새지 않게. 반환: 냈으면 true.
## 모으는 중·버튼을 누른 중에는 내지 않는다 (한 손가락이 다른 걸 하는 중).
static func auto_finish(c: SkillCaster) -> bool:
	if c.player != null and c.player.hinder.hushed():  # 숨죽이기: 자동 4타도 쉼
		return false
	if c.combo.auto_left <= 0.0 or c.kit == null or c.player == null or c.player.is_dead() or c.player.is_dashing():
		return false
	if not _auto_on(c) or c.combo.streak < c.kit.combo_hits or not finisher_ok(c):
		c.combo.auto_left = 0.0
		return false
	if c._is_charging_alive() or c.input.state == SkillInput.State.PRESSED or c.input.state == SkillInput.State.CHARGING:
		return false
	var atk := c.auto_attack()
	if atk and (atk._release_left >= 0.0 or not ComboSteps.finisher_ready(atk, c.kit.finisher_after_strike)):
		return false  # 3타가 아직 닿지(던지는 영웅은 손을 떠나지) 않음: 기다림
	var foe := foe_in_reach(c)
	if foe == null:
		if atk and not c.combo.has_buffer():
			atk.hold_auto(0.0)  # 3타는 닿았는데 마무리가 닿을 적이 없다 (죽음·멀어짐): 기다리던 쉼을 바로 푼다 (12-23 검토)
		return false  # 허공에 터지지 않게 (기다리다 auto_left가 다하면 없음)
	c.combo.auto_left = 0.0
	if atk and atk.lock.active():
		atk.lock.release()  # 손 탭이 잡아 둔 먼 대상 말고, 지금 닿는 적 쪽으로
	var to := foe.global_position - c.player.global_position
	if to.length_squared() > 1.0:
		c.player.facing = to.normalized()  # 마무리 전진·원도 그 적 쪽으로 (걷는 쪽이 아니라)
	return tap(c) == SkillCaster.Slot.TAP


## 마무리가 닿을 거리 안의 가장 가까운 산 적 (자동 평타가 안 노리는 목책 등은 뺌). 없으면 null.
## 거리: 마무리 기술에 원 반지름(radius)이 있으면 그것, 없으면 평타 거리 × AutoFinishData 배율.
static func foe_in_reach(c: SkillCaster) -> Enemy:
	var atk := c.auto_attack()
	if atk == null or not c.enemy_source.is_valid():
		return null
	var af := AutoFinishData.get_default()
	var d := atk.stats()
	var reach := d.ranged_range * af.ranged_reach_mult if c.kit.ranged_taps else d.melee_range * af.melee_reach_mult
	var def := c.kit.tap
	if def and "radius" in def and float(def.get("radius")) > 0.0 and not c.kit.ranged_taps:
		reach = minf(reach, float(def.get("radius")))
	var at := c.player.global_position
	var view := AimView.rect(c.player, c.kit.target_on_screen_margin)  # 화면 안만 (세종 12-16)
	var best: Enemy = null
	var best_d := INF
	var kept := AimKeep.skill_target(c.player, INF)
	for e in c.enemy_source.call():
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or en.health.is_dead():
			continue
		if (en.data and not en.data.auto_target) or not AimView.allows(view, en.global_position) or AimKeep.skip_hidden(c.player, en):
			continue
		var dist := en.global_position.distance_to(at) - en.body_radius * en.size_mult
		if dist <= reach and en == kept:
			return en  # 치던 적이 닿으면 그 적 쪽으로
		if dist <= reach and dist < best_d:
			best = en
			best_d = dist
	return best
