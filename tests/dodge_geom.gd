class_name DodgeGeom
extends RefCounted
## 피할 틈 기준표 (12-22 메인 '일단 기준부터 잡아') 기하: 봇 없이, 게임의 실제 판정으로 예고 자리를 놓고
## 서 있는 영웅이 걸어서 빠져나가는 거리를 잰다. 게임 값은 바꾸지 않는다 (보고만).
##   놓기: EnemyAttackPhase._aim + EnemyActions.on_windup (제 발밑·사이 자리) 규칙. 다가오는 우두머리는 사거리까지 와서 친다.
##   판정: 주 공격 = EnemyAttackHit.contains, 사격 = SmartMoves.shot_dirs 줄마다 (탄 반지름 + 영웅 22px), 함께 깔린 표시 = BossMark 꼴.
##   걷기: DIRS 방향마다 COARSE px씩 나가다 밖이 되면 반으로 좁혀 첫 밖 자리 (가장 짧은 방향).

## 탄에 맞는 영웅 폭 (RangedTelegraphData.band_hero_radius).
const SHOT_HERO_R := 22.0
const DIRS := 48
const COARSE := 8.0
const REFINE := 6
const MAX_PX := 1600.0
## 걸어 들어가며 치는 깊이 (EnemyAIData.walkup_depth).
const WALKUP_DEPTH := 30.0

static var _cache: Dictionary = {}


## 예고 놓기: 우두머리 boss, 서 있는 영웅 hero. mobile = 우두머리가 다가온다 (멀면 사거리까지 와서 친다).
## 못 미치면 (서 있는 우두머리가 사거리 밖) null.
static func place(d: EnemyAttackData, boss: Vector2, hero: Vector2, mobile: bool = true) -> EnemyAttack:
	var a := EnemyAttack.new(d)
	var dist := boss.distance_to(hero)
	var to_p := hero - boss
	var dir := to_p.normalized() if to_p.length_squared() > 0.01 else Vector2.DOWN
	var b := boss
	if dist > d.trigger_range:
		if not mobile:
			return null
		var walks := d.kind != EnemyAttackData.Kind.SHOOT and d.kind != EnemyAttackData.Kind.SLAM
		var keep := d.trigger_range - (WALKUP_DEPTH if walks else 0.0)  # 걸어 들어가며 치면 사거리보다 한 걸음 안
		b = hero - dir * maxf(keep, 0.0)
	a.target_point = hero
	a.aim_origin = b
	a.aim_dir = dir
	if d.strike_at_self or d.aim_frac < 1.0:
		a.target_point = b.lerp(hero, 0.0 if d.strike_at_self else d.aim_frac)
	return a


## 함께 깔리는 표시 (BossMark.spawn 자리 규칙): 공격 자체 marks, 없으면 줄 공격에 우두머리 빠질 길 막기 (lane).
## STUCK·PATH(판 안 상태가 있어야 놓임)는 뺀다. 표시 하나 = {band, pos, dir, len, w, r}.
static func marks_of(a: EnemyAttack, lane: BossMarkData = null) -> Array:
	var out: Array = []
	var md := a.data.marks
	if md == null and lane and (a.data.kind == EnemyAttackData.Kind.CHARGE or a.data.kind == EnemyAttackData.Kind.THRUST):
		md = lane
	if md == null:
		return out
	var aim := a.aim_dir
	var band := md.shape == BossMarkData.Shape.BAND
	match md.place:
		BossMarkData.Place.FLANKS:
			var mid := a.aim_origin + aim * a.data.length * (md.flank_from + md.flank_to) * 0.5
			var side := aim.orthogonal() * (a.data.width * 0.5 + md.flank_gap + md.band_width * 0.5)
			var blen := a.data.length * (md.flank_to - md.flank_from)
			out.append(_mark(band, mid + side, aim, blen, md))
			out.append(_mark(band, mid - side, aim, blen, md))
		BossMarkData.Place.ACROSS:
			out.append(_mark(band, a.target_point - aim * md.across_offset, aim.orthogonal(), md.band_length, md))
		BossMarkData.Place.AROUND:
			for i in md.count:
				var p := a.target_point + Vector2.from_angle(aim.angle() + TAU * (i + 0.5) / maxi(md.count, 1)) * md.spread
				out.append(_mark(band, p, aim.orthogonal(), md.band_length, md))
	return out


static func _mark(band: bool, pos: Vector2, dir: Vector2, blen: float, md: BossMarkData) -> Dictionary:
	return {"band": band, "pos": pos, "dir": dir, "len": blen, "w": md.band_width, "r": md.radius}


## BossMark.contains와 같은 꼴.
static func mark_has(m: Dictionary, p: Vector2) -> bool:
	var off: Vector2 = p - (m["pos"] as Vector2)
	if bool(m["band"]):
		var dir: Vector2 = m["dir"]
		return absf(off.dot(dir)) <= float(m["len"]) * 0.5 and absf(off.dot(dir.orthogonal())) <= float(m["w"]) * 0.5
	return off.length() <= float(m["r"])


## 사격: 탄 줄마다 (출발점에서 나는 거리 안, 옆으로 탄 반지름 + 영웅 폭 안).
static func in_shots(a: EnemyAttack, p: Vector2) -> bool:
	var reach := MAX_PX if a.data.projectile_to_edge else a.data.projectile_range
	var half := a.data.projectile_radius + SHOT_HERO_R
	for dir: Vector2 in SmartMoves.shot_dirs(a):
		var off := p - a.aim_origin
		var along := off.dot(dir)
		if along >= 0.0 and along <= reach and absf(off.dot(dir.orthogonal())) <= half:
			return true
	return false


## 이 자리가 맞는 자리인가 (주 공격 + 표시).
static func hit(a: EnemyAttack, marks: Array, p: Vector2) -> bool:
	if a.data.kind == EnemyAttackData.Kind.SHOOT:
		if in_shots(a, p):
			return true
	elif EnemyAttackHit.contains(a, p):
		return true
	for m in marks:
		if mark_has(m, p):
			return true
	return false


## 서 있는 자리 hero에서 걸어 나가는 가장 짧은 거리(px). 0 = 이미 밖 (닿지 않음), INF = MAX_PX 안에 밖이 없음.
static func exit_px(a: EnemyAttack, marks: Array, hero: Vector2) -> float:
	if not hit(a, marks, hero):
		return 0.0
	var best := INF
	for i in DIRS:
		var dir := Vector2.from_angle(TAU * i / DIRS)
		var s := COARSE
		while s <= MAX_PX and s - COARSE < best:  # 이 걸음 안에 더 짧은 밖이 있을 수 있다 (걸음 끝이 best를 넘어도 본다)
			if not hit(a, marks, hero + dir * s):
				var lo := s - COARSE
				var hi := s
				for _k in REFINE:
					var mid := (lo + hi) * 0.5
					if hit(a, marks, hero + dir * mid):
						lo = mid
					else:
						hi = mid
				best = minf(best, hi)
				break
			s += COARSE
	return best


## 같은 꼴·같은 자리는 한 번만 잰다 (난이도 사본은 꼴이 같다).
static func exit_cached(d: EnemyAttackData, dist: float, mobile: bool, lane: BossMarkData) -> float:
	var key := "%d|%.1f|%.1f|%.1f|%.1f|%.1f|%.1f|%.2f|%s|%s|%d|%.1f|%.1f|%d|%.1f|%d|%s" % [d.kind, d.radius, d.ring_inner, d.angle_degrees,
		d.length, d.width, d.trigger_range, d.aim_frac, d.strike_at_self, mobile, d.shot_count, d.shot_spread, d.projectile_radius,
		d.marks.get_instance_id() if d.marks else 0, dist, lane.get_instance_id() if lane else 0, d.projectile_to_edge] + "|%.1f|%.0f|%.0f" % [d.back_px(), d.band_tilt_deg, d.band_ahead]
	if _cache.has(key):
		return float(_cache[key])
	var hero := Vector2(dist, 0.0)
	var a := place(d, Vector2.ZERO, hero, mobile)
	var px := 0.0 if a == null else exit_px(a, marks_of(a, lane), hero)
	_cache[key] = px
	return px


## 걸어 나가는 시간(초): 거리 / 걷기 빠르기 + 출발 가속 절반 (HeroData.move_accel_time, 고르게 붙는다고 보고).
static func exit_time(px: float, speed: float, accel: float = 0.0) -> float:
	if px <= 0.0:
		return 0.0
	if is_inf(px):
		return INF
	return px / maxf(speed, 1.0) + accel * 0.5


## 치면서 피하기 (12-22 메인): 예고를 알아챈 순간 손 평타를 막 휘둘렀다 (가장 나쁜 때) — 처음 slow_t초는 slow_m배로 걷고
## (Player.slow_for, auto_attack.gd manual_strike), 그 뒤 제 빠르기. 출발 가속 절반은 같게 더한다.
static func exit_time_hitting(px: float, speed: float, accel: float, slow_t: float, slow_m: float) -> float:
	if px <= 0.0 or slow_t <= 0.0 or slow_m >= 1.0:
		return exit_time(px, speed, accel)
	if is_inf(px):
		return INF
	var v := maxf(speed, 1.0)
	var slow_px := v * slow_m * slow_t
	var t := px / (v * slow_m) if px <= slow_px else slow_t + (px - slow_px) / v
	return t + accel * 0.5


## 피할 틈 = 예고 − 반응 − 걸어 나가는 시간.
static func margin(windup: float, reaction: float, exit_s: float) -> float:
	return windup - reaction - exit_s
