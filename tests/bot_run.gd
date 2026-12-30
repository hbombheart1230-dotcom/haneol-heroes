class_name BotRun
extends RefCounted
## 자를 게임에 맞추기 (12-28, player_panel.md 48절): 졸병·정예·중장의 돌진이 예고 끝이 아니라 달려온 몸이 닿을 때 치게 바뀌었다 (게임 ChargeRun).
## 앞 봇은 예고가 끝나는 틀에 그 공격을 잊어서, 몸이 달려오는 동안 피하지도 밖에서 기다리지도 않았다.
## 켜면 보고 있던 돌진을 몸이 닿거나 지나갈 때까지 그대로 본다. 남은 시간 = 몸 앞머리가 내게 닿을 때까지.
##  알아채는 때(notice)·놓침·솜씨는 예고 때 굴린 것 그대로다: 못 알아챈 사람은 달려오는 몸도 그 시간이 다 되어야 안다. 예고를 못 본 돌진은 새로 보지 않는다
##  (새로 알아채려면 반응이 통째로 들고, 달리는 시간 0.22초보다 길다). 난수를 새로 쓰지 않는다.
## 게임에 Enemy.charge_run이 없거나 비어 있으면 아무것도 안 한다. HH_BOT_RUN=1에서만.

static var ON: bool = BotVersion.ask("HH_BOT_RUN") == "1"
static var _left := {}  ## 달려오는 돌진 → 닿기까지 남은 초
static var c := {"run": 0, "late": 0}  ## run 달리는 몸을 본 틱 · late 예고가 끝난 뒤에야 알아챈 돌진


static func reset() -> void:
	_left.clear()
	c = {"run": 0, "late": 0}


static func begin() -> void:
	_left.clear()


## 예고가 끝난 뒤에도 계속 볼 돌진인가 (BotEyes가 지우기 바로 전). 몸이 이미 지나갔으면 아니다.
static func keep(e: Variant, a: EnemyAttack, inf: Dictionary, p: Player, now: float) -> bool:
	if not ON or not is_instance_valid(e) or a.state != EnemyAttack.State.RECOVER:
		return false
	var r: Variant = (e as Enemy).get(&"charge_run")
	if r == null:
		return false
	var at := (p.global_position - a.aim_origin).dot(a.aim_dir)
	var from := ((r.get(&"from") as Vector2) - a.aim_origin).dot(a.aim_dir)
	var base := ((r.get(&"base") as Vector2) - a.aim_origin).dot(a.aim_dir)
	var reach := (e as Enemy).body_radius * (e as Enemy).size_mult + p.body_radius
	var s := left_s(at, from, base, float(r.get(&"elapsed")), float(r.get(&"time")), reach)
	if s < 0.0:
		return false
	_left[a] = s
	c["run"] += 1
	if not inf.has("ran"):
		inf["ran"] = true
		c["late"] += 1 if float(inf["notice"]) > now and not bool(inf["missed"]) else 0
	return true


## 순수: 띠 위 거리로, 몸 앞머리가 at에 닿을 때까지 남은 초. 몸이 지나갔으면 -1.
static func left_s(at: float, from: float, base: float, elapsed: float, time: float, reach: float) -> float:
	var t := maxf(time, 0.01)
	var body := lerpf(from, base, clampf(elapsed / t, 0.0, 1.0))
	if at < body - reach:
		return -1.0
	return clampf((at - reach - body) / maxf((base - from) / t, 1.0), 0.0, maxf(t - elapsed, 0.0))


static func on(a: EnemyAttack) -> bool:
	return ON and _left.has(a) and a.state == EnemyAttack.State.RECOVER


## 맞을 때까지 남은 초 (달리는 중이 아니면 게임의 남은 예고 그대로).
static func left(a: EnemyAttack) -> float:
	return float(_left[a]) if on(a) else a.windup_left()


## 바닥이 뜬 지를 셀 때의 남은 예고: 달리는 동안은 예고가 다 찬 것으로.
static func told(a: EnemyAttack) -> float:
	return 0.0 if on(a) else a.windup_left()
