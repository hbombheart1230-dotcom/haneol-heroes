extends "res://tools/shots/store_ap.gd"
## 광고의 대장 장면 (12-29 콘티 3단계): 한 번 찍는 동안 대장이 정한 기술을 차례로 되풀이하고, 영웅은 아래에 서 있다가 예고 끝에 옆으로 피하고 되받아친다.
## 진짜 판·진짜 판정. 정하는 것: 대장이 다음에 고를 공격, 영웅의 손놀림, 찍는 동안 대장 체력(80% 아래로 안 내려가게 — 광폭·필살이 안 끼도록).
## 인자는 store_ap과 같음 (<출력> boss <초> <나온 뒤 몇 초>). env: HH_AP_STAGE = 대장의 전장, HH_BOSS_FIELD=1 = 게임의 '적장 사냥' 판(들판)에서 (배 위 대장 셋)
## 기록: [boss] 줄의 초 = clip.mp4의 초

## 전장 → 되풀이할 기술 이름들과 서는 거리(px)
const PLANS := {
	&"hansan_1592": {"moves": ["부채바람 세 자락"], "dist": 175.0},
	&"myeongnyang_1597": {"moves": ["뱃전 갈고리", "뱃칼 베기"], "dist": 270.0},
	&"noryang_1598": {"moves": ["불판자 길", "칼 베기"], "dist": 230.0},
	&"manchuria_395": {"moves": ["말 돌진", "올가미 낚기"], "dist": 230.0},
	&"silla_relief_400": {"moves": ["징 울림 물결"], "dist": 190.0},
	&"tsushima_1419": {"moves": ["화약 항아리"], "dist": 260.0},
	&"four_garrisons_1443": {"moves": ["사냥 도약", "사냥 덫"], "dist": 250.0},
	&"gyeongbokgung_1433": {"moves": ["도끼 내려찍기", "사냥 고리"], "dist": 190.0},
	&"chochungdo2_garden": {"moves": ["낫 2연 베기"], "dist": 200.0},
	&"mukpodo_garden": {"moves": ["도토리 벼락", "앞발 할퀴기"], "dist": 230.0},
}
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const LEAD := 0.26  ## 닿기 몇 초 전에 내닫나

enum Step { PLACE, WAIT, AWAY }

var _plan: Dictionary = {}
var _all: Array = []  # 대장이 처음 가진 공격들
var _i := 0
var _step := Step.PLACE
var _st := 0.0
var _side := 1.0
var _tap := 0.0
var _countered := false
var _floor := OS.get_environment("HH_BOSS_FLOOR")  # 적장 사냥: 어려움으로 오를 때 깔리는 바닥 (그 난이도 첫 대장의 전장 id)
var _through := OS.get_environment("HH_BOSS_THROUGH") == "1"  # 옆이 아니라 대장 몸 너머로 내닫는다 (피한 뒤에도 대장이 화면 가운데에 온몸으로 남게)
var _counter := OS.get_environment("HH_BOSS_COUNTER") == "1"  # 되받아치는 기술도 (대장의 기술을 가리므로 보통은 베기만)


func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_plan = PLANS.get(StringName(_stage), {})
	if OS.get_environment("HH_BOSS_FIELD") == "1":
		var heroes: Array = HEROES.map(func(h: String) -> HeroData: return load("res://data/heroes/%s.tres" % h))
		var have: Array = []
		for h: HeroData in heroes:
			for slot in h.campaign.slots:
				have.append(slot.id)
		FoeHunt.setup(load(hero_path) as HeroData, heroes, have, s)
		SideMode.active = SideMode.HUNT
		RushAp.course = true
		var only: Array[StringName] = [StringName(_stage)]
		FoeHunt.rungs[0] = FoeHunt.rung(0).merged({"host": only[0], "bosses": only, "mids": [] as Array[String]}, true)
		FoeHunt._aim()
	var r: Dictionary = await super(st, hero_path, s, miss)
	return r


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	var b := _boss(m) if m.spawner else null
	if b:
		b.health.current = maxi(b.health.current, int(b.health.max * 0.8))
	if b and not _rec and _floor != "" and FoeHuntFloor.spread(m, {"host": StringName(_floor), "opens": true}):
		print("[boss] 바닥 %s" % _floor)
		_floor = ""
	if not _rec or _done or b == null or b.attack == null:
		super(m, bot, zh, tally, tap, miss, r)
		return
	_marks.watch(m.player, bot.caster)
	bot._t = _wall_ms() / 1000.0
	if paused or not m.state.is_playing() or m.is_choosing():
		return
	var h: Node = m.player.health
	h.current = maxi(h.current, int(h.max * 0.6))
	_st += 1.0 / 60.0
	_act(m.player, b, bot.caster)


## 대장이 곁에 온 뒤부터 (적장 사냥에서는 화면 밖에서 걸어 들어온다).
func _start(m: Node) -> void:
	var b := _boss(m)
	if b and b.global_position.distance_to(m.player.global_position) < 380.0:
		super(m)


func _go(s: Step, note: String) -> void:
	_step = s
	_st = 0.0
	print("[boss] %.2f %s" % [_n * _every / _fps, note])


func _act(p: Player, b: Enemy, c: SkillCaster) -> void:
	var a := b.attack
	var to: Vector2 = b.global_position - p.global_position
	match _step:
		Step.PLACE:
			var goal: Vector2 = b.global_position + Vector2(0, float(_plan.dist)) - p.global_position
			p.set_move_input(goal / 40.0 if goal.length() > 10.0 else Vector2.ZERO)
			var free := a.state == EnemyAttack.State.READY and not a.is_chaining()
			if free:
				a.hold(0.1)
			if free and (goal.length() < 70.0 and _st > 0.4 or _st > 1.0):
				p.set_move_input(Vector2.ZERO)
				_countered = false
				_go(Step.WAIT, "다음 %s dist %.0f" % [_pick(b), to.length()])
		Step.WAIT:
			p.set_move_input(Vector2.ZERO)
			if a.state == EnemyAttack.State.WINDUP and a.strike_left() <= LEAD:
				_side = -_side
				var side := to.normalized().orthogonal() * _side
				p.request_dash(((side * 0.45 + to.normalized()) if _through else (side - to.normalized() * 0.25)).normalized())
				_go(Step.AWAY, "내닫기 %s 닿기까지 %.2f" % [a.data.move_name, a.strike_left()])
			elif _st > 4.0:
				_go(Step.PLACE, "공격이 안 나옴")
		Step.AWAY:
			if a.state == EnemyAttack.State.WINDUP and _st > 0.35 and a.strike_left() <= LEAD:  # 이어 치는 공격도 피한다
				_side = -_side
				p.request_dash(to.normalized().orthogonal() * _side)
				_st = 0.0
				return
			_tap -= 1.0 / 60.0
			if _st < 0.45 or a.state == EnemyAttack.State.WINDUP or a.is_chaining():
				p.set_move_input(to.normalized().orthogonal() * _side * 0.8 if _st > 0.2 else Vector2.ZERO)
				return
			p.set_move_input(to.normalized() if to.length() > 130.0 else Vector2.ZERO)
			if _counter and c.is_counter_open() and not _countered:
				p.facing = to.normalized()
				c.aim.active = true
				c.aim.dir = p.facing
				c.cast(SkillCaster.Slot.COUNTER)
				c.aim.active = false
				_countered = true
				print("[boss] %.2f 반격" % (_n * _every / _fps))
			elif _tap <= 0.0 and to.length() < 230.0:
				_tap = BossSim.TAP_GAP
				c.combo_tap()
			if _st > 1.9:
				_go(Step.PLACE, "다시 자리로")


## 다음 기술 하나만 고르게 (공격 자료는 그대로). 정한 이름이 없으면 있는 이름을 적고 원래대로 둔다.
func _pick(b: Enemy) -> String:
	if _all.is_empty():
		_all = b.attack.patterns.duplicate()
		print("[boss] 가진 공격: %s" % str(_all.map(func(x: EnemyAttackData) -> String: return x.move_name if x else "-")))
	var moves: Array = _plan.moves
	var want: String = moves[_i % moves.size()]
	_i += 1
	for x: EnemyAttackData in _all:
		if x and x.move_name == want:
			b.attack.used_at.clear()
			b.attack.patterns = [x]
			b.attack._pattern_index = 0
			b.attack.data = x
			b.attack._cooldown = 0.0
			b.attack.hold_left = 0.0
			return want
	push_error("[boss] 공격 없음 %s" % want)
	return "?"
