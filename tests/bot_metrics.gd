class_name BotMetrics
extends RefCounted
## 손 봇 셈 (HH_BOT, 12-22): 요청과 실제를 나눠 센다 (astra 2.7·2.11·3.3). 판마다 [bot] 한 줄 (RushAp.flush가 부름).
##  - 내닫기: 요청 / 실제 시작(Player.dash_started) / 거절, 피하기 내닫기와 그 밖 (dash_started 전체에서 뺌)
##  - 걷기: 시작 / 끝까지 빠짐(예고가 끝날 때 영웅 점이 영역 밖) / 내닫기로 바꿈, 걷기 판단 여유(slack)별 성공
##  - 회피(Player.evaded) → 반격 창 열림(SkillCaster.is_counter_open 켜지는 순간) → 반격 나감(skill_cast COUNTER)
##  - 공격 이름별: 본 예고 수(노출 분모) · 맞을 것으로 본 수 · 맞은 수·피해 — 맞음은 게임 기록(친 적·원인, BotAttr.real)으로 붙인다. 옛 짐작은 attr_same/attr_diff로 견줌만
##  - 광폭 앞/뒤 맞은 수·초 (hits_pre/hits_fz, s_pre/s_fz — 메인 12-22: 광폭 가지 판정용), 진 판의 마지막 맞음 (last_hit)
##  - 대장 기술 차례 (앞 90초): 난수 분리 시험용 [bot] seq
const SEQ_SECONDS := 90.0

static var _c := _blank()
static var _att := {}
static var _seq: PackedStringArray = []
static var _player: Player
static var _caster: SkillCaster
static var _boss: Enemy
static var _boss_t0 := -1.0
static var _boss_max := -1
static var _boss_state := -1
static var _open := false
static var _dist_sum := 0.0
static var _dist_n := 0
## 지금 틱에 예고 중이던 모든 공격 (화면 밖 포함) → 이름 — 맞음 붙이기용.
static var _live := {}
static var _ended := {}
## 적 → 마지막으로 예고한 공격 자료 (물리 틱마다 적음) — 게임 기록의 친 적에 공격 이름을 붙인다.
static var _last_att := {}
static var _frenzy := false
static var _late_on := false
static var _bot: BossSim


static func _blank() -> Dictionary:
	return {"dash_req": 0, "dash_ok": 0, "dash_rej": 0, "dash_all": 0, "walk": 0, "walk_ok": 0, "walk_fb": 0, "walk_hit": 0, "walk_fb_aim": 0, "walk_px": 0.0, "walk_want_px": 0.0,
		"evade": 0, "ctr_open": 0, "ctr_cast": 0, "hits": 0, "dmg": 0, "seen": 0, "threat": 0, "missed": 0, "panic": 0,
		"walk_nodash": 0, "attr_same": 0, "attr_diff": 0, "hits_pre": 0, "hits_fz": 0, "s_pre": 0.0, "s_fz": 0.0, "last_hit": "",
		"slack_ok": [0, 0, 0], "slack_n": [0, 0, 0]}


static func begin(bot: BossSim) -> void:
	_relook = 0
	_c = _blank()
	_att = {}
	_seq = PackedStringArray()
	_boss = null
	_boss_t0 = -1.0
	_boss_max = -1
	_boss_state = -1
	_open = false
	_dist_sum = 0.0
	_dist_n = 0
	_live = {}
	_ended = {}
	_last_att = {}
	_frenzy = false
	_bot = bot
	_late_on = false
	BotFloorLog.reset()
	BotPilsalLog.reset()
	BotGroggyLog.reset()
	_wpos = Vector2.INF
	_wtag = ""
	_player = bot.player
	_caster = bot.caster
	_player.dash_started.connect(_dash_started)
	_player.evaded.connect(_evaded)
	_player.hurt.connect(_hurt)
	_player.light_hurt.connect(_hurt)
	_caster.skill_cast.connect(_cast)


static func _dash_started(_d: Vector2) -> void:
	_c["dash_all"] += 1
	BotLift.on_dash(_caster, _live, _player.global_position)


static func _evaded() -> void:
	_c["evade"] += 1


static func _cast(slot: SkillCaster.Slot, _h: int) -> void:
	if slot == SkillCaster.Slot.COUNTER:
		_c["ctr_cast"] += 1


static func _a(name: String) -> Dictionary:
	if not _att.has(name):
		_att[name] = {"seen": 0, "threat": 0, "walk": 0, "walk_ok": 0, "dash": 0, "hit": 0, "dmg": 0}
	return _att[name]


## 매 틱 (BotDecision 맨 앞): 대장 거리, 반격 창, 대장 기술 차례, 맞음 붙이기용 예고 목록.
static func sample(list: Array, boss: Enemy, now: float) -> void:
	for a: EnemyAttack in _live.keys():  # 끝난 예고는 1초 더 둔다 (쏜 탄이 늦게 닿음)
		if a.state == EnemyAttack.State.WINDUP:
			_ended.erase(a)
		elif not _ended.has(a):
			_ended[a] = now
		elif now - float(_ended[a]) > 1.0:
			_live.erase(a)
			_ended.erase(a)
	for e: Enemy in list:
		if e.attack and e.attack.state == EnemyAttack.State.WINDUP:
			_last_att[e] = e.attack.data
			if not _ended.has(e.attack):
				_live[e.attack] = [BotEyes.name_of(e, e.attack), e]
	if _last_att.size() > 2000:
		for k: Variant in _last_att.keys():
			if not is_instance_valid(k):
				_last_att.erase(k)
	if boss:
		_frenzy = BossFrenzy.on(boss)
		_c["s_fz" if _frenzy else "s_pre"] += 1.0 / 60.0
		_boss = boss
		_late_on = boss.has_meta(&"pilsal_late_blow")
		_boss_max = boss.health.max if boss.health else -1
		if _boss_t0 < 0.0:
			_boss_t0 = now
		_dist_sum += _player.global_position.distance_to(boss.global_position)  # 참자리: 셈만
		_dist_n += 1
		var st := int(boss.attack.state) if boss.attack else -1
		if st == EnemyAttack.State.WINDUP and _boss_state != st and now - _boss_t0 <= SEQ_SECONDS:
			_seq.append("%.2f:%s" % [now - _boss_t0, BotEyes.name_of(boss, boss.attack)])
		_boss_state = st
	var o := _caster.is_counter_open()
	if o and not _open:
		_c["ctr_open"] += 1
	_open = o


static func _hurt(amount: int) -> void:
	var pos := _player.global_position
	var live: Array = []  # 옛 짐작 (견줌용, BotAttr.guess)
	for a: EnemyAttack in _live.keys():  # 풀린 열쇠를 for-in으로 돌면 엔진이 처음으로 되돌아 끝없이 돈다 (12-23 씨앗 67 멈춤)
		live.append({"name": String(_live[a][0]), "ended": not (a.state == EnemyAttack.State.WINDUP and a.windup_left() > 0.05),
			"has": a.contains(pos), "mark": _in_marks_of(_live[a][1], pos), "dist": a.aim_origin.distance_to(pos)})
	var name := real_name(_player.hit_log.final_cause if _player.hit_log else &"", _player.hit_log.src if _player.hit_log else null, pos)
	if _late_on and is_instance_valid(_boss) and not _boss.has_meta(&"pilsal_late_blow") and not name.begins_with("stage:"):  # 같은 틱의 바닥 틱은 늦은 타가 아니다 (astra 2차)  # 늦은 필살 타 (PilsalLateBlow: 표시를 지우고 바로 침 — 원인이 평소 공격으로 적힘, astra 12-23 7번)
		_late_on = false
		name = BotAttr.late_name(String(_boss.data.id) if _boss.data else "?")
	_c["attr_same" if BotAttr.same(BotAttr.guess(live), name) else "attr_diff"] += 1
	_c["hits"] += 1
	BotLift.on_hurt()
	if name.ends_with(":contact"):
		BotGuess.felt(_player.hit_log.src if _player.hit_log else null)
	_c["dmg"] += amount
	if _boss_t0 >= 0.0:
		_c["hits_fz" if _frenzy else "hits_pre"] += 1
	_c["last_hit"] = name
	if name == "stage:frenzy_ring":
		BotFloorSee.on_ring_hit()
	BotFloorLog.on_hit(_player, name, amount, _boss if is_instance_valid(_boss) else null, _frenzy, _bot != null and _bot.floor_bot.target != null)
	if _player.hit_log:
		BotHitWhy.on_hit(_player, _player.hit_log.src, String(_player.hit_log.final_cause), amount, EnemyAttack.now_sec())
		BotShadow.on_hit(_player.hit_log.src, amount)
	BotAlly.on_hit(EnemyAttack.now_sec())
	_a(name)["hit"] += 1
	_a(name)["dmg"] += amount


## 게임 기록(원인·친 적)으로 붙인 이름 (BotAttr.real). 표시에 맞았으면 방금 터진 표시(struck, 아직 hit 전)의 주인을 찾는다.
static func real_name(cause: StringName, src: Object, pos: Vector2) -> String:
	var e: Enemy = src as Enemy if is_instance_valid(src) else null
	var d: EnemyAttackData = _last_att.get(e) if e else null
	var mark_of := ""
	if cause == &"mark":
		var m := _struck_mark(pos)
		if m and is_instance_valid(m.source):
			mark_of = "%s:%s" % [String(m.source.data.id) if m.source.data else "?", BotAttr.att_name(_last_att.get(m.source))]
	return BotAttr.real(String(cause), String(e.data.id) if e and e.data else "", BotAttr.att_name(d) if d else "", d != null and d.kind == EnemyAttackData.Kind.SHOOT, mark_of)


static func _struck_mark(pos: Vector2) -> BossMark:
	var best: BossMark = null
	for e: Variant in _last_att.keys():  # 같은 이유로 열쇠 목록 사본 위에서
		if not is_instance_valid(e) or (e as Node).get_parent() == null:
			continue
		for c in (e as Node).get_parent().get_children():
			var m := c as BossMark
			if m and m.struck and m.contains(pos):
				if not m.hit:
					return m  # 방금 터져 지금 치는 표시 (hit은 치고 난 뒤에 선다)
				best = m
		break
	return best


static var _relook := 0


## 봇 12: 놓쳤다가 늦게 알아챈 예고 수.
static func relooked() -> void:
	_relook += 1


static func seen(name: String, missed := false) -> void:
	_c["seen"] += 1
	_a(name)["seen"] += 1
	if missed:
		_c["missed"] += 1


static func threat(name: String) -> void:
	_c["threat"] += 1
	_a(name)["threat"] += 1


static func dash(name: String, started: bool) -> void:
	_c["dash_req"] += 1
	_c["dash_ok" if started else "dash_rej"] += 1
	if started:
		_a(name)["dash"] += 1


static func walk_nodash() -> void:
	_c["walk_nodash"] += 1


static func panic() -> void:
	_c["panic"] += 1


static func walk_start(name: String) -> void:
	_c["walk"] += 1
	_a(name)["walk"] += 1


static func walk_fallback(aim_moved: bool) -> void:
	_c["walk_fb"] += 1
	if aim_moved:
		_c["walk_fb_aim"] += 1


## 걷는 틱마다: 앞 틱 자리에서 실제로 간 거리 / 걷는 속도로 갈 거리 (걷기 셈이 걸음을 부풀리는지, astra 2.8).
static var _wpos := Vector2.INF
static var _wtag := ""
## 걷는 틱: 앞 틱 입력의 결과(이동)를 그 틱의 상태(휘두름 느려짐·잠금·누름·묶임·없음)별로 나눠 센다. 걸을 거리 = move_speed × 실제 물리 delta (히트스톱으로 줄어든 delta 그대로).
static func walk_step(walking: bool, p: Player) -> void:
	var pos := p.global_position
	if walking and _wpos != Vector2.INF:
		var want := p.move_speed * p.get_physics_process_delta_time()
		_c["walk_px"] += pos.distance_to(_wpos)
		_c["walk_want_px"] += want
		var k := "walk_by_" + _wtag
		var cur: Array = _c.get(k, [0, 0.0, 0.0])
		_c[k] = [int(cur[0]) + 1, float(cur[1]) + pos.distance_to(_wpos), float(cur[2]) + want]
	_wpos = pos if walking else Vector2.INF
	_wtag = "locked" if p.walk_locked else ("rooted" if p.cc_guard.rooted() else ("swing" if p._swing_left > 0.0 else ("press" if p.press_walk_mult < 1.0 else "free")))


## 예고가 끝날 때 (BotEyes): 걸은 예고였으면 영웅 점이 영역 밖인지로 성공을 센다 (게임 판정 모양 그대로).
static func telegraph_end(inf: Dictionary, a: EnemyAttack, p: Vector2) -> void:
	if not bool(inf.get("walked", false)):
		return
	var out := not a.contains(p)
	var b := 0 if float(inf["slack"]) < 0.15 else (1 if float(inf["slack"]) < 0.35 else 2)
	_c["slack_n"][b] += 1
	if out and not bool(inf.get("fell_back", false)):
		_c["walk_ok"] += 1
		_c["slack_ok"][b] += 1
		_a(inf["name"])["walk_ok"] += 1
	elif not out:
		_c["walk_hit"] += 1


## [bot] 줄 (판 끝).
static func line(label: String, game_seed: int, start: String, build: String) -> String:
	if _player == null:
		return ""
	var d := _c.duplicate(true)
	d["hp_end"] = _player.health.current if is_instance_valid(_player) and _player.health else -1
	d["hp_max"] = _player.health.max if is_instance_valid(_player) and _player.health else -1
	d["boss_hp_left"] = _boss.health.current if is_instance_valid(_boss) and _boss.health else 0
	d["boss_hp_max"] = _boss_max
	d["dist_boss"] = snappedf(_dist_sum / maxi(_dist_n, 1), 0.1)
	BotAnswer.finish()
	d["pilsal"] = BotAnswer.report()
	d["floor"] = BotFloorLog.report()
	d["pilsal_cut"] = BotPilsalLog.report()
	d["groggy"] = BotGroggyLog.report(not (is_instance_valid(_boss) and _boss.health and not _boss.health.is_dead()))
	d["floor_see"] = BotFloorSee.c
	d["ring_leave"] = BotRingLeave.c
	d["pilsal_out"] = BotPilsalOut.c
	d["vine"] = BotVineTrace.c
	d["first_sight"] = BotFirstSight.c
	d["potion"] = BotHeal.c if BotHeal.on() else BotPotion.c
	d["hints"] = BotHints.c
	d["pose"] = BotPose.c
	d["cue"] = BotCue.c
	d["floor_out"] = BotFloorOut.c
	d["heal_log"] = BotHealLog.report()
	d["mood"] = BotMood.stats()
	d["thumb"] = BotThumb.c
	d["dash_habit"] = BotDashHabit.c
	d["why"] = BotHitWhy.c
	d["window"] = BotWindow.c
	d["shadow"] = BotShadow.c
	d["focus"] = BotFocus.c
	d["target"] = BotTarget.c
	d["arrow"] = BotArrow.c
	if BotSight.on():
		d["sight"] = BotSight.c
	if BotEyes.RESEE:
		d["reseen"] = BotEyes.reseen
	if BotHear.ON:
		d["hear"] = BotHear.c
	if BotFloorShown.ON:
		d["shown"] = BotFloorShown.held
	if BotRun.ON:
		d["ran"] = BotRun.c
	if BotLateBand.ON:
		d["late_band"] = BotLateBand.c
	d["lift"] = BotLift.report(_bot)
	if BotFinger.ON:
		d["finger"] = BotFinger.report()
	if BotWalkHand.ON:
		d["walk_hand"] = BotWalkHand.c
	if BotTapAir.ON:
		d["tap_air"] = BotTapAir.c
	if BotTapSense.on():
		d["tap_sense"] = BotTapSense.c
	d["ally"] = BotAlly.c
	d["two"] = BotTwoBoss.c
	d["crowd"] = BotHitWhy.crowd
	d["relook"] = _relook
	d["draw"] = BotFirstSight.draw
	d["trap"] = BotTrapLure.c
	d["debuff_out"] = BotDebuffOut.c
	d["counter_hold"] = BotCounterHold.c
	d["by_attack"] = _att
	d["seq"] = _seq
	return "[bot] %s seed %d: bot=%s parts=%s start=%s build=%s | %s" % [label, game_seed, BotHands.RAW, BotHands.parts(), start, build, JSON.stringify(d)]


## 그 적이 놓은 표시(BossMark, 이미 터진 것 포함) 안인지.
static func _in_marks_of(e: Variant, p: Vector2) -> bool:
	if not is_instance_valid(e) or (e as Node).get_parent() == null:
		return false
	for c in (e as Node).get_parent().get_children():
		if c is BossMark and (c as BossMark).source == e and (c as BossMark).contains(p):
			return true
	return false
