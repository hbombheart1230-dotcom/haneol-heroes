class_name BotDecision
extends RefCounted
## 손 봇 한 틱의 마지막 입력 (HH_BOT, 12-22 astra 2.3): game_autopilot._tick의 뒤쪽(대장·물결 갈래)을 여기로 —
## 걷기를 군기·필살 답 걷기·모으기가 덮어쓰지 않게, 이동·내닫기·반격·모으기·탭을 한 곳에서 차례대로 정한다.
## 차례: 셈(BotMetrics) → 눈(BotEyes) → 장판·장치 걸어 나가기(_extra_dodge, 예전 그대로) → 예고 피하기(걷기/내닫기/기다림)
##   → 붙기(물결 = StageSim._approach 예전 그대로, 대장 = 거리 want까지) → 내닫아 치기(켰을 때, 대장전 포함) → 반격 → 모으기 → 탭.
## 필살 답·군기 꺾기는 답을 '아는' 손만 (BotAnswer, 손 표 answer 칸; HH_AP_FLAG=1이면 군기는 늘). HH_BOT 없으면 부르지 않는다.
## 손마다 다른 것은 모두 BotHands.P (tests/bot_profile.gd)에서 읽는다: 걷기·내닫는 때·피한 뒤 기다림·겁먹은 내닫기·내닫아 치기.

const DT := 1.0 / 60.0

static var said := ""  ## 이 틱에 무엇을 왜 했나 (관문이 갈린 자리를 읽는 글, BotBlind가 켤 때만 적는다)


## 반환 true (game_autopilot는 그 틱 옛 갈래를 건너뜀).
static func tick(bot: StageSim, list: Array, wave: String, tap: Array, r: Dictionary) -> bool:
	BotHands.bind(bot)
	BotLift.begin(bot)
	var n := BotSwap.mark()
	var done := _tick(bot, list, wave, tap, r)
	BotSwap.back_to(n)
	BotSight.close()
	BotLift.finish(bot, EnemyAttack.now_sec())
	return done


static func _tick(bot: StageSim, list: Array, wave: String, tap: Array, r: Dictionary) -> bool:
	var now := EnemyAttack.now_sec()
	var p := bot.player
	var boss: Enemy = null
	var bosses: Array[Enemy] = []
	for e: Enemy in list:
		if e.data and e.data.is_boss:
			boss = e
			bosses.append(e)
	BotSight.look(bot, list, now)  # 봇 23: 이 틱에 아는 자리 (BotSight.at)
	boss = BotTwoBoss.boss_of(bosses, boss, p, now)  # 대장 둘 (적장 사냥): HH_BOT_TWO=1에서만 바꾼다
	if boss:
		bot.boss = boss
	BotMetrics.sample(list, boss, now)
	BotFloorLog.tick(bot, boss, DT)
	BotPilsalLog.tick(boss, now)
	BotGroggyLog.tick(boss, p, now)
	BotFirstSight.watch(boss, now)
	BotMood.tick(bot, now)
	BotHitWhy.wave = wave
	BotHitWhy.watch(p, list, DT)
	BotShadow.watch(p, list, now)
	var seen := BotEyes.update(bot, list, now)
	BotLateBand.watch(p, list, now)  # 줄이 친 뒤 남은 띠 (HH_BOT_LATEBAND=1)
	BotWindow.tick(p, now)
	BotTapSense.watch(bot, list, now)
	BotTapAir.watch(bot, list)
	var arrows := BotArrow.look(bot, list, seen.size(), now) if BotArrow.ON and BotHands.b("dodge") else []  # 봇 22: 다른 일을 하는 동안에도 화살은 본다
	var held := BotDebuffOut.tick(bot, boss, now) if BotHands.b("dodge") else ""  # 11판: 대장 디버프에 걸렸다
	if held == "swallow":  # 뱃속: 손을 못 쓴다 (알아챈 뒤의 두드림은 BotDebuffOut이 냄)
		p.set_move_input(Vector2.ZERO)
		BotMetrics.walk_step(false, p)
		return true
	var off := boss != null and BotAnswer.hands_off(boss, p, now)
	if boss:
		BotAnswer.still_charge(boss, bot.charge, bot, off)  # 숨죽이기: 쥐고 있던 4번도 놓는다 (손가락을 뗌) + 그 상태가 얼마나 나오나 셈
	if off:
		p.set_move_input(Vector2.ZERO)
		BotMetrics.walk_step(false, p)
		return true
	if BotAlly.pressing(now):  # 부르기 단추를 누르는 동안 엄지는 하나 (HH_BOT_ALLY=1)
		p.set_move_input(Vector2.ZERO)
		BotMetrics.walk_step(false, p)
		tap[0] -= DT
		return true
	# 9판: 굳은 필살 범위(새 모양)에서 살 곳으로 나가는 것이 먼저 — 고리·장판보다 (맞으면 가장 크다). 그 틱은 바닥 판단을 쉰다.
	var act := BotPilsalOut.tick(bot, boss, now) if BotHands.b("dodge") and not p.is_dashing() else ""
	var hz := false
	if act != "":
		BotFloorSee.keep_out = false
		BotFloorSee.moving = false
	elif BotHands.b("dodge"):
		hz = BotFloorSee.tick(bot, boss, now)  # 예고를 안 보는 손은 무대 장치·장판·광폭 고리도 안 비킨다 (astra 3차: 진짜 바닥)
	if act == "" and not hz and BotHands.b("dodge"):
		var acorn := BotVineTrace.acorn_dir(boss, p, now)  # 11판: 묵포공 도토리 떨어질 자리에서 걸어 나간다
		if acorn != Vector2.ZERO:
			p.set_move_input(acorn)
			hz = true
			BotFloorSee.moving = true
	if act == "" and not hz and not p.is_dashing():
		act = _dodge(bot, BotPilsalOut.keep(seen, boss), now)
		BotHitWhy.skip(seen, p, "봄", DT)
	elif act == "" and hz and not p.is_dashing() and BotBothEyes.ON:  # 바닥을 비키는 중에도 예고를 본다 (12-28)
		act = BotBothEyes.tick(bot, boss, BotPilsalOut.keep(seen, boss), now)
		BotHitWhy.skip(seen, p, "바닥도", DT)
		if act != "":
			hz = false
			BotFloorSee.moving = false
	else:
		BotHitWhy.skip(seen, p, "필살" if act != "" else ("바닥" if hz else "내닫음"), DT)
	if act in ["", "hold"] and not hz and BotLateBand.ON and BotHands.b("dodge") and not p.is_dashing():
		var late := BotLateBand.tick(bot, list, seen, now)
		act = late if late != "" else act
	if act == "" and not hz and BotArrow.ON and BotHands.b("dodge") and not p.is_dashing():  # 봇 22: 날아오는 화살을 보고 비킨다
		act = BotArrow.tick(bot, arrows, seen, now)
	if act == "" and not hz and BotHints.on() and BotFloorOut.tick(boss, p, now):  # 봇 14: 밟고 선 대장 바닥 디버프에서 나온다 (알게 된 뒤)
		hz = true
		BotFloorSee.moving = true
	var heal := false
	if not hz and BotHands.b("dodge") and not BotAnswer.solving:  # 탕약·항아리로 가기: 봇 13은 BotHeal, 앞 봇은 BotPotion 그대로 (12-24)
		heal = BotHeal.tick(bot, p, seen, boss, act, now) if BotHeal.on() else (act == "" and not BotFloorSee.keep_out and BotPotion.tick(bot, p, now))
	BotHealLog.tick(bot, p, boss, act, hz, heal, now)
	if heal:
		act = ""
		hz = true
		BotFloorSee.moving = true
	if act == "" and not hz and not p.is_dashing() and not bot.charge.holding() and not BotAnswer.solving and not BotAnswer.walking \
			and BotAlly.consider(bot, list, wave, now):
		p.set_move_input(Vector2.ZERO)
		BotMetrics.walk_step(false, p)
		return true
	var target: Enemy = BotTarget.pick(bot, list, boss, boss if boss else bot._nearest(BotSight.shown(bot, list)), now)  # 봇 22-사람: 누구에게 가나 (방식이 없으면 앞 봇 그대로)
	var hop := ""
	if BotDashHabit.on():  # 봇 18: 맞고 빠지기 · 치고 빠지기 (피할 일·답·고리가 먼저)
		hop = BotDashHabit.tick(bot, target, boss, seen, act, not hz and not BotAnswer.solving and not BotAnswer.walking and not BotFloorSee.keep_out, now)
		act = hop if hop != "" else act
	if BotShadow.on():  # 봇 20: 그림자 사본이 되풀이할 자리에서 비킨다 (피할 일이 먼저). 빠진 뒤 밖에서 숨 고르는 자리도 사본이 친다
		var off_spot := BotShadow.tick(bot, target, boss, seen, "" if hop == "hold" else act, not hz and not BotAnswer.solving and not BotAnswer.walking and not BotFloorSee.keep_out, now)
		act = off_spot if off_spot != "" else act
	var ans := BotAnswer.tick(boss, p, now, act == "" and not hz) if boss else null  # 답 물체·군기 (아는 손만, 피할 일이 없을 때만 움직임)
	if act == "" and not hz:
		if ans:
			target = ans
		elif boss and (BotAnswer.solving or BotFloorSee.keep_out):
			var add: Enemy = BotRingLeave.pick_add(list, boss, p.global_position) if BotRingLeave.out and not BotAnswer.solving else null
			if add:  # 7판: 외침 동안 고리 밖의 졸개는 평소대로 친다
				target = add
				bot._approach(add)
			elif not BotAnswer.solving:  # 고리가 타는 동안 띠 밖에서 기다림 (낙관·침 자리로 가는 중이면 BotAnswerMove가 움직임을 맡음)
				p.set_move_input(Vector2.ZERO)
				p.facing = (BotSight.at(boss) - p.global_position).normalized()
		elif boss and target == boss:
			_close_in(bot, boss)
		else:
			bot._approach(target)
		if target and may_dash_attack(BotAnswer.solving, BotAnswer.walking, BotFloorSee.keep_out) and not BotLift.charging():
			if BotDashHabit.on():
				BotDashHabit.approach(bot, target, now)
			elif bot.dash_attack:
				bot._dash_attack(target)
	elif act == "hold" and target:
		p.set_move_input(Vector2.ZERO)  # 마지막에 내닫을 예고를 알아챘다: 서서 계속 친다 (예전 봇과 같은 버릇, 알아챈 뒤에만)
		p.facing = (BotSight.at(target) - p.global_position).normalized()
	BotMetrics.walk_step(act == "walk", p)
	# 한 엄지 (astra 12-23 2번, 2차): 답을 풀러 실제로 걷는 동안만 (낙관·침 자리, 답 물체·군기로) 그 손가락이 이동에 쓰인다 — 반격·모으기·탭 없음,
	# 쥐고 있던 모으기는 놓는다 (danger). 자리에 닿아 서서 기다리는 동안은 평소대로 친다.
	var busy := one_thumb(boss != null, BotAnswer.walking, act, hz) or (BotDashHabit.on() and BotDashHabit.busy(now))
	var hush := BotCounterHold.hold(boss, now)  # 11판: 시마즈 '참았다가' — 박자 띠가 보이는 동안 아는 손은 손을 뗀다
	var countered := false if busy or BotLift.away(now) or not BotCounterHold.may_counter(boss, now) else SimSkilled.tick(bot.caster, BotLift.may_tap)
	if countered:
		BotLift.tapped(bot.caster)  # 반격도 톡이다
	var danger := hz or act == "walk" or busy or hush or bot._standing_danger()
	if BotBlind.FILE != "":
		said = "할일 %s 바닥 %s 회복 %s 고리밖 %s 답 %s 바쁨 %s 갈적 %s" % [act, hz, heal, BotFloorSee.keep_out, BotAnswer.walking, busy, BotEyes.name_of(target, target.attack) if target and target.attack else "-"]
	if BotHands.CHARGE_BOSS:
		bot.aim = null if not boss else (boss if BotTarget.on() and ans == null else target)  # 4번 우두머리 규칙 (SimCharge._head) — 없으면 대장에 붙은 채 4번을 안 씀
	var charging := not countered and not BotLift.away(now) and BotHands.b("charge") and bot.charge.tick(bot, BotSight.shown(bot, list), false, DT, danger)  # 쓰는 손은 늘 부른다 (모으는 중이면 위험에 놓음)
	BotLift.let_go(bot, now)
	BotSwap.real((r["_tell"] as TellLog).tick.bind(wave, list, p, charging, bot.tap_range))  # 셈은 진짜 자리로
	tap[0] -= DT
	var may := (SimHuman.may_hit(boss, now) if boss else true) and not hush
	# 반격 창이 열린 동안은 탭하지 않는다: 게임은 그때 탭을 반격으로 바꾼다 (SkillCaster._instant_slot) — 반격 끔 칸이 진짜 0이 되게, 켬 칸은 SimSkilled가 사람 지연 뒤에 냄
	var reach: Enemy = bot._nearest(list) if BotTarget.on() and ans == null else target  # 가는 길에 닿는 적도 친다
	if target and act != "walk" and not busy and BotLift.may_combo(now) and not (hz and BotFloorSee.moving) and not countered and not charging and may and tap[0] <= 0.0 and (not bot.caster.is_counter_open() or not SimSkilled.on) \
			and p.global_position.distance_to(BotSight.at(reach)) <= bot.tap_range \
			and not BotTapAir.walk_first(p.move_input != Vector2.ZERO, now) and not BotTapSense.walk_first(bot, list, seen, arrows, now):
		tap[0] = float(BotHands.P.get("tap_gap", BossSim.TAP_GAP))
		tap_like_player(bot.caster)
		BotLift.tapped(bot.caster)
		BotTapAir.tapped(now)
		BotAnswer.solve[2] += 1 if boss and BotAnswer.solving else 0
	return true


## 순수 (시험용): 내닫아 치기를 해도 되나 — 답을 푸는 중(자리 지킴)·답 물체나 군기로 걷는 중(astra 3차: 이동용 내닫기만, 공격용은 아님)·고리 밖 기다림이면 안 한다.
static func may_dash_attack(solving: bool, walking: bool, keep_out: bool) -> bool:
	return not solving and not walking and not keep_out


## 순수 (시험용): 엄지가 답 풀이 이동에 묶였나 — 대장전이고, 답을 풀러 움직이는 중이고, 피하는 중이 아닐 때.
static func one_thumb(has_boss: bool, answer_walking: bool, act: String, hazard: bool) -> bool:
	return has_boss and answer_walking and act == "" and not hazard


## 탭 하나를 사람 손가락과 같은 길로 (astra 12-23 4번, SkillFlow.on_release의 "tap" 갈래 그대로): 반격 창·내닫기 연계가 열려 있으면 그 기술, 아니면 평타 연타.
## 마구 치는 손(반격 칸 0)의 탭도 반격 창에서는 반격이 된다 — 게임 규칙. 반격 쓰는 손은 창이 열린 동안 탭하지 않으니 (위) 달라지지 않는다.
static func tap_like_player(c: SkillCaster) -> SkillCaster.Slot:
	if BotFinger.active():
		return BotFinger.tap()
	var instant := c._instant_slot()
	if instant != SkillCaster.Slot.NONE:
		if &"hand_at" in c:  # 손이 닿은 때 (SkillCaster.on_release가 적는 값 — main 22.1에는 이 칸이 없다)
			c.set(&"hand_at", EnemyAttack.now_sec())
		BotSwap.real(c.cast.bind(instant))
		return instant
	return BotSwap.real(c.combo_tap)


## 대장에 붙기 (거리 want까지 걷고, 닿으면 서서 바라봄).
static func _close_in(bot: StageSim, boss: Enemy) -> void:
	var to := BotSight.at(boss) - bot.player.global_position
	if to.length() > bot.want:
		bot.player.set_move_input(BotFloorSee.safe_dir(bot.player, to.normalized()) if BotHands.b("dodge") else to.normalized())
	else:
		bot.player.set_move_input(Vector2.ZERO)
		bot.player.facing = to.normalized()


## 알아챈 예고들 (남은 예고 짧은 차례): "walk" 걷는 중, "dash" 이 틱 내닫음, "hold" 내닫을 때를 기다림, "" 할 일 없음.
static func _dodge(bot: StageSim, seen: Array, now: float) -> String:
	BotSight.put(seen, now)  # 봇 23: 판단하는 동안은 본 값으로
	var act := _dodge_seen(bot, seen, now)
	BotSight.back()
	return act


static func _dodge_seen(bot: StageSim, seen: Array, now: float) -> String:
	var p := bot.player
	var pos := p.global_position
	var others: Array = seen.filter(func(x: Dictionary) -> bool: return not BotPose.guessing(x, now)).map(func(x: Dictionary) -> EnemyAttack: return x["a"])
	var stay := false
	for inf: Dictionary in seen:
		var a: EnemyAttack = inf["a"]
		var left := BotThumb.left_of(inf, BotRun.left(a))  # 봇 12: 남은 시간은 본 값 (손 표에 tw가 없으면 진짜 값)
		var guess := BotPose.guessing(inf, now)
		if guess:
			left = BotPose.left_of(inf, BotRun.left(a), now)  # 봇 15: 떨어질 때도 어림
		var mk := SimDodge._marks_of(bot, inf["e"])  # 함께 터지는 표시 (바닥에 보임 — 예고를 알아챘으면 봄)
		var hand := ""
		if BotWalkHand.holds(inf) and not guess:  # 걷는 손 (HH_BOT_WALKHAND): 매 틱 진짜 판정이 아니라 마지막에 본 대로
			hand = BotWalkHand.step(inf, a, pos, others, mk, now, inf["plan"] == "walk" and left <= BotWalkOut.FALLBACK_T)  # 내닫기로 바꾸기 전에는 한 번 더 본다
			if hand == "out":
				stay = stay or BotHands.b("wait_out")
				continue
			if hand == "walk" and (inf["plan"] != "walk" or left > BotWalkOut.FALLBACK_T):
				p.set_move_input(inf["wh"]["dir"])
				return "walk"
		if hand == "" and not BotEyes.believes_hit(inf, pos, now) and not SimDodge._in_marks(mk, pos):
			if inf["plan"] == "" and BotHands.f("panic") + BotMood.panic_add(now) > 0.0:  # 안 맞을 예고에 겁먹은 내닫기 (예고마다 한 번 굴림)
				inf["plan"] = "calm"
				if BotRng.f(&"panic", inf["serial"]) < BotHands.f("panic") + BotMood.panic_add(now) and BotSight.dash(p, BotEyes.aim(inf, SimDodge.escape_dir(a, pos))):
					BotMetrics.panic()
					return "dash"
			stay = stay or (BotHands.b("wait_out") and inf["plan"] in ["walk", "dashed", "now"])  # 피해 나왔다: 맞을 때까지 밖에서 (대장 쪽으로 되돌아 걷지 않음)
			continue
		if inf["plan"] in ["", "calm"]:
			BotMetrics.threat(inf["name"])
			inf["plan"] = "dash"
			if BotThumb.walks(inf) and BotEyes.floor_known(inf, now) and not p.walk_locked:  # 끝을 모르면·모으기 잠금이면 걷지 않는다
				var c := BotWalkOut.choose(a, pos, left, p.move_speed * p.press_walk_mult * BotThumb.walk_guess(inf), p.move_accel_time, true, others, mk, p._swing_left, p._swing_mult)
				inf["slack"] = c["slack"]
				if c["plan"] == "walk":
					inf["plan"] = "walk"
					inf["aim0"] = [a.aim_origin, a.aim_dir, a.target_point]  # 걷기 실패 까닭 (예고가 따라 움직였나)
					inf["walked"] = true
					BotMetrics.walk_start(inf["name"])
		if inf["plan"] == "walk":
			if left > BotWalkOut.FALLBACK_T and hand != "none":
				var w := BotWalkOut.find(a, pos, others, mk)
				if BotWalkHand.ON and bool(w["ok"]):  # 첫 걸음도 걷는 손으로
					w["dir"] = inf["wh"]["dir"] if BotWalkHand.step(inf, a, pos, others, mk, now) == "walk" else Vector2.ZERO
				if bool(w["ok"]):
					p.set_move_input(w["dir"])
					return "walk"
			inf["plan"] = "now"  # 못 나갔다: 바로 내닫기
			inf["fell_back"] = true
			BotMetrics.walk_fallback(_moved(inf, a))
		if inf["plan"] == "dash" and left > BotThumb.dash_line(inf) and BotHands.s("dash_at") == "last":
			return "hold"  # 끝 무렵 (예고 0.32초 남을 때) 내닫는 손. "notice" 손은 알아채자마자
		if bool(inf.get("no_dash", false)) and BotLift.again(inf, p, now):
			inf["no_dash"] = false
		if bool(inf.get("no_dash", false)):
			var w2 := BotWalkOut.find(a, pos, others, mk) if not guess else {"ok": true, "dir": BotEyes.aim(inf, SimDodge.escape_dir(a, pos))}  # 내닫기가 없으면 걸어서라도 (안 걷는 손도 — 셈은 walk_nodash로 따로, astra 3차)
			if BotWalkHand.ON and not guess and bool(w2["ok"]):
				w2["dir"] = inf["wh"]["dir"] if BotWalkHand.step(inf, a, pos, others, mk, now) == "walk" else Vector2.ZERO
			if bool(w2["ok"]):
				if not bool(inf.get("nd_counted", false)):
					inf["nd_counted"] = true
					BotMetrics.walk_nodash()
				p.set_move_input(w2["dir"])
				return "walk"
			continue
		if bool(BotSight.truth(BotLift.wait)):
			return "hold"  # 봇 23: 모으던 손을 떼고 다시 대는 중
		if BotThumb.fumble(inf, now):
			return "hold"  # 봇 12: 튕기기가 안 먹혔다 — 조금 뒤 다시
		var dir := SimDodge.side(a.aim_dir, pos - a.aim_origin) if a.is_shoot() else SimDodge.escape_dir(a, pos)
		if not a.is_shoot() and not (BotPose.covers(inf, pos) if BotSight.HIDE and guess else a.contains(pos)):
			dir = _mark_escape(mk, pos, dir)
		var ok := BotSight.dash(p, BotEyes.aim(inf, dir))
		BotMetrics.dash(inf["name"], ok)
		if ok:
			inf["plan"] = "dashed"
			return "dash"
		inf["no_dash"] = true
		inf["nd_at"] = now
		inf["nd_full"] = BotLift.REDASH and p.dash.can_consume()  # 칸은 있는데 못 나갔다 (날거나 쓰러짐·삼켜짐)
	return "hold" if stay else ""


## 표시 안에만 있을 때 내닫을 방향: 둥근 표시는 가운데에서 바깥, 띠는 옆으로.
static func _mark_escape(marks: Array, pos: Vector2, fallback: Vector2) -> Vector2:
	for m: BossMark in marks:
		if is_instance_valid(m) and m.contains(pos):
			if m.data.shape == BossMarkData.Shape.BAND:
				return SimDodge.side(m.dir, pos - m.global_position)  # 참자리: 바닥에 그려진 표시
			var o := pos - m.global_position  # 참자리: 바닥에 그려진 표시
			return o.normalized() if o.length_squared() > 1.0 else Vector2.RIGHT
	return fallback


## 걷기를 정한 뒤 예고가 움직였나 (겨눈 자리 20px 넘게·방향 10도 넘게·떨어질 자리 20px 넘게).
static func _moved(inf: Dictionary, a: EnemyAttack) -> bool:
	var z: Array = inf.get("aim0", [])
	if z.is_empty():
		return false
	return a.aim_origin.distance_to(z[0]) > 20.0 or absf((z[1] as Vector2).angle_to(a.aim_dir)) > deg_to_rad(10.0) or a.target_point.distance_to(z[2]) > 20.0
