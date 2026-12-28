class_name BotHands
extends RefCounted
## 손 봇 설정 (HH_BOT, 12-22 docs/design/player_panel.md · astra 검토): HH_BOT이 없으면 꺼짐 = 예전 봇 그대로 (game_autopilot 옛 길).
## HH_BOT=mash|sloppy|human|good|machine|dashfirst — 손의 값은 모두 tests/bot_profile.gd (BotProfile.HANDS) 한 곳에서 온다.
## 한 칸만 바꿔 보는 실험용 덮어쓰기 (없으면 표 값): HH_BOT_WALK=0|1, HH_BOT_COUNTER=0|1 (확률 0/1), HH_BOT_DASHATK=off|full|spam (0=off, 1=full),
##   HH_BOT_DASHAT=last|notice (내닫는 때), HH_BOT_ANS_REACT=reader (답 풀이의 알아챔·때·방향 오차와 창을 알아보는 시간을 읽는 손 값으로 — 갈로한 올가미 시험),
##   HH_BOT_RING=old (7판의 고리 비키기를 끄고 예전 flee_dir로),
##   HH_BOT_ANSWER=always|after_fail|rare|never, HH_BOT_CARDS=first|damage|random, HH_BOT_PAD=1 (봇 주사위만 더 굴림 — 난수 분리 시험).
## 덮어쓴 칸은 [bot] 줄 parts의 over= 에 적힌다 (표 그대로인 판과 섞이지 않게).

## 봇 13 (12-24): HH_BOT=v13<손> (v13human, v13persona7) = 그 손 그대로 + 회복 챙기기(BotHeal)만 다름. RAW = 적은 이름, NAME = 손 이름.
## HH_BOT_LIST=persona0.persona1… (점으로): 씨앗 조각마다 (HH_AP_SEED_BASE = 11 + 7k) 넷씩 한 사람 — 한 런에 여럿, 그래도 한 프로세스에 한 판.
static var RAW: String = _raw()
## 봇 14 = v14<손>: 봇 13 + 안내가 보이나·겪은 수에 따라 아는 것이 달라짐 (BotHints).
## 봇 15 = v15<손>: 봇 14 + 안 보이는 바닥 예고는 몸짓으로 (BotPose).
## 봇 16 = v16<손>: 봇 15 + 대장·적 쪽으로 내닫아 치기는 제가 서는 거리보다 멀 때만 (dash_window). 앞 봇은 130~320px이면 내달아, 280px에 서는
## 세종이 내닫기를 차는 대로 다 써 피할 몫이 없었다 (원정 46/108 → 84/108, 12-25). 서는 거리가 130px 아래인 순신·광개토는 봇 15와 같다.
## 봇 17 = v17<손>: 봇 16 + 패를 사람마다 다른 취향으로 고름 (BotCardTaste: 모으던 기술 채우기·넓게/많이·속도·생존). 이름 붙은 손의 점수도 줄(row)로.
## 봇 18 = v18<손>: 봇 17 + 내닫기 버릇 (BotDashHabit: 남기는 칸·빈칸 누르기, 빠지기·먼 데서 들어가기, 맞고 빠지기). 패·눈·피하기는 봇 17과 같은 주사위.
## 봇 20 = v20<손>: 봇 18 + 그림자 사본을 몇 번 맞아 보고 배워 내닫고 비킴 (BotShadow). 사본이 없는 전장은 봇 18과 똑같다. (19는 넣지 않은 시험 판)
## 봇 22 = v22<손>: 봇 20 + BotVersion.AT_22 (화살 비키기 · 여덟 중 둘은 무리 먼저 · 대장 둘). 대장이 하나인 전장에서 대장 둘은 아무것도 안 바꾼다.
## 봇 22.1 = v221<손>: 봇 22 + 늦게 뜬 바닥을 치기까지 잊지 않음 (BotFloorShown). 바닥이 처음부터 보이는 보통 판은 봇 22와 똑같다.
## 봇 23 = v23<손>: 봇 22.1 + 손과 눈 바로잡기 여덟 (BotVersion.AT_23: BotLift 셋 · BotSight 둘 · BotHear · 자세 새로 알아챔 · BotWalkHand).
## 봇 24 = v24<손>: 봇 23 + 사람보다 빠르던 손 둘 (BotPace).
## 봇 25 = v25<손>: 봇 24 + 손 버릇도 사람마다, 스물네 사람 (BotPeople).
static var V25: bool = RAW.begins_with("v25")
static var V24: bool = RAW.begins_with("v24") or V25
static var V23: bool = RAW.begins_with("v23") or V24
static var V221: bool = RAW.begins_with("v221") or V23
static var V22: bool = RAW.begins_with("v22") or V23
static var V20: bool = RAW.begins_with("v20") or V22
static var V18: bool = RAW.begins_with("v18") or V20
static var V17: bool = RAW.begins_with("v17") or V18
static var V16: bool = RAW.begins_with("v16") or V17
static var V15: bool = RAW.begins_with("v15") or V16
static var V14: bool = RAW.begins_with("v14") or V15
static var V13: bool = RAW.begins_with("v13") or V14
static var NAME: String = base_of(RAW)
static var ON: bool = NAME != "" and NAME != "plain"
static var PAD: bool = OS.get_environment("HH_BOT_PAD") == "1"
## 4번을 대장에게도 (12-22 고침): 봇 aim을 대장으로 두어 SimCharge의 우두머리 규칙(칼끝 안이면 다 모음)이 돈다. HH_BOT_CHARGE_BOSS=0이면 예전(aim 없음 → 붙어 있으면 안 씀).
static var CHARGE_BOSS: bool = OS.get_environment("HH_BOT_CHARGE_BOSS") != "0"
static var OVER: PackedStringArray = []
## 답 풀이 반응을 읽는 손(사람 손 반응 + 글 1초)으로 (HH_BOT_ANS_REACT=reader, 한 칸 실험).
static var ANS_READER: bool = OS.get_environment("HH_BOT_ANS_REACT") == "reader"
## 이 판의 손 값 (BotProfile.of + 덮어쓰기).
static var P: Dictionary = _load()

static var _bound := 0


## 순수: 판 번호를 뗀 손 이름.
static func base_of(raw: String) -> String:
	return raw.trim_prefix("v13").trim_prefix("v14").trim_prefix("v15").trim_prefix("v16").trim_prefix("v17").trim_prefix("v18").trim_prefix("v20").trim_prefix("v221").trim_prefix("v22").trim_prefix("v23").trim_prefix("v24").trim_prefix("v25")


static func _raw() -> String:
	var list := OS.get_environment("HH_BOT_LIST")
	if list != "":
		OS.set_environment("HH_BOT", hand_of(list, int(OS.get_environment("HH_AP_SEED_BASE")), maxi(int(OS.get_environment("HH_BOT_PER")), 1) if OS.get_environment("HH_BOT_PER") != "" else 4))
	return OS.get_environment("HH_BOT")


## 순수: 이 씨앗을 맡은 사람 (per개씩, HH_BOT_PER 기본 넷). 목록 밖이면 빈 이름 (allowed가 거절). 목록이 <판 번호>panel이면 기준 여덟 (BotPersona.PANEL), v25panel이면 스물넷 (BotPeople.ALL).
static func hand_of(list: String, base: int, per: int = 4) -> String:
	var a := list.split(".", false)
	if list.ends_with("panel"):
		var who: Array[int] = BotPeople.ALL if list == "v25panel" else BotPersona.PANEL
		a = PackedStringArray(who.map(func(i: int) -> String: return "%spersona%d" % [list.trim_suffix("panel"), i]))
	@warning_ignore("integer_division")
	var k := (base - 11) / (7 * per)
	return a[k] if base >= 11 and k < a.size() else ""


static func _load() -> Dictionary:
	if ON and not BotProfile.has(NAME):
		push_error("[bot] HH_BOT=%s: 손 표에 없는 이름 (human 값으로 돈다 — 이 판은 표에 쓰지 말 것)" % NAME)
		OVER.append("UNKNOWN-HAND")
	var p := BotProfile.of(NAME)
	if V13:
		for k: String in BotHeal.AXES:
			p[k] = snappedf(BotPersona.axis_of(BotPersona.index_of(NAME), k, BotHeal.AXES[k]), 0.001)
	if V14:
		for k: String in BotHints.AXES:
			p[k] = snappedf(BotPersona.axis_of(BotPersona.index_of(NAME), k, BotHints.AXES[k]), 0.001)
	if V15:
		for k: String in BotPose.AXES:
			p[k] = snappedf(BotPersona.axis_of(BotPersona.index_of(NAME), k, BotPose.AXES[k]), 0.001)
		var hears := not BotPeople.has(BotPersona.index_of(NAME), BotPeople.DEAF) if BotPeople.ON else BotCue.ears(BotPersona.index_of(NAME))
		p["ear"] = 1.0 if hears else 0.0
	if V17 and BotPersona.index_of(NAME) >= 0:
		p.merge(BotCardTaste.sample(BotPersona.index_of(NAME)), true)
		p["cards"] = "taste"
	if V18:
		for k: String in BotDashHabit.AXES:
			p[k] = snappedf(BotPersona.axis_of(BotPersona.index_of(NAME), k, BotDashHabit.AXES[k]), 0.001)
		if OS.get_environment("HH_BOT_DASH") != "":
			OVER.append("dash=" + OS.get_environment("HH_BOT_DASH"))
	if V20:
		for k: String in BotShadow.AXES:
			p[k] = snappedf(BotPersona.axis_of(BotPersona.index_of(NAME), k, BotShadow.AXES[k]), 0.001)
	BotAlly.add_axes(p, BotPersona.index_of(NAME))
	if BotAlly.MODE != "":
		OVER.append("ally=" + BotAlly.MODE)
	BotTwoBoss.add_axes(p, BotPersona.index_of(NAME))
	BotWalkHand.add_axes(p, BotPersona.index_of(NAME))
	for k: String in BotVersion.AT_22.keys() + BotVersion.AT_221.keys() + BotVersion.AT_23.keys() + BotVersion.AT_24.keys() + BotVersion.AT_25.keys() + ["HH_BOT_GAP", "HH_BOT_TAPSENSE"]:
		if OS.get_environment(k) != "":  # 적은 것만 (봇 22가 스스로 켠 것은 판 번호로 안다)
			OVER.append("%s=%s" % [k.trim_prefix("HH_BOT_").to_lower(), OS.get_environment(k)])
	if BotReactCut.X != 1.0:  # 반응만 줄인 갈래 (37절)
		BotReactCut.cut(p, BotReactCut.X)
		OVER.append("reactx=%.2f" % BotReactCut.X)
	var w := OS.get_environment("HH_BOT_WALK")
	if w != "":
		p["walk"] = w == "1"
		OVER.append("walk=" + w)
	if OS.get_environment("HH_AP_FLAG") == "1":
		OVER.append("flag=1")
	var c := OS.get_environment("HH_BOT_COUNTER")
	if c != "":
		p["counter"] = 1.0 if c == "1" else 0.0
		OVER.append("counter=" + c)
	var d := OS.get_environment("HH_BOT_DASHATK")
	if d != "":
		p["dash_atk"] = {"0": "off", "1": "full"}.get(d, d)
		OVER.append("dash_atk=" + d)
	var t := OS.get_environment("HH_BOT_DASHAT")
	if t != "":
		p["dash_at"] = t
		OVER.append("dash_at=" + t)
	if ANS_READER:
		OVER.append("ans_react=reader")
	if BotFocus.ON:
		OVER.append("focus=%.2f%s" % [BotFocus.TOP, "" if BotFocus.ONE else "each"])
	if BotHints.MEM != BotHints.PRIOR:
		OVER.append("mem=%d" % BotHints.MEM)
	if BotPose.ZERO:
		OVER.append("pose0")
	if BotHints.FULL:
		OVER.append("guide=full")
	if BotRingLeave.OLD:
		OVER.append("ring=old")
	var a := OS.get_environment("HH_BOT_ANSWER")
	if a != "":
		p["answer"] = a
		OVER.append("answer=" + a)
	var k := OS.get_environment("HH_BOT_CARDS")
	if k != "":
		p["cards"] = k
		OVER.append("cards=" + k)
	return p


static func f(key: String) -> float:
	return float(P[key])


static func b(key: String) -> bool:
	return bool(P[key])


static func s(key: String) -> String:
	return String(P[key])


## 재기 도구(tools/sim/)는 손을 적어야 돈다 (12-24): 이름이 없거나 틀리면 옛 봇·human 값으로 조용히 돌아, 같은 묵포도 보통이 11/12와 3/12로 갈렸다.
## 옛 봇을 일부러 볼 때만 HH_BOT=plain. 영상·끊김 도구(tools/sim/ 밖)는 그대로 둔다. 안 되면 실패로 끝낸다.
static func allowed(tree: SceneTree) -> bool:
	var where := String((tree.get_script() as Script).resource_path)
	if not refuses(RAW, where):
		return true
	push_error("[bot] HH_BOT=%s: 재기에는 손 이름이 있어야 한다 (정본 = v16persona0~23의 기준 여덟: HH_BOT_LIST=v16panel, 옛 봇은 plain)" % RAW)
	print("[bot] REFUSED HH_BOT=%s" % RAW)
	tree.quit(1)
	return false


## 순수: 이 이름·이 도구면 돌리지 않는가.
static func refuses(raw: String, where: String) -> bool:
	return where.begins_with("res://tools/sim/") and raw != "plain" and not BotProfile.has(base_of(raw))


## 순수: 내닫아 칠 거리 [가까운 끝, 먼 끝] (px). base = 봇의 바탕 창, want = 그 영웅이 서는 거리. 창의 폭은 그대로 뒤로 옮긴다.
static func dash_window(v16: bool, base: Vector2, want: float) -> Vector2:
	return base + Vector2.ONE * maxf(want - base.x, 0.0) if v16 else base


## 판마다 한 번 (봇 인스턴스가 바뀌면): 판 상태를 비운다.
static func bind(bot: BossSim) -> bool:
	var id := bot.get_instance_id()
	if id == _bound:
		return false
	_bound = id
	bot.dash_attack = s("dash_atk") != "off"
	bot.dash_spam = s("dash_atk") == "spam"
	bot.dash_attack_range = dash_window(V16, bot.dash_attack_range, bot.want)
	SimSkilled.on = f("counter") > 0.0
	SimSkilled.prob = f("counter")
	SimSkilled.delay = P["counter_delay"]
	SimSkilled.reset()
	BotEyes.reset()
	BotFloorShown.held = 0
	BotSight.reset()
	BotHear.reset()
	BotWalkHand.reset()
	BotAnswer.reset()
	BotFloorSee.reset()
	BotBothEyes.reset()
	BotRun.reset()
	BotLateBand.reset()
	BotFirstSight.reset()
	BotPotion.reset()
	BotHeal.reset()
	BotHealLog.reset()
	BotHints.reset()
	BotPose.reset()
	BotCue.reset()
	BotFloorOut.reset()
	BotDebuffOut.reset()
	BotCounterHold.reset()
	BotThumb.reset()
	BotLift.reset()
	BotTapSense.reset()
	BotGuess.reset()
	BotTapAir.reset()
	BotDashHabit.reset()
	BotShadow.reset()
	BotFocus.reset()
	BotTarget.reset()
	BotArrow.reset()
	BotAlly.reset()
	BotTwoBoss.reset()
	BotHitWhy.reset()
	BotWindow.reset()
	BotMood.reset(EnemyAttack.now_sec())
	BotMetrics.begin(bot)
	return true


## [bot] 줄의 켠 부분 (손 값 전부 — 표가 바뀌면 줄에서 보인다).
static func parts() -> String:
	var a := PackedStringArray()
	for k: String in ["dodge", "react", "miss", "crowd", "offscreen", "edge_err", "aim_err", "walk", "dash_at", "wait_out", "panic", "dash_atk",
			"counter", "counter_delay", "charge", "answer", "cards"]:
		a.append("%s=%s" % [k, str(P[k]).replace(" ", "")])
	for k: String in ["g", "s", "react_tail", "tw", "tjit", "flick_fail", "walk_p", "walk_err", "first", "ordinary", "read_p", "mood_t", "potion_low", "fatigue", "tap_gap", "heal_at", "heal_eye", "learn", "hesitate", "pose_react", "pose_learn"]:
		if P.has(k):
			a.append("%s=%s" % [k, str(P[k]).replace(" ", "")])
	for k: String in BotCardTaste.AXES:
		if P.has(k):
			a.append("%s=%s" % [k, str(P[k])])
	for k: String in BotDashHabit.AXES:
		if P.has(k):
			a.append("%s=%s" % [k, str(P[k])])
	for k: String in BotShadow.AXES:
		if P.has(k):
			a.append("%s=%s" % [k, str(P[k])])
	for k: String in BotAlly.AXES.keys() + BotTwoBoss.AXES.keys() + BotWalkHand.AXES.keys():
		if P.has(k):
			a.append("%s=%s" % [k, str(P[k])])
	a.append("charge-boss" if CHARGE_BOSS else "nocharge-boss")
	a.append("ver=%d" % ((25 if V25 else 24 if V24 else 23 if V23 else 221 if V221 else 22 if V22 else 20 if V20 else 18 if V18 else 17 if V17 else 16 if V16 else 15 if V15 else 14 if V14 else 13 if V13 else (12 if BotPersona.index_of(NAME) >= 0 else 11)) + (100 if BotFloorSee.ON else 0)))
	a.append("over=%s" % ("/".join(OVER) if not OVER.is_empty() else "none"))
	if PAD:
		a.append("pad")
	return "+".join(a)
