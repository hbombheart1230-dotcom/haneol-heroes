class_name BotEyes
extends RefCounted
## 손 봇의 눈 (HH_BOT, 12-22): SimHuman과 같은 규칙을 봇 난수(BotRng)로 — 게임 난수를 안 건드린다.
##  - 화면 밖 예고는 못 본다 (처음 화면에 보인 순간이 '본 때').
##  - 본 때 + 반응 지연(손 표 react) = 알아챈 때. 놓침(손 표 miss + crowd)이면 그 예고는 끝까지 못 본 것. 그 전엔 아무 행동도 바꾸지 않는다 (astra 2.5: 미인지 정지 없앰).
##  - 바닥 예고가 없으면 영역 끝을 ±EDGE_ERR 틀리게 짐작 (SimHuman 5번과 같은 규칙). 바닥이 늦게 뜨면 뜬 뒤 반응 지연만큼 지나야 앎.
##  - 꺾임(지옥 방향 틀기) 다시 반응은 아직 없음 — 보통 판엔 없음 (열린 문제).
## 예고 하나 = 일련번호 [적 등장 차례 ai_seed, 그 적의 예고 차례] — 봇 난수 열쇠.

## EnemyAttack → 정보 사전 {e, serial, name, seen, notice, delay, edge, plan, ...}
static var _info := {}
## ai_seed → 그 적이 본 예고 수
static var _count := {}


## 봇 23 조각 (HH_BOT_RESEE=1): 한 틱 안에 다른 예고로 바뀐 공격(받아치기 자세 HitCounter)은 새로 본 것으로 친다.
## 앞 봇은 예고가 끊긴 틈을 못 봐, 자세를 알아챈 것으로 반격까지 곧장 알았다 (사람보다 빠름).
static var RESEE: bool = BotVersion.ask("HH_BOT_RESEE") == "1"
static var reseen := 0  ## 새로 알아챈 수 ([bot] 줄)


static func reset() -> void:
	_info.clear()
	_count.clear()
	reseen = 0


static func name_of(e: Enemy, a: EnemyAttack) -> String:
	return "%s:%s" % [String(e.data.id) if e.data else "?", BotAttr.att_name(a.data)]  # 이름 없는 공격도 안정된 이름 (BotAttr)


## 한 틱: 새로 보인 예고를 적고, 끝난 예고는 지운다 (지우기 전에 걷기 결과를 센다). 반환 = 알아챈 예고들의 정보 (남은 예고 짧은 차례).
static func update(sim: BossSim, list: Array, now: float) -> Array:
	var p := sim.player.global_position
	BotRun.begin()
	for a: EnemyAttack in _info.keys():
		var inf: Dictionary = _info[a]
		if BotRun.keep(inf["e"], a, inf, sim.player, now):
			continue  # 달려오는 돌진: 몸이 닿을 때까지 그대로 본다 (12-28)
		if a.state != EnemyAttack.State.WINDUP or not is_instance_valid(inf["e"]):
			BotMetrics.telegraph_end(inf, a, p)
			BotHitWhy.ended(inf, p, now)
			BotWindow.ended(inf, now)
			_info.erase(a)
		elif RESEE and swapped(inf, a):
			reseen += 1
			_info.erase(a)  # 자세는 치지 않고 거뒀다: 걷기 성공·맞은 까닭에 안 센다
	BotHear.tick(list, now)
	var out: Array = []
	for e: Enemy in list:
		var a: EnemyAttack = e.attack
		if a == null or (a.state != EnemyAttack.State.WINDUP and not BotRun.on(a)):
			continue
		if not _info.has(a):
			if not BotHands.b("dodge"):
				continue  # 예고를 안 보는 손 (mash)
			if not BotHands.b("offscreen") and not SimHuman.visible(sim, e):
				continue
			var n := int(_count.get(e.ai_seed, 0))
			_count[e.ai_seed] = n + 1
			var serial := [e.ai_seed, n]
			var d := BotRng.range_f(&"react", serial, float(BotHands.P["react"][0]), float(BotHands.P["react"][1]))
			if BotHands.P.has("react_tail"):  # 봇 12: 느린 꼬리 (엑스가우스) · 컨디션·피로·맞은 직후
				d = (d - float(BotHands.P["react_tail"]) * log(maxf(1.0 - BotRng.f(&"rtail", serial), 0.001))) * BotMood.react_mult(now)
			if BotHands.PAD:  # 난수 분리 시험: 봇 주사위만 더 굴림 (값은 안 씀)
				for k in 5:
					BotRng.f(&"pad", serial + [k])
			_info[a] = {"e": e, "serial": serial, "name": name_of(e, a), "wserial": a.windup_serial, "seen": now, "notice": now + d, "delay": d,
				"edge": BotRng.range_f(&"edge", serial, 1.0 - BotHands.f("edge_err"), 1.0 + BotHands.f("edge_err")), "plan": "", "slack": -INF,
				"missed": BotRng.f(&"miss", serial) < minf(miss_chance(BotHands.f("miss"), BotHands.f("crowd"), _visible_tells(sim, list)) * BotMood.miss_mult(now), maxf(BotProfile.MISS_CAP, BotHands.f("miss")))}
			_info[a]["notice"] = now + BotPose.meet(e, a, _info[a], d, _visible_tells(sim, list))  # 봇 15: 바닥이 안 보이면 몸짓으로 늦게 (늦게 뜬 바닥은 원래 반응 delay로)
			if (BotFirstSight.wrong(_info[a]["name"], serial, BotHints.prior(e, a.data)) if BotFirstSight.named(e, a.data) else BotFirstSight.wrong_ordinary(e, _info[a]["name"], serial, BotHints.prior(e, a.data))):  # 11판: 대장의 처음 보는 수는 잘못 짚기 쉽다
				_info[a]["missed"] = true
				_info[a]["misread"] = true
			_info[a]["notice"] += BotFocus.meet(_info[a], a, p, sim.player.dash_distance, now)  # 봇 22-사람: 앞 판단이 안 끝났으면 밀린다
			BotMetrics.seen(_info[a]["name"], bool(_info[a]["missed"]))
		var inf: Dictionary = _info[a]
		BotFloorShown.tick(inf, a, now)
		BotSight.note(sim, e, a, inf, now)
		var blind := bool(inf["missed"])
		_relook(inf, now)
		if blind and not bool(inf["missed"]):
			inf["notice"] += BotFocus.meet(inf, a, p, sim.player.dash_distance, now)
		BotCue.tick(e, a, inf, now)  # 봇 15: 소리·번쩍을 먼저 알아챘으면 그때로
		if now >= float(inf["notice"]) and not bool(inf["missed"]):
			inf["a"] = a
			out.append(inf)
	if BotSight.HIDE:
		BotSight.sort(out, now)
		return out
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return BotRun.left(x["a"]) < BotRun.left(y["a"]))
	return out


## 순수: 본 예고가 끊김 없이 다른 예고로 바뀌었나.
static func swapped(inf: Dictionary, a: EnemyAttack) -> bool:
	return int(inf.get("wserial", a.windup_serial)) != a.windup_serial


## 봇 12: 놓친 예고를 relook초마다 다시 본다 (잘못 짚은 수는 아님) — 늦게라도 알아채는 사람.
static func _relook(inf: Dictionary, now: float) -> void:
	var gap := float(BotHands.P.get("relook", 0.0))
	if gap <= 0.0 or not bool(inf["missed"]) or bool(inf.get("misread", false)):
		return
	var k := int(inf.get("look_k", 1))
	if now < float(inf["seen"]) + gap * k:
		return
	inf["look_k"] = k + 1
	if BotRng.f(&"relook", (inf["serial"] as Array) + [k]) >= BotHands.f("miss") + BotHands.f("crowd"):
		inf["missed"] = false
		inf["late"] = true
		inf["notice"] = now + float(inf["delay"])
		BotMetrics.relooked()


## 놓칠 확률 (순수): 바탕 + 함께 보이는 예고 하나마다 crowd, 최대 BotProfile.MISS_CAP (바탕이 1이면 늘 놓침).
static func miss_chance(base: float, crowd: float, visible_tells: int) -> float:
	return base if base >= 1.0 else minf(base + crowd * maxi(visible_tells - 1, 0), BotProfile.MISS_CAP)


static func _visible_tells(sim: BossSim, list: Array) -> int:
	var n := 0
	for o: Enemy in list:
		if o.attack and o.attack.state == EnemyAttack.State.WINDUP and SimHuman.visible(sim, o):
			n += 1
	return n


## 사람이 보기에 맞을지: 쏘기 = 겨눈 줄 띠 (SimDodge.sees), 바닥을 알면 실제 영역, 모르면 짐작한 끝.
static func believes_hit(inf: Dictionary, p: Vector2, now: float) -> bool:
	var a: EnemyAttack = inf["a"]
	if a.is_shoot() or floor_known(inf, now):
		return a.contains(p) if BotRun.on(a) else SimDodge.sees(a, p)
	if BotPose.guessing(inf, now):
		var guess := BotPose.covers(inf, p)
		BotPose.tally(inf, guess, p)
		return guess
	var c := a.target_point if a.data.kind == EnemyAttackData.Kind.SLAM else a.aim_origin
	var off := p - c
	if off.length_squared() < 1.0:
		return true
	return off.length() <= SimHuman.edge(a, c, off.normalized()) * float(inf["edge"])


## 바닥을 아는가 (SimHuman.floor_known과 같은 규칙, 반응 지연은 이 손 값).
static func floor_known(inf: Dictionary, now: float) -> bool:
	var a: EnemyAttack = inf["a"]
	if BotHands.f("edge_err") <= 0.0:
		return true  # 끝을 틀리지 않는 손 (기계)
	if BotPose.on() and not inf.has("pose"):
		return true  # 봇 15: 어림할 것이 아니다 = 바닥이 보인다 (눈보라 속·남기는 규칙까지)
	var ts := TellShowData.get_default()
	if TellShowData.middle_told(a):
		return true  # 양옆 띠·둘레 원이 깔린 공격은 가운데도 처음부터 보인다
	match ts.mode_for(a.tell_level):
		TellShowData.Mode.NONE:
			return ts.keeps_floor(a.data)
		TellShowData.Mode.LATE:
			return ts.keeps_floor(a.data) or ts.late_window - BotRun.told(a) >= float(inf["delay"]) or BotFloorShown.known(inf, a, now)
	return true


## 내닫기 방향 + 오차 (예고마다 하나).
static func aim(inf: Dictionary, dir: Vector2) -> Vector2:
	if BotPose.guessing(inf, EnemyAttack.now_sec()):
		dir = dir.rotated(float(inf["pose"]["turn"]))  # 어림한 방향을 기준으로 피한다
	return dir.rotated(deg_to_rad(BotRng.range_f(&"aim", inf["serial"], -BotHands.f("aim_err"), BotHands.f("aim_err"))))
