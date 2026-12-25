class_name BotDashHabit
extends RefCounted
## 봇 18 (12-25): 내닫기 버릇. 사람 기록과 견주니 내닫는 횟수는 봇 16과 같은데 쓰는 법이 달랐다 — 봇은 칸을 남기고, 130~320px 한 창에서만 다가가고, 맞아도 그대로였다.
## 셋 다 사람마다 다른 폭으로 둔다. 한 사람의 기록 값에 맞춘 것이 아니라 '할 수 있는 양 끝'에서 정했다 (까닭은 AXES 옆). 하나씩 켜 보기: HH_BOT_DASH=keep.leave.flee (기본 셋 다).
##  keep   칸을 얼마나 남기고 다가가는 내닫기를 쓰나 + 빈칸인 줄 모르고 누르기 (앞 봇의 안 씀·가득·마구 세 갈래를 대신함)
##  leave  적 곁에서 치다가 스스로 빠지기 + 더 먼 데서 내닫아 들어가기
##  flee   맞으면 알아챈 뒤 빠지기
## 피할 일이 먼저다: 걷기·내닫기로 피하는 틱, 장판, 답 풀이, 고리 밖 기다림, 모으기 중에는 하지 않는다. 난수는 BotRng만 (게임 난수 안 건드림).

const AXES := {
	"keep_u": [0.0, 1.0, 0.0, -0.7, 1.0],   # 0 = 다 쓴다, 1 = 가득 차야만 쓴다 (규칙의 양 끝) [부하 약함]
	"eager": [0.3, 1.0, 0.0, 0.5, 1.0],     # 다가갈 때 걷지 않고 내닫는 몫, LOOK마다 [약함]
	"blind": [0.0, 0.8, -0.3, 0.3, 1.0],    # 빈칸인 줄 모르고 누르는 몫 [약함]
	"reach": [320.0, 587.0, 0.0, 0.3, 1.0], # 내닫아 들어갈 가장 먼 거리: 앞 봇의 끝 ~ 세로 화면 반 높이 (보이는 끝)
	"stay_s": [1.0, 5.0, 0.0, 0.3, 1.0],    # 곁에 있던 시간이 이만큼 쌓이면 한 번 빠질지 정한다 (초) [약함]
	"leave_p": [0.0, 0.8, 0.0, -0.2, 1.0],  # 그때 빠지는 몫 [약함]
	"flee_p": [0.1, 1.0, 0.0, -0.2, 1.0],   # 맞은 뒤 빠지는 몫 [약함]
}
const LOOK := 0.4  ## 다가갈지 다시 정하는 사이 (초) = 사람 반응쯤
const PRESS := 0.15  ## 헛누름에 손가락이 묶이는 시간 (초) = BotThumb.RETRY
const FLEE_END := 1.2  ## 맞고 이만큼 지나면 잊는다 (초): 가장 느린 반응까지
const OUT := Vector2(0.3, 0.9)  ## 빠진 뒤 밖에 있는 시간 (초) [약함]
const NEAR := 40.0  ## 서는 거리에서 이만큼까지를 '곁'으로 본다 [짐작]
const TURNS: Array[float] = [0.0, 50.0, -50.0, 90.0, -90.0]

static var c := {}
static var _on := PackedStringArray()
static var _slot := -1
static var _near_s := 0.0
static var _near_n := 0
static var _out_until := -INF
static var _busy_until := -INF
static var _hit := -INF
static var _hit_n := 0
static var _flee_at := INF


## 한 프로세스의 첫 판이 시작한 틱 (-1 = 아직)과 이 판이 그보다 늦게 시작한 틱 수. 판 시계는 판 사이에 이어 흐르므로 (game_autopilot._wall_ms),
## 빼지 않으면 같은 씨앗이라도 몇 번째 판이냐에 따라 주사위가 달랐다 (12-26: 같은 씨앗 두 번이 갈림).
## HH_BOT_SAME=1에서만 (봇 22 후보): 비우면 봇 20 그대로 — 이미 잰 표와 견줄 수 있게. game_autopilot의 판 시작 박자 맞춤도 이 스위치.
static var SAME: bool = OS.get_environment("HH_BOT_SAME") == "1"
static var _first := -1
static var _shift := 0


## 순수: 판 시계(초) → 물리 틱 (_wall_ms의 거꾸로).
static func ticks_of(now: float) -> int:
	return ceili((roundi(now * 1000.0) - 10000) * 0.06 - 0.0001)


## 순수: LOOK 칸 번호. shift = 이 판이 첫 판보다 늦게 시작한 틱 (0이면 예전 그대로).
static func slot_of(now: float, shift: int) -> int:
	if shift == 0:
		return floori(now / LOOK)
	@warning_ignore("integer_division")
	return floori(((ticks_of(now) - shift) * 1000 / 60 + 10000) / 1000.0 / LOOK)


static func reset() -> void:
	var t := ticks_of(EnemyAttack.now_sec())
	_first = t if _first < 0 else _first
	_shift = t - _first if SAME else 0
	c = {"go": 0, "leave": 0, "flee": 0, "blocked": 0, "out_s": 0.0, "stuck": 0}
	_on = parts_of(OS.get_environment("HH_BOT_DASH"))
	_slot = -1
	_near_s = 0.0
	_near_n = 0
	_out_until = -INF
	_busy_until = -INF
	_hit = -INF
	_hit_n = 0
	_flee_at = INF


## 순수: 켠 부분. 빈 글 = 셋 다, 모르는 이름은 버린다.
static func parts_of(raw: String) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in ["keep", "leave", "flee"]:
		if raw == "" or raw.split(".").has(k):
			out.append(k)
	return out


static func on(part: String = "") -> bool:
	return BotHands.P.has("keep_u") and (part == "" or _on.has(part))


## 순수: 다가가는 내닫기에 남겨 두는 칸 수.
static func kept(u: float, max_charges: int) -> int:
	return roundi(clampf(u, 0.0, 1.0) * (max_charges - 1))


## 순수: 칸을 보고 할 일 — "go" 내닫음, "press" 빈칸인데 누름, "" 안 함.
static func use(charges: int, keep: int, blind: bool) -> String:
	if charges > keep:
		return "go"
	return "press" if charges <= 0 and blind else ""


## 순수: 다가가는 내닫기 창 [가까운 끝, 먼 끝]. 폭은 앞 봇 창에서 먼 끝만 사람마다 (서는 거리만큼 뒤로 옮긴 몫은 그대로).
static func window(base: Vector2, reach: float) -> Vector2:
	return Vector2(base.x, maxf(base.y, base.x - 130.0 + reach))


static func busy(now: float) -> bool:
	return now < _busy_until


## 남기는 칸. 몰렸을 때 (BotMood와 같은 문턱) 서두르는 사람은 다 쓰고, 사리는 사람은 안 다가간다 (-1).
static func _keep_now(p: Player) -> int:
	if p.health and float(p.health.current) < float(p.health.max) * BotMood.LOW_HP and BotHands.P.has("mood_t"):
		var t := BotHands.f("mood_t")
		if t > BotMood.SWING:
			return 0
		if t < -BotMood.SWING:
			return -1
	return kept(BotHands.f("keep_u"), p.dash.max_charges)


static func _press(p: Player, dir: Vector2, now: float, kind: String, n: int) -> bool:
	var err := BotHands.f("aim_err")
	if p.request_dash(dir.rotated(deg_to_rad(BotRng.range_f(&"dh_aim", [kind, n], -err, err)))):
		c[kind] += 1
		return true
	c["blocked"] += 1
	_busy_until = now + PRESS
	return false


## 다가가는 내닫기 (BotDecision이 붙으러 가는 틱에). keep을 끄면 칸 쓰는 법은 앞 봇 그대로, leave를 켜면 창이 넓어진다.
static func approach(bot: StageSim, e: Enemy, now: float) -> void:
	var p := bot.player
	if e == null or p.is_dashing() or busy(now) or now < _out_until:
		return
	var to := e.global_position - p.global_position
	var w := window(bot.dash_attack_range, BotHands.f("reach")) if on("leave") else bot.dash_attack_range
	if to.length() < w.x or to.length() > w.y:
		return
	if not on("keep"):
		if bot.dash_attack and (p.dash.can_consume() if bot.dash_spam else p.dash.is_full()):
			p.request_dash(to.normalized())
		return
	var slot := slot_of(now, _shift)
	if slot == _slot:
		return
	_slot = slot
	var keep := _keep_now(p)
	if keep < 0 or BotRng.f(&"dh_go", [slot]) >= BotHands.f("eager"):
		return
	if use(p.dash.charges, keep, keep == 0 and BotRng.f(&"dh_blind", [slot]) < BotHands.f("blind")) != "":
		_press(p, to.normalized(), now, "go", slot)


## 한 틱 (피하기를 정한 뒤, 붙기 전): "dash" 이 틱에 빠짐, "hold" 빠진 뒤 밖에서 숨 고름, "" 할 일 없음.
static func tick(bot: StageSim, near: Enemy, boss: Enemy, seen: Array, act: String, free: bool, now: float) -> String:
	var p := bot.player
	if c.is_empty():
		reset()
	_watch_hit(now)
	if near == null or not free or act not in ["", "hold"] or p.is_dashing() or bot.caster.is_charging() or busy(now):
		return ""
	if on("flee") and now >= _flee_at:
		var late := now > _hit + FLEE_END
		_flee_at = INF
		if not late and p._since_dash_start > now - _hit and use(p.dash.charges, 0, BotRng.f(&"dh_fblind", [_hit_n]) < BotHands.f("blind")) != "":  # 맞고 나서 이미 내닫았으면 또 빠지지 않는다
			var d := _away(bot, near, boss, seen)
			if d != Vector2.ZERO and _press(p, d, now, "flee", _hit_n):
				return "dash"
	if not on("leave"):
		return ""
	if now < _out_until and act == "":
		c["out_s"] += BotDecision.DT
		return "hold"
	if near.global_position.distance_to(p.global_position) > bot.want + NEAR or (boss != null and BossBreak.broken(boss)):  # 무력화 동안은 붙어서 팬다. 시간은 곁에 있던 것만 이어 센다 (벌어질 때마다 0으로 돌리니 빠지기가 판마다 0~3번뿐이었다, 12-25)
		return ""
	_near_s += BotDecision.DT
	if _near_s < BotHands.f("stay_s") * BotRng.range_f(&"dh_stay", [_near_n], 0.6, 1.4):
		return ""
	_near_s = 0.0
	_near_n += 1
	if BotRng.f(&"dh_leave", [_near_n]) >= BotHands.f("leave_p") or not p.dash.can_consume():
		return ""
	var dir := _away(bot, near, boss, seen)
	if dir == Vector2.ZERO or not _press(p, dir, now, "leave", _near_n):
		return ""
	_out_until = now + p.dash_duration + BotRng.range_f(&"dh_out", [_near_n], OUT.x, OUT.y)
	return "dash"


## 맞은 것을 보고 (BotMood가 체력으로 안다) 빠질지 한 번 정한다. 장판처럼 1초 안에 잇달아 다치는 것은 한 번으로 친다.
static func _watch_hit(now: float) -> void:
	var at := BotMood._hit_at
	if at < 0.0 or at - _hit < 1.0:
		return
	_hit = at
	_hit_n += 1
	var re: Array = BotHands.P["react"]
	_flee_at = maxf(at + BotRng.range_f(&"dh_react", [_hit_n], float(re[0]), float(re[1])), now) if BotRng.f(&"dh_flee", [_hit_n]) < BotHands.f("flee_p") else INF


## 적에게서 멀어지는 쪽. 내닫아 닿을 자리가 알아챈 예고·장판·막힌 곳이면 옆으로, 다 막혔으면 ZERO (안 빠짐).
static func _away(bot: StageSim, near: Enemy, boss: Enemy, seen: Array) -> Vector2:
	var p := bot.player
	var dir := (p.global_position - near.global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	for deg in TURNS:
		var v := dir.rotated(deg_to_rad(deg))
		if BotHeal._clear(bot, p, seen, boss, p.global_position + v * p.dash_distance):
			return v
	c["stuck"] += 1
	return Vector2.ZERO
