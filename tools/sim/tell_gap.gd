class_name TellGap
extends RefCounted
## 겹친 예고와 빠질 틈 (12-22 시마즈 시안, 읽기만): 대장 싸움에서 새 예고가 뜨는 순간마다 영웅 자리에서
##   겹침 = 영웅을 덮는 예고 수 · 걸어서 = 반응 뒤 한 방향으로 걸어 모든 예고를 피할 수 있나 · 내닫기 = 한 번 내닫아 피할 수 있나.
## 반응 react초 (사람 봇과 같은 .35), 열여섯 방향. 내닫기는 칸이 있다고 보고 셈하고, 그때 칸 수는 따로 적는다.
## 표시(BossMark)·전장 사건·탄은 안 센다 (적의 칼·돌진 예고만).

const REACT := 0.35
const DIRS := 16

var windows := {"pre": 0.0, "frenzy": 0.0}
var rows := {"pre": [], "frenzy": []}
var cap := 20.0
## 대장 시간 나누기 (초): 예고·회복·묶임(기절·무력화·공중·맞아 멈춤)·붙잡힘(hold)·쿨·멀다(준비됐는데 안 닿음)·문(그 밖). 친 수.
var spent := {"pre": {}, "frenzy": {}}
var strikes := {"pre": 0, "frenzy": 0}
var _hit_at := -1
## 대장이 친 것 가운데 평타 수, 평타 예고가 시작된 수·끊긴 수 (CommanderBasic, 없는 쪽은 0).
var basics := {"pre": 0, "frenzy": 0}
var basic_tells := {"pre": 0, "frenzy": 0}
var plans := {"pre": 0, "frenzy": 0}
var skips := {"pre": {}, "frenzy": {}}
var _tell_at := -1
## 걷기: 대장이 공격 안 하고 걷는 동안(60px/s 넘게)의 초·거리, 예고 길이 합·수 (몸 동작이 빨라졌나).
var walk := {"pre": Vector2.ZERO, "frenzy": Vector2.ZERO}
## 몸 움직임 나누기 (초, 거리): 쉬는 중 = 걷기 / 따라붙는 내닫기 / 한 걸음(물러남·비켜서기) / 섬(60px/s 아래). own = 몸에 걸린 걷기 빠르기(초 × px/s).
var moves := {"pre": {}, "frenzy": {}}
## 멀리서 영웅 쪽으로 다가오는 빠르기 (초, 거리).
var closing := {"pre": Vector2.ZERO, "frenzy": Vector2.ZERO}
## 발동작 재생 배율 (초, 배율 × 초)과 위 끝(RUN_RATE_MAX)에 걸린 초.
var feet := {"pre": Vector2.ZERO, "frenzy": Vector2.ZERO}
var capped := {"pre": 0.0, "frenzy": 0.0}
## 공격 이름 → 실제 예고 길이 (초).
var tells := {"pre": {}, "frenzy": {}}
var own := {"pre": Vector2.ZERO, "frenzy": Vector2.ZERO}
var tell_sum := {"pre": Vector2.ZERO, "frenzy": Vector2.ZERO}
var _plan_at := 0
var _was := -1
var _waited := false
var _gave := 0
var _serials := {}
var _frenzy_from := -1.0
var now := 0.0


func tick(list: Array, p: Player, dt: float) -> void:
	now += dt
	var boss: Enemy = null
	for e: Enemy in list:
		if e.data and e.data.is_boss:
			boss = e
	if boss == null or p == null:
		return
	var key := "pre"
	if BossFrenzy.on(boss):
		if BossFrenzyRoar.roaring(boss):
			return
		key = "frenzy"
	if BossBigBeat.active(boss) or windows[key] >= cap:
		return
	windows[key] += dt
	var why := _why(boss, p)
	spent[key][why] = float(spent[key].get(why, 0.0)) + dt
	if _hit_at >= 0 and boss.attack.strikes > _hit_at:
		strikes[key] += boss.attack.strikes - _hit_at
		basics[key] += int(boss.attack.last_struck != null and boss.attack.last_struck.has_meta(&"commander_basic"))
	_hit_at = boss.attack.strikes
	var a0 := boss.attack
	if a0.state == EnemyAttack.State.READY and why != "묶임":
		var v := boss.velocity.length()
		var kind := "섬"
		if BossChaseDash.velocity_of(boss) != Vector2.INF:
			kind = "내닫기"
		elif boss.has_meta(BossFrameStep.STEP) or boss.has_meta(CommanderMovesActs.STEP):
			kind = "한걸음"
		elif v > 60.0:
			kind = "걷기"
			if boss.global_position.distance_to(p.global_position) > a0.data.trigger_range + 40.0:
				kind = "멀리쫓기"
				var gone := boss.velocity.dot((p.global_position - boss.global_position).normalized())
				closing[key] += Vector2(dt, gone * dt)
		var m0: Vector2 = moves[key].get(kind, Vector2.ZERO)
		moves[key][kind] = m0 + Vector2(dt, v * dt)
		own[key] += Vector2(dt, CommanderMovesActs.own_speed(boss) * dt)
		if kind == "걷기" or kind == "멀리쫓기" or kind == "한걸음":
			var l3 := EnemySprite3D.live_data(boss.data)
			if l3:
				feet[key] += Vector2(dt, EnemySprite3D.run_rate(boss, l3) * dt)
				capped[key] += dt * float(v / maxf(l3.run_px_per_sec * EnemySprite.look(boss), 1.0) > EnemySprite3D.RUN_RATE_MAX)
		if v > 60.0:
			walk[key] += Vector2(dt, v * dt)
	if a0.state == EnemyAttack.State.WINDUP and a0.windup_serial != _tell_at:
		_tell_at = a0.windup_serial
		tell_sum[key] += Vector2(a0._windup_total, 1.0)
		var nm := "평타" if a0.data.has_meta(&"commander_basic") else (a0.data.move_name if a0.data.move_name != "" else "kind%d r%d" % [a0.data.kind, int(a0.data.radius)])
		tells[key][nm + ("+" if a0.is_chain_hit() else "")] = snappedf(a0._windup_total, 0.001)
		basic_tells[key] += int(a0.data.has_meta(&"commander_basic"))
	var cb: Variant = a0.get("basic")
	if cb:
		if int(cb.counts["plan"]) > _plan_at:
			plans[key] += int(cb.counts["plan"]) - _plan_at
		elif _was == EnemyAttack.State.RECOVER and a0.state == EnemyAttack.State.READY and not a0.is_chaining():  # 회복이 끝났는데 평타를 안 끼움
			var w := "평타 뒤" if a0.last_struck and a0.last_struck.has_meta(&"commander_basic") else why
			skips[key][w] = int(skips[key].get(w, 0)) + 1
		_plan_at = int(cb.counts["plan"])
		var waits: bool = cb.waiting()  # 끼운 평타가 사라진 까닭: 그만둠(안 닿음)이면 거리, 아니면 다른 수가 갈아 끼움
		if _waited and not waits and a0.state != EnemyAttack.State.WINDUP:
			var g := int(cb.counts["give_up"]) > _gave
			var lost := "그만둠 %d" % (int(boss.global_position.distance_to(p.global_position) / 100.0) * 100) if g else "갈아 끼움"
			skips[key][lost] = int(skips[key].get(lost, 0)) + 1
		_waited = waits
		_gave = int(cb.counts["give_up"])
	_was = a0.state
	var fresh := false
	var tells: Array = []
	var started: Array = []
	for e: Enemy in list:
		if e.attack == null:
			continue
		var id := e.get_instance_id()
		if e.attack.state == EnemyAttack.State.WINDUP and not e.attack.is_shoot():
			tells.append(e.attack)
			if int(_serials.get(id, -1)) != e.attack.windup_serial:
				fresh = true
				started.append(e.attack)
			_serials[id] = e.attack.windup_serial
	if not fresh:
		return
	var here := 0
	for a: EnemyAttack in tells:
		here += int(a.contains(p.global_position))
	if here == 0:
		return
	var slack := walk_slack(tells, p)
	if slack < 0.0 and p.dash.charges <= 0:  # 내닫기 칸 없이 막힘: 누가 새로 겨눴나
		for a: EnemyAttack in started:
			var w := "막힘 %s%s %s" % ["대장" if a == boss.attack else "딴적", " 이어치기" if a.is_chain_hit() else "", a.data.move_name if a.data.move_name != "" else ("평타" if a.data.has_meta(&"commander_basic") else str(a.data.resource_name))]
			skips[key][w] = int(skips[key].get(w, 0)) + 1
	(rows[key] as Array).append([here, slack, dash_ok(tells, p), p.dash.charges, tells.size()])


static func _why(b: Enemy, p: Player) -> String:
	if b.is_stunned() or b.is_frozen() or BossBreak.broken(b):
		return "묶임"
	var a := b.attack
	if a.state == EnemyAttack.State.WINDUP:
		return "예고"
	if a.state == EnemyAttack.State.RECOVER:
		return "회복"
	if a.hold_left > 0.0:
		return "붙잡힘"
	if a._cooldown > 0.0:
		return "쿨"
	return "멀다" if b.global_position.distance_to(p.global_position) > a.data.trigger_range else "문"


## 걸어서 피할 여유(초): 가장 좋은 방향에서, 예고마다 (남은 시간 − 반응 − 나갈 시간)의 최솟값. 못 나가면 음수.
static func walk_slack(tells: Array, p: Player) -> float:
	var best := -INF
	for k in DIRS:
		var d := Vector2.from_angle(TAU * k / DIRS)
		var worst := INF
		for a: EnemyAttack in tells:
			var out := exit_time(a, p.global_position, d * p.move_speed)
			worst = minf(worst, a.windup_left() - REACT - out)
		best = maxf(best, worst)
	return best


## 그 방향으로 걸을 때 이 예고를 벗어나 있기 시작하는 시각 (다시 안 들어감, 1.5초까지 .02초씩). 처음부터 밖이고 끝까지 밖이면 -REACT(안 움직여도 됨).
static func exit_time(a: EnemyAttack, from: Vector2, v: Vector2) -> float:
	var last := -1.0
	for i in 76:
		var t := i * 0.02
		if a.contains(from + v * t):
			last = t
	return -REACT if last < 0.0 else last + 0.02


## 반응 뒤 한 번 내닫으면 모든 예고가 칠 때 실제로 밖에 있나 (무적으로 버티는 것은 못 피함으로 셈, commander-attack과 같은 셈).
static func dash_ok(tells: Array, p: Player) -> bool:
	for k in DIRS:
		var to := p.global_position + Vector2.from_angle(TAU * k / DIRS) * p.dash_distance
		var ok := true
		for a: EnemyAttack in tells:
			var left := a.windup_left()
			if left < REACT and a._windup_total - left > 0.05:  # 이미 떠 있던 예고: 그때 피했어야 함 — 셈에서 뺀다
				continue
			var go := clampf((left - REACT) / maxf(p.dash_duration, 0.01), 0.0, 1.0)  # 치는 순간 내닫기로 간 몫 (12-22 메인: 무적은 피함으로 안 침)
			if a.contains(p.global_position.lerp(to, go)):
				ok = false
				break
		if ok:
			return true
	return false


func line(tag: String) -> String:
	var out: Array[String] = []
	for key: String in ["pre", "frenzy"]:
		var r: Array = rows[key]
		var over := 0
		var most := 0
		var no_walk := 0
		var stuck := 0
		var stuck_real := 0
		var tight := INF
		for x: Array in r:
			over += int(x[0] >= 2)
			most = maxi(most, x[0])
			no_walk += int(float(x[1]) < 0.0)
			stuck += int(float(x[1]) < 0.0 and not x[2])
			stuck_real += int(float(x[1]) < 0.0 and (not x[2] or int(x[3]) <= 0))
			tight = minf(tight, x[1])
		out.append("%s %s" % [key, JSON.stringify({"sec": snappedf(windows[key], 0.1), "tells": r.size(), "over2": over, "most": most,
			"strikes": strikes[key], "feet": snappedf(feet[key].y / maxf(feet[key].x, 0.01), 0.01), "feet_s": snappedf(feet[key].x, 0.1), "feet_cap": snappedf(capped[key], 0.1), "tells_by": JSON.stringify(tells[key]).replace("{", "(").replace("}", ")"), "close": snappedf(closing[key].y / maxf(closing[key].x, 0.01), 0.1), "close_s": snappedf(closing[key].x, 0.1), "own": snappedf(own[key].y / maxf(own[key].x, 0.01), 0.1), "moves": JSON.stringify(moves[key].keys().map(func(k: String) -> String: return "%s %.2f %.0f" % [k, moves[key][k].x, moves[key][k].y])), "walk_s": snappedf(walk[key].x, 0.1), "walk_px": roundi(walk[key].y), "tell_s": snappedf(tell_sum[key].x, 0.01), "tell_n": int(tell_sum[key].y), "basics": basics[key], "basic_tells": basic_tells[key], "plans": plans[key], "skips": JSON.stringify(skips[key]).replace("{", "(").replace("}", ")"), "why": JSON.stringify(spent[key].keys().map(func(k: String) -> String: return "%s %.1f" % [k, spent[key][k]])),
			"no_walk": no_walk, "stuck": stuck, "stuck_nodash": stuck_real, "tight": snappedf(tight, 0.01) if r.size() > 0 else 99})])
	return "[tell-gap] %s | %s" % [tag, " | ".join(out)]
