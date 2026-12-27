class_name SkillFlow
extends RefCounted
## SkillCaster의 흐름 (상황 반응형 단일 버튼, 영웅 공통): 버튼 누름·뗌 판정, 기술 발동(쿨타임·연타 끊기·성장 배율·조준·시전 그림·
## 강화 패 짝 메아리·진행 등록), 매 프레임 쿨타임·반격 시간·선입력. 상태(_cd·_counter_left·input·runs·combo…)와 신호는 SkillCaster에.
## skill_caster.gd에서 나눔 (400줄 규칙, 동작 같음). SkillCaster의 on_press·on_release·cast·tick이 여기로 넘긴다.


## 스킬 버튼 누름. 반환: 이 터치를 스킬 손가락으로 받았으면 true.
static func on_press(c: SkillCaster, index: int, time: float) -> bool:
	# 버튼이 우선: 아직 판정 전인 제스처 누름은 버린다.
	if c.input.is_from(SkillInput.Source.GESTURE) and c.input.state == SkillInput.State.PRESSED:
		c.input.reset()
	if c.player != null and c.player.hinder.struggle():  # 삼켜짐: 기술 단추도 두드림
		return false
	if c.player == null or c.kit == null or c.player.is_dead() or not c.input.press(index, time):
		return false
	c.knock_release.drop(c)  # 새 누름: 날며 뗀 옛 모으기는 버린다 (마지막 입력이 이긴다, 흩어짐으로 보임)
	var instant := c._instant_slot()
	if instant != SkillCaster.Slot.NONE:
		c.input.consume()
		c.cast(instant)
	return true


static func on_release(c: SkillCaster, index: int, time: float) -> SkillCaster.Slot:
	# 죽은 뒤에는 누르고 있던 입력을 떼도 발동하지 않는다 (Codex edeb579 지적).
	if c.player == null or c.player.is_dead():
		c.input.reset()
		return SkillCaster.Slot.NONE
	if c.player.hinder.struggle():  # 삼켜짐: 삼켜지기 전에 누르던 것을 떼는 것도 두드림 한 번, 모으던 것은 버린다
		c.input.reset()
		return SkillCaster.Slot.NONE
	var src := c.input.source
	var r := c.input.release(index, time)
	match r["kind"]:
		"tap":
			# 반격 시간이거나, 누른 뒤 탭 판정 전에 대시가 나갔다면 그 기술 (선입력).
			var instant := c._instant_slot()
			if instant != SkillCaster.Slot.NONE:
				c.cast(instant)
				return instant
			if src == SkillInput.Source.GESTURE and c.kit.tap_combo and c.auto_attack() != null:  # 평타가 없으면 예전대로
				return c.combo_tap()
			if c.is_ready(SkillCaster.Slot.TAP):
				c.cast(SkillCaster.Slot.TAP)
				return SkillCaster.Slot.TAP
		"charge":
			if c.player.knock.active():  # 날거나 쓰러진 동안 뗌: 기술이 막혀 모으기만 사라졌다 → 일어나는 순간 낸다 (tick)
				c.knock_release.hold(c, float(r["charge"]))
				return SkillCaster.Slot.NONE
			if c.is_ready(SkillCaster.Slot.CHARGE):
				c.cast(SkillCaster.Slot.CHARGE, float(r["charge"]))
				return SkillCaster.Slot.CHARGE
			c.scatter.burst(c)  # 쿨타임 중 뗌: 안 나감이 보이게 (12-13, 규칙 C1은 그대로)
	return SkillCaster.Slot.NONE


## 입력·날며 뗀 모으기를 버린다 (SkillCaster.cancel_input). 모으던 게 있으면 흩어짐 한 번 (quiet: 화면이 덮는 취소는 없이).
static func cancel_input(c: SkillCaster, quiet: bool) -> void:
	if not quiet and (c.is_charging_alive() or c.knock_release.pending()):
		c.scatter.burst(c)
	c.input.reset()
	c.knock_release.clear()


## 쿨타임을 걸고 기술을 발동한다. 반환: 진행 상태.
## damage_scale: 피해 배율 (탭 연타 마무리), cd: 0 이상이면 이 쿨타임.
static func cast(c: SkillCaster, slot: SkillCaster.Slot, charge: float, damage_scale: float, cd: float) -> SkillRun:
	return cast_def(c, slot, c.def_of(slot), charge, damage_scale, cd)


## 기술 d를 slot 칸 기술로 발동 (같이 싸우는 영웅의 부르기 기술도 이 길: 시전 동작·성장 단계·칼 박힘·몸 돌림이 고른 영웅과 같다).
static func cast_def(c: SkillCaster, slot: SkillCaster.Slot, d: SkillDef, charge: float, damage_scale: float, cd: float) -> SkillRun:
	var player := c.player
	if d == null or player == null or player.is_dead() or player.knock.active() or player.hinder.locked():  # 날거나 쓰러지거나 삼켜진 동안은 기술 없음
		return null
	c._cd[slot] = cd if cd >= 0.0 else d.cooldown
	var freeze_token := CastFreeze.open(GameTime.now_ms(), CastFreezeData.get_default())  # 기술 한 번 = 멈칫 한 번 (12-18)
	var basic_was := CastFreeze.suspend_basic()  # 평타에서 이어 나간 4타도 기술 규칙
	ThrowHold.clear(player)  # 기술이 평타 던지기의 몸 돌림·느려짐을 끊는다 (Codex b270cda7)
	if slot == SkillCaster.Slot.CHARGE and d.charge_scaling:  # 칸·단계 피해 배율 (비면 1)
		damage_scale *= d.charge_scaling.damage_mult(charge, d.vfx_level)
	d = TapCombo.scaled_def(d, damage_scale)
	d = SkillGrowthData.get_default().scaled_def(d)  # 성장 단계: 판정도 그림과 같은 비율로
	if slot == SkillCaster.Slot.COUNTER:
		c._counter_left = 0.0
	if slot != SkillCaster.Slot.TAP:  # 다른 기술이 연타를 끊는다 (1·2·3 뒤 해일검기 → 다음 탭이 마무리로 새던 경로)
		c.combo.on_finish()
	c.skill_started.emit(slot, d)
	var ctx := c._context()
	ctx.skill = d
	ctx.note_seen()  # 쓰는 순간 보이던 적은 떨어질 때 화면 밖이어도 맞는다 (세종)
	ctx.break_kind = BossSkillBreak.kind_of(slot, slot == SkillCaster.Slot.CHARGE and charge >= 0.999)  # 기술 무력화 종류 (4번 다 모음 = ChargeScaling.is_full)
	HeroCues.note_cast(player, d)  # 큰 기술(counter_tags "big") 쓴 시각 (신라 창 장)
	HeroThreat.note(player, d)  # 큰 기술 자리·남은 시간 (적장 비켜서기, 메인 12-10)
	if slot == SkillCaster.Slot.TAP:
		HeroCues.note_finisher(player)  # 4타 마무리 (초충도2 갑옷 사마귀)
	ctx.finisher_bite = c.finisher_bite if slot == SkillCaster.Slot.TAP else null
	if slot == SkillCaster.Slot.CHARGE:
		ctx.aim_dir = c.aim.aim_dir()
		ctx.aim_steered = c.aim.active and c.aim.steered
		ctx.aim_power = c.aim.power
		ctx.aim_reach_chosen = ctx.aim_steered
		c.last_charge = charge
		ChargePlant.stop(player, ChargePlant.plant_sec(d.charge_scaling), true)  # 놓는 순간 박힘 (12-09)
	elif slot == SkillCaster.Slot.DASH and c.dash_aim != Vector2.ZERO:  # 내닫기 뒤 자동이 뒤·옆 적 쪽으로 (DashAutoSkill.fallback)
		ctx.set_meta(&"dash_aim", c.dash_aim)  # 다른 겨눔(aim_dir, 집 소환 등)과 섞이지 않는 따로 된 칸 (검토 12-08)
	c.dash_aim = Vector2.ZERO
	if d.vfx_cast and not d.skips_cast_burst():
		Feedback.vfx_burst(d.vfx_cast, d.cast_point(ctx), player.facing, d.vfx_level)  # 세종 정음진은 겨눈 적 자리
	SkillStageFx.on_cast(c.get_tree() if c.is_inside_tree() else null, d, player.hero)  # 컷인 + 소리 층
	LookTier.cast_layer(player.hero)  # 기술 모습 성장 4단계: 소리 겹
	var echo := SynergyState.on_cast(ctx, charge) if not player.has_meta(&"ally_hero") else null  # 강화 패 짝: 이어 치기·여진 (발동 직전 상태를 본다)
	if echo:
		c.runs.add(slot, echo)
	var by_was := BossBreak.by
	BossBreak.by = player  # 무력화 몫은 기술을 쓴 영웅의 배율로 (부른 영웅이 고른 영웅의 배율을 쓰던 것, 12-24)
	var run := d.cast(ctx, charge)
	BossBreak.by = by_was
	if not player.has_meta(&"ally_hero"):
		SynergyState.after_cast(ctx, run)  # 맞힌 뒤에 나가는 짝 (울돌목의 용)
	if player.hero:  # 쓴 뒤 몸을 겨눈 쪽·가까운 적 쪽으로 (skill_face_time, 0이면 끔; 시전 방향은 이미 정해짐)
		FaceTarget.on_skill(player, ctx.aim_dir if slot == SkillCaster.Slot.CHARGE else Vector2.ZERO,
			c.enemy_source.call() if c.enemy_source.is_valid() else [], player.hero.attack)
	run.freeze_token = freeze_token
	if run.finished:
		CastFreeze.end(freeze_token, GameTime.now_ms(), CastFreezeData.get_default())
		c.skill_cast.emit(slot, run.hits if run.announce_hits < 0 else run.announce_hits)
	else:
		if run.announce_hits >= 0:
			c.skill_cast.emit(slot, run.announce_hits)
		c.runs.add(slot, run)
	CastFreeze.resume_basic(basic_was)
	return run


static func tick(c: SkillCaster, delta: float, time: float) -> void:
	var player := c.player
	c.knock_release.tick(c)  # 날다가 뗀 모으기: 일어났으면 낸다 (걷기 잠금·박힘 계산 앞에서, 같은 프레임에 반영)
	if player:
		player.stand_left = maxf(player.stand_left - delta, 0.0)
		ChargePlant.on_tick(player, c._is_charging_alive())  # 모으기 시작: 미끄러짐 없이 그 자리 (12-09)
		player.walk_locked = c._is_charging_alive() or player.stand_left > 0.0  # 모으는 동안 이동 잠금 (끌기는 조준만), 칼바람 칼질 동안 제자리
		player.press_walk_mult = ChargePlant.press_mult(c)  # 누른 첫 0.2초는 반 걸음 (12-10 C안)
	for k in c._cd.keys():
		c._cd[k] = maxf(float(c._cd[k]) - delta, 0.0)
	c._counter_left = maxf(c._counter_left - delta, 0.0)
	if player and c._counter_left <= 0.0:
		player.last_evade_big = false  # 반격 시간이 닫히면 큰 회피 표시도 끝 (사임당 매화 회복 조건)
	c.dash_auto.tick(c, delta)
	if c.kit:
		c.combo.tick(delta, c.kit.combo_window, TapChain.saves_finisher(c))
		TapChain.flush(c)
		TapChain.auto_finish(c)  # 4타 자동 (AutoFinishData)
	# 선입력: 버튼을 누른 채(탭 판정 전) 대시가 시작되거나 반격 시간이 열리면 그 기술로 (반격 우선, Codex e593772 지적).
	if c.input.is_from(SkillInput.Source.BUTTON) and c.input.state == SkillInput.State.PRESSED \
			and player and (player.is_dashing() or c.is_counter_open()):
		var instant := c._instant_slot()
		if instant != SkillCaster.Slot.NONE:
			c.input.consume()
			c.cast(instant)
	c.input.update(time)
	var by_was := BossBreak.by
	BossBreak.by = player
	c.runs.tick(delta, c.skill_cast.emit)
	BossBreak.by = by_was
