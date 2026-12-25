class_name BotWorldLog
extends RefCounted
## 전장 물건을 쓸 틈이 얼마나 있나 세기 (12-26, HH_BOT_WORLD=1): 봇 23 후보(화약통·풀숲·돌·물결 정예에게 칼바람)를 만들기 전에 몫부터 본다.
## 읽기만 한다 — 움직임도 난수도 안 바꾼다. [bot] 줄 world:
##  s 싸운 초 [물결, 대장] · rep 장치가 스스로 센 것의 판 합 (터진 통, 통에 맞은 적·영웅, 풀숲에 숨음·기습·덤 피해, 돌이 막은 탄 …)
##  keg [칠 만한 틈 수, 그 초, 붙은 통 둘레에 든 수, 그때 맞은 수, 둘레에서 걸어 나온 수] — 틈 = 화면 안의 안 붙은 통 둘레에 적이 KEG_FOES 넘게 모이고 영웅이 KEG_NEAR 안
##  grass [물결에서 풀 안에 있던 초, 풀이 GRASS_NEAR 안이던 초, 대장전에서 풀 안 초]
##  stone [화살에 맞은 수, 그 피해, 그때 쏜 이와 사이에 세울 수 있는 돌이 STONE_NEAR 안이던 수, 그 피해]
##  storm [물결의 정예가 칼끝 안인데 4번이 차 있던 초, 그런 틈 수, 물결에서 4번 쓴 수, 그때 정예가 칼끝 안이던 수] (제자리 4번인 순신만)

const DT := 1.0 / 60.0
const KEG_FOES := 4
const KEG_NEAR := 450.0  ## 두세 걸음이나 내닫기 한 번 [짐작]
const GRASS_NEAR := 400.0  ## [짐작]
const STONE_NEAR := 150.0  ## 숨을 자리까지 한 번에 갈 거리 [짐작]
const GAP := 1.0  ## 끊긴 지 이만큼 지나야 새 틈으로 센다

static var ON: bool = OS.get_environment("HH_BOT_WORLD") == "1"
static var c := {}
static var _rep := {}
static var _last := {}
static var _in_lit := false
static var _lit_hits := 0
static var _casts := 0
static var _bot: StageSim


static func reset(bot: StageSim) -> void:
	c = {"s": [0.0, 0.0], "keg": [0, 0.0, 0, 0, 0], "grass": [0.0, 0.0, 0.0], "stone": [0, 0, 0, 0], "storm": [0.0, 0, 0, 0]}
	_rep = {}
	_last = {}
	_in_lit = false
	_lit_hits = 0
	_casts = 0
	_bot = bot


static func tick(bot: StageSim, list: Array, boss: Enemy, now: float) -> void:
	if not ON or c.is_empty() or not is_instance_valid(bot.player):
		return
	c["s"][1 if boss else 0] += DT
	if is_instance_valid(bot.hazards):
		for h in bot.hazards.get_children():
			if h.has_method(&"report"):
				_rep[h.get_instance_id()] = h.call(&"report")
			if h is PowderKegs:
				_keg(h as PowderKegs, bot.player, list, now)
			elif h is GrassHide:
				_grass(h as GrassHide, bot.player.global_position, boss != null)
	if boss == null:
		_storm(bot, list, now)
	_casts = bot.charge.casts


## 순수: 이 자리 둘레에 모인 산 적 수.
static func around(at: Vector2, foes: PackedVector2Array, r: float) -> int:
	var n := 0
	for p in foes:
		n += 1 if p.distance_to(at) <= r else 0
	return n


## 순수: 돌 뒤에 설 자리 — 쏜 이 from의 줄에서 돌 at(반지름 r) 너머 몸 하나 떨어진 곳.
static func behind(from: Vector2, at: Vector2, r: float, body: float) -> Vector2:
	return at + (at - from).normalized() * (r + body)


static func _chance(key: String, now: float) -> bool:
	var fresh := now - float(_last.get(key, -INF)) > GAP
	_last[key] = now
	return fresh


static func _keg(k: PowderKegs, p: Player, list: Array, now: float) -> void:
	var x: Array = c["keg"]
	var foes := PackedVector2Array()
	for e: Enemy in list:
		foes.append(e.global_position)
	var view := BotHeal.view_of(p)
	var lit := false
	var chance := false
	for i in k.plan.at.size():
		if not k.plan.alive(i):
			continue
		var at := k.plan.at[i]
		var d := at.distance_to(p.global_position)
		if k.plan.lit(i):
			lit = lit or d <= k.data.blast_radius + p.body_radius
		elif d <= KEG_NEAR and view.has_point(at) and around(at, foes, k.data.blast_radius) >= KEG_FOES:
			chance = true
	if chance:
		x[1] += DT
		x[0] += 1 if _chance("keg", now) else 0
	if lit and not _in_lit:
		x[2] += 1
		_lit_hits = k.hero_hits
	elif _in_lit and not lit:
		x[3 if k.hero_hits > _lit_hits else 4] += 1
	_in_lit = lit


static func _grass(g: GrassHide, at: Vector2, boss: bool) -> void:
	var x: Array = c["grass"]
	if GrassPlan.inside(g.data.patches, at) >= 0:
		x[2 if boss else 0] += DT
	if not boss and GrassPlan.inside(g.data.patches, at, -GRASS_NEAR) >= 0:
		x[1] += DT


static func _storm(bot: StageSim, list: Array, now: float) -> void:
	if bot.caster == null or bot.caster.kit == null:
		return
	var reach := SimCharge.close_reach(bot.caster)
	if reach <= 0.0:
		return
	var x: Array = c["storm"]
	var near := false
	for e: Enemy in list:
		near = near or (e.data != null and e.data.is_elite and e.global_position.distance_to(bot.player.global_position) <= reach)
	if near and not bot.charge.holding() and bot.caster.is_ready(SkillCaster.Slot.CHARGE):
		x[0] += DT
		x[1] += 1 if _chance("storm", now) else 0
	if bot.charge.casts > _casts:
		x[2] += 1
		x[3] += 1 if near else 0


## 맞음 (BotMetrics): 화살이면 쏜 이와 사이에 세울 돌이 곁에 있었나.
static func on_hit(src: Variant, cause: String, amount: int) -> void:
	if not ON or c.is_empty() or cause != "arrow" or not is_instance_valid(_bot) or not is_instance_valid(_bot.hazards):
		return
	var p := _bot.player
	for h in _bot.hazards.get_children():
		if not h is StoneCover:
			continue
		var x: Array = c["stone"]
		x[0] += 1
		x[1] += amount
		if not (is_instance_valid(src) and src is Node2D):
			return
		var st: CoverState = (h as StoneCover).state
		for i in st.at.size():
			if not st.is_broken(i) and behind((src as Node2D).global_position, st.at[i], st.radius[i], p.body_radius).distance_to(p.global_position) <= STONE_NEAR:
				x[2] += 1
				x[3] += amount
				return
		return


static func report() -> Dictionary:
	var d := c.duplicate(true)
	var sum := {}
	for r: Dictionary in _rep.values():
		for k in r:
			sum[k] = sum.get(k, 0) + r[k]
	d["rep"] = sum
	return d
