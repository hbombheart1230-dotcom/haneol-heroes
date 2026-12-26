class_name BotArrow
extends RefCounted
## 날아오는 화살·탄을 보고 비킨다 (봇 22, 12-26 player_panel.md 29절. v22이면 켜짐, HH_BOT_ARROW=1|0이 먼저).
## 그 전 봇: 쏘는 적의 겨눔(예고)만 봤다 — 이미 떠난 화살은 코앞에 와도 못 본 것과 같아, 화살 피해가 서툰 손이나 능숙한 손이나 비슷했다.
## 이제: 화면에 보인 화살마다 제 반응(react·느린 꼬리·그때 상태)만큼 지나 알아채거나 놓친다(miss·crowd). 닿을 길이면 예고와 똑같이
##   걷는 사람(walk_p, 이름 붙은 손은 walk 칸)은 가까운 옆으로 걷고, 안 걷는 사람과 걸어서 늦은 사람은 제 버릇대로 (dash_at: 끝 무렵이나 알아채자마자) 튕긴다.
## 보는 것(look)은 다른 일을 하는 동안에도 하고, 움직이기(tick)는 손이 비었을 때만 한다. 모으는 중에는 안 비킨다.
## 사람마다 다른 값은 새로 만들지 않았다 (이미 가진 눈과 엄지). 아래 두 상수만 새 [짐작]이고 이김 수에 맞추지 않았다. 난수는 BotRng만.

const SPARE := 10.0  ## 닿는 폭보다 이만큼 더 비켜 선다 (px) [짐작]
const SOON := 1.2  ## 이보다 늦게 닿을 화살은 아직 신경 쓰지 않는다 (초) [짐작]

static var ON: bool = BotVersion.ask("HH_BOT_ARROW") == "1"
static var c := {}
static var _info := {}  # 화살 인스턴스 id → {serial, notice, missed, guess, plan, …}
static var _n := 0


static func reset() -> void:
	c = {"seen": 0, "missed": 0, "threat": 0, "walk": 0, "dash": 0, "late": 0}
	_info.clear()
	_n = 0


## 순수: 화살이 이 자리에 닿나. 반환 = [닿을 길인가, 닿기까지 초, 길에서 옆으로 떨어진 px].
static func path(from: Vector2, dir: Vector2, speed: float, pos: Vector2, wide: float) -> Array:
	var rel := pos - from
	var along := rel.dot(dir)
	var off := absf(rel.dot(dir.orthogonal()))
	return [along > 0.0 and off < wide, maxf(along - wide, 0.0) / maxf(speed, 1.0), off]


## 순수: 옆으로 dist px 걷는 데 걸릴 초 (속도가 붙는 시간의 절반을 더한다).
static func need(dist: float, walk: float, accel: float) -> float:
	return maxf(dist, 0.0) / maxf(walk, 1.0) + accel * 0.5


## 매 틱: 화면에 보인 화살을 눈에 담는다. 반환 = 알아챈 화살들 (필살 답 탄은 BotAnswerMove 몫).
static func look(bot: StageSim, list: Array, tells: int, now: float) -> Array:
	var host: Node = bot.spawner if bot.spawner != null else ((list[0] as Node).get_parent() if not list.is_empty() else bot.player.get_parent())
	var shots: Array = host.get_children().filter(func(n: Node) -> bool:
		return n is EnemyArrow and not n.is_queued_for_deletion() \
				and FightSense.on_screen(bot.spawner, (n as Node2D).global_position) != 0)  # 참자리: 화면에 보이는 화살만
	for a: EnemyArrow in shots:
		BotGuess.note(a, now)
	shots = shots.filter(func(n: Node) -> bool: return not n.has_meta(BossPilsalAnswer.SHOT))
	var out: Array = []
	for a: EnemyArrow in shots:
		var inf := _see(a, shots.size() + tells, now)
		if not bool(inf["missed"]) and now >= float(inf["notice"]) and BotGuess.known(a):
			out.append(a)
	return out


static func _see(a: EnemyArrow, crowd: int, now: float) -> Dictionary:
	var id := a.get_instance_id()
	if not _info.has(id):
		var serial := [_n]  # 보인 차례 (판 안에서 같은 값)
		_n += 1
		var d := BotRng.range_f(&"ar_react", serial, float(BotHands.P["react"][0]), float(BotHands.P["react"][1]))
		if BotHands.P.has("react_tail"):
			d = (d - float(BotHands.P["react_tail"]) * log(maxf(1.0 - BotRng.f(&"ar_tail", serial), 0.001))) * BotMood.react_mult(now)
		var miss := minf(BotEyes.miss_chance(BotHands.f("miss"), BotHands.f("crowd"), crowd) * BotMood.miss_mult(now), maxf(BotProfile.MISS_CAP, BotHands.f("miss")))
		_info[id] = {"serial": serial, "notice": now + d, "missed": BotRng.f(&"ar_miss", serial) < miss, "plan": ""}
		c["seen"] += 1
		c["missed"] += 1 if bool(_info[id]["missed"]) else 0
	return _info[id]


## 손이 빈 틱: 가장 먼저 닿을 화살 하나를 비킨다. 반환 = "walk"·"dash" (이 틱에 움직임) 또는 "" (그대로). seen = 알아챈 예고들.
static func tick(bot: StageSim, known: Array, seen: Array, now: float) -> String:
	var p := bot.player
	if p.walk_locked or bot.charge.holding() or BotFloorSee.keep_out:
		return ""
	var best: EnemyArrow = null
	var soon := SOON
	for a: EnemyArrow in known:
		var w := path(a.global_position, BotGuess.dir(a), BotGuess.speed(a), p.global_position, BotGuess.wide(a, p) + SPARE)  # 참자리: 화면에 보이는 화살만
		if bool(w[0]) and float(w[1]) < soon:
			soon = w[1]
			best = a
	if best == null:
		return ""
	var inf: Dictionary = _info[best.get_instance_id()]
	if String(inf["plan"]) == "":
		inf["plan"] = "walk" if BotThumb.walks(inf) else "dash"
		c["threat"] += 1
	var out := SimDodge.side(BotGuess.dir(best), p.global_position - best.global_position)  # 참자리: 화면에 보이는 화살만
	if String(inf["plan"]) == "walk":
		var off := float(path(best.global_position, BotGuess.dir(best), BotGuess.speed(best), p.global_position, BotGuess.wide(best, p))[2])  # 참자리: 화면에 보이는 화살만
		var walk := p.move_speed * minf(p.press_walk_mult, p._swing_mult if p._swing_left > 0.0 else 1.0) * BotThumb.walk_guess(inf)
		for dir: Vector2 in [out, -out]:
			var dist := BotGuess.wide(best, p) + SPARE - (off if dir == out else -off)
			if need(dist, walk, p.move_accel_time) <= soon and _clear(p, p.global_position + dir * dist, best, known, seen):
				_once(inf, "walk")
				p.set_move_input(dir)
				return "walk"
		inf["plan"] = "dash"  # 걸어서는 늦었다
	if (BotHands.s("dash_at") == "last" and BotThumb.left_of(inf, soon) > BotThumb.dash_line(inf)) or not p.dash.can_consume() or BotThumb.fumble(inf, now):
		_once(inf, "late" if soon < 0.1 else "")
		return ""
	var far := p.dash_distance
	if not _clear(p, p.global_position + out * far, best, known, seen) and _clear(p, p.global_position - out * far, best, known, seen):
		out = -out  # 내닫아 설 자리도 본다. 둘 다 나쁘면 가까운 쪽
	if not BotLift.dash(p, out.rotated(deg_to_rad(BotRng.range_f(&"ar_aim", inf["serial"], -BotHands.f("aim_err"), BotHands.f("aim_err"))))):
		return ""
	_once(inf, "dash")
	return "dash"


## 비켜 설 자리가 괜찮나: 걸을 수 있고, 바닥 위험·알아챈 예고·다른 알아챈 화살 길이 아님.
static func _clear(p: Player, to: Vector2, own: EnemyArrow, known: Array, seen: Array) -> bool:
	if not SimFloor.walkable(p, to) or SimFloor.danger(p.get_tree(), to, p.body_radius):
		return false
	for x: Dictionary in seen:
		if BotSight.HIDE and BotPose.guessing(x, EnemyAttack.now_sec()):
			BotSight.did("cover")
		if BotSight.inside(x, to, EnemyAttack.now_sec(), not BotSight.HIDE):
			return false
	for a: EnemyArrow in known:
		if a != own:
			var w := path(a.global_position, BotGuess.dir(a), BotGuess.speed(a), to, BotGuess.wide(a, p))  # 참자리: 화면에 보이는 화살만
			if bool(w[0]) and float(w[1]) < SOON:
				return false
	return true


static func _once(inf: Dictionary, key: String) -> void:
	if key != "" and not inf.has(key):
		inf[key] = true
		c[key] += 1
