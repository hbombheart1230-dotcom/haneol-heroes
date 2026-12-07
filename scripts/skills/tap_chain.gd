class_name TapChain
extends RefCounted
## 탭 연타 (SkillCaster에서 나눔): 탭 하나 = 평타 한 타 / 마무리 기술 / 기억, 손 평타 최소 간격, 기억해 둔 탭 내기.
## 상태(TapCombo)는 SkillCaster.combo에 그대로.


## 제자리 탭 하나: 평타 한 타, 연계가 찼으면 tap 기술 마무리, 너무 빠르면 잠깐 기억. 반환: 마무리면 TAP.
static func tap(c: SkillCaster) -> SkillCaster.Slot:
	var atk := c.auto_attack()
	var can := atk != null and atk.can_manual(c.tap_gap())
	match c.combo.decide(c.kit.combo_hits, can, finisher_ok(c)):
		TapCombo.Action.FINISH:
			if not ComboSteps.finisher_ready(atk, c.kit.finisher_after_strike):
				c.combo.buffer(c.kit.finisher_buffer)  # 3타가 닿을 때까지 기억 (F1)
				return SkillCaster.Slot.NONE
			c.combo.on_finish()
			var locked := atk != null and atk.lock.active()
			if locked:  # 마무리도 연타 대상 쪽으로
				var to := atk.lock.target.global_position - c.player.global_position
				if to.length_squared() > 1.0:
					c.player.facing = to.normalized()
				atk.lock.release()
			if atk:  # 마무리 전진 (finisher_step_in_px, 없으면 0)
				atk.finisher_step(c.player.facing, c.enemy_source.call() if c.enemy_source.is_valid() else [], locked)
			c.finisher_bite = FinisherBite.for_hero(c.player.hero if c.player else null)  # 첫 닿음에 칼 박힘 (FinisherBite, 풀릴 때 쉭)
			var cd := c.cooldown_left(SkillCaster.Slot.TAP) if c.kit.combo_finisher_free 				else c.kit.tap.cooldown * c.kit.combo_finisher_cd_ratio  # 따로 도는 마무리는 단추 쿨타임을 그대로 둔다
			c.cast(SkillCaster.Slot.TAP, 0.0, c.kit.combo_finisher_mult, cd)
			c.finisher_bite = null
			if atk:  # 마무리 동작이 끝날 때까지 다음 1타(손·자동)가 끼어들지 않게
				atk.busy_for(recover(c))
			c.combo_count.emit(c.kit.combo_hits + 1)  # 마무리 = 4타
			return SkillCaster.Slot.TAP
		TapCombo.Action.HIT:
			atk.manual_strike(c.combo.on_hit(c.kit.combo_hits, atk.stats().chain_len), c.kit.ranged_taps)
		TapCombo.Action.BUFFERED:  # 마무리 동작 중이면 풀릴 때까지 한 번 기억 (자동 평타가 먼저 먹지 않게)
			var keep := c.kit.tap_buffer + (atk.busy_left() if atk else 0.0)
			c.combo.buffer(keep)
			if atk:
				atk.hold_auto(keep)
	return SkillCaster.Slot.NONE


## 연타 마무리를 낼 수 있는지 (쿨타임 면에서): 따로 도는 마무리면 늘, 아니면 tap 기술 쿨타임이 끝났을 때.
static func finisher_ok(c: SkillCaster) -> bool:
	return c.kit != null and c.kit.tap != null and (c.kit.combo_finisher_free or c.is_ready(SkillCaster.Slot.TAP))


## 다음 탭이 마무리인 상태 (1·2·3을 이었고 낼 수 있음) — 준비 표시도 이것만 본다 (표시가 뜨면 반드시 마무리).
static func finisher_armed(c: SkillCaster) -> bool:
	return c.kit != null and c.combo.streak >= c.kit.combo_hits and finisher_ok(c)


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
	var next := c.combo.step % maxi(d.chain_len, 1) + 1  # 다음 타 번호의 박자 (빠름·빠름·묵직)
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
	var af := AutoFinishData.get_default()
	if c.kit and (c.kit.combo_auto_counts or af.on) and not atk.last_manual:
		c.combo.on_auto_hit(c.kit.combo_hits)
		if af.on and c.combo.streak >= c.kit.combo_hits:
			c.combo.auto_left = af.wait  # 자동 3타: 닿고 나면 마무리 (auto_finish)


## 4타 자동 (AutoFinishData, 매 프레임 SkillFlow): 자동 3타가 닿았고 마무리가 준비됐고 적이 닿는 거리에 있으면
## 손 탭 넷째와 같은 마무리 (tap). 준비가 안 됐으면(쿨타임) 이번 것은 버린다 — 탭이 평타로 새지 않게. 반환: 냈으면 true.
static func auto_finish(c: SkillCaster) -> bool:
	if c.combo.auto_left <= 0.0 or c.kit == null or c.player == null or c.player.is_dead() or c.player.is_dashing():
		return false
	if not AutoFinishData.get_default().on or c.combo.streak < c.kit.combo_hits or not finisher_ok(c):
		c.combo.auto_left = 0.0
		return false
	var atk := c.auto_attack()
	if atk and (atk._release_left >= 0.0 or not ComboSteps.finisher_ready(atk, c.kit.finisher_after_strike)):
		return false  # 3타가 아직 닿지(던지는 영웅은 손을 떠나지) 않음: 기다림
	if not foe_in_reach(c):
		return false  # 허공에 터지지 않게 (기다리다 auto_left가 다하면 없음)
	c.combo.auto_left = 0.0
	return tap(c) == SkillCaster.Slot.TAP


## 마무리가 닿을 거리에 산 적이 있는지 (AutoFinishData 거리).
static func foe_in_reach(c: SkillCaster) -> bool:
	var atk := c.auto_attack()
	if atk == null or not c.enemy_source.is_valid():
		return false
	var af := AutoFinishData.get_default()
	var d := atk.stats()
	var reach := d.ranged_range * af.ranged_reach_mult if c.kit.ranged_taps else d.melee_range * af.melee_reach_mult
	var at := c.player.global_position
	for e in c.enemy_source.call():
		var en := e as Enemy
		if en and is_instance_valid(en) and en.health and not en.health.is_dead() 				and en.global_position.distance_to(at) <= reach + en.body_radius * en.size_mult:
			return true
	return false
