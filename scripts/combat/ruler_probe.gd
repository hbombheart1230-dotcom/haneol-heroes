class_name RulerProbe
extends RefCounted
## 재기 가지 전용 (probe/bot-ruler-31) — 절대 합치지 않는다. 봇이 난이도 차이를 가리는지 보려고 게임 값을 환경 변수로 일부러 바꾼다.

static var WINDUP := _env("HH_RULER_WINDUP")
static var DMG := _env("HH_RULER_DMG")
static var COUNT := _env("HH_RULER_COUNT")
static var CAP := _env("HH_RULER_CAP")  # 한꺼번에 있는 적 최대
static var XP := _env("HH_RULER_XP")
static var _xp_frac := 0.0
static var tells := 0
static var hits := 0
static var in_n := 0
static var out_n := 0


static func _env(k: String) -> float:
	return float(OS.get_environment(k)) if OS.get_environment(k) != "" else 1.0


static func windup(w: float) -> float:
	tells += 1
	return w * WINDUP


static func damage(n: int) -> int:
	hits += 1
	return maxi(roundi(n * DMG), 1) if n > 0 else n


## 물결 졸병 수 (정예·우두머리·쏘는 적은 그대로): 많게는 같은 적을 더, 적게는 고르게 뺀다. 첫 적은 남긴다.
static func wave(list: Array) -> Array:
	in_n += list.size()
	var out := list
	if COUNT > 1.0:
		out = WaveSwarm.expand(list, COUNT)
	elif COUNT < 1.0:
		out = []
		var acc := 0.0
		for d in list:
			if d is EnemyData and WaveSwarm.is_melee_trash(d) and not out.is_empty():
				acc += 1.0 - COUNT
				if acc >= 1.0 - 0.0001:
					acc -= 1.0
					continue
			out.append(d)
	out_n += out.size()
	return out


## 늘린 졸병이 경험치 총량을 안 늘리게 (HH_RULER_XP = 1/졸병 배율): 대형 밖 근접 졸병만, 소수는 쌓아 정수로 준다.
static func xp(e: Enemy, raw: float) -> float:
	if XP == 1.0 or e.formation != null or not WaveSwarm.is_melee_trash(e.data):
		return raw
	_xp_frac += raw * XP
	var v := floorf(_xp_frac + 0.0001)
	_xp_frac -= v
	return v


static func line(s: int) -> String:
	var t := "[ruler] seed %d windup %.2f dmg %.2f count %.2f cap %.2f nudge %s | tells %d hits %d queue %d>%d" % [s, WINDUP, DMG, COUNT, CAP, OS.get_environment("HH_RULER_NUDGE"), tells, hits, in_n, out_n]
	_xp_frac = 0.0; tells = 0; hits = 0; in_n = 0; out_n = 0
	return t
