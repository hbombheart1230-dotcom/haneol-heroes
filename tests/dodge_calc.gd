class_name DodgeCalc
extends RefCounted
## 피할 틈 기준표 셈 (순수, 봇 없음): 공격 고리마다 예고·걸어 나가는 시간·피할 틈(반응 셋)·피해, 그리고 묶음 넷
## (피할 틈 평균·최저, 내닫기가 꼭 필요한 몫과 충전 대비, 몇 대에 쓰러지나, 10초당 닿는 공격 수).
## 고르기 몫: BossPatternPicker.pick을 고정 씨앗으로 PICKS번 돌려 센다 (min_range·같은 꼴 연속 금지·다시 쓰기 기다림 포함).
## 비율(초당): 체력 구간 몫 × 그 구간 고르기 몫 / 평균 한 바퀴 (예고 + max(회복, 쿨 또는 이어치기 틈)). 필살 사슬은 따로 (체력 줄에 걸려 초당 몫 없음).

const REACTIONS := [0.25, 0.35, 0.5]
const PICKS := 600
const MAX_LINKS := 8


## 공격 이름 (기술 이름 → 뽑기 이름 → 하위 리소스 id → 동작 이름).
static func label(d: EnemyAttackData) -> String:
	for s in [d.move_name, d.draw_name, d.resource_scene_unique_id, String(d.anim)]:
		if String(s) != "":
			return String(s).replace(" ", "_")
	return "kind%d" % d.kind


## 사슬 고리 (이어치기). 맞았을 때만 잇는 고리(follow_if_hit) 다음은 영웅이 피하므로 뺀다.
static func chain(root: EnemyAttackData) -> Array:
	var out: Array = []
	var x := root
	while x and out.size() < MAX_LINKS and not out.has(x):
		out.append(x)
		if x.follow_if_hit:
			break
		x = x.follow_up
	return out


## 한 사슬 한 바퀴 시간 (예고 + 기다림).
static func cycle(links: Array, diff: int) -> float:
	var s := 0.0
	for i in links.size():
		var d: EnemyAttackData = links[i]
		var nxt := i + 1 < links.size()
		s += TellShowData.get_default().windup_for(d, diff) + maxf(d.recovery, d.follow_gap if nxt else maxf(d.cooldown, d.miss_recovery))
	return s


## 고르기 몫 {공격: 몫} (BossPatternPicker, 고르지 않는 적은 차례대로 = 고르게). 중장은 게임처럼 pick_fresh (BossStaging의 FRESH_HEAD),
## 우두머리는 pick — 12-25까지 중장도 pick으로 세어 몫이 틀렸다.
static func weights(e: EnemyData, list: Array, dist: float, diff: int) -> Dictionary:
	var out := {}
	if list.is_empty():
		return out
	if e.boss_feel == null or not e.boss_feel.pick_by_range:
		for a in list:
			out[a] = float(out.get(a, 0.0)) + 1.0 / list.size()
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := -1
	var used := {}
	var now := 0.0
	var head: EnemyAttackData = null
	var stop := e.preferred_range + EnemySteer.RANGE_BAND if e.preferred_range > 0.0 else 0.0
	for i in PICKS:
		var a := BossPatternPicker.pick(list, last, dist, rng.randf(), used, now) if e.is_boss or head == null \
				else BossPatternPicker.pick_fresh(list, last, head, dist, rng.randf(), stop, used, now)
		head = a
		if a == null:
			break
		out[a] = float(out.get(a, 0.0)) + 1.0 / PICKS
		var links := chain(a)
		for x: EnemyAttackData in links:
			if x.reuse_after > 0.0:
				used[BossPatternPicker.key_of(x)] = now
		last = BossPatternPicker.shape_of(links.back())
		now += cycle(links, diff)
	return out


## 큰 한 방 (BigHit.damage, 적 노드 없이): 적장 몫 → 큰 한 방 띠 → 데이터 피해.
static func big_hit(e: EnemyData, d: EnemyAttackData, hp: int, mode: int) -> int:
	var applies := e.is_boss or e.boss_feel != null or e.is_elite
	var band := float(d.get_meta(&"band_damage", 1.0))
	if d.has_meta(CommanderKit.FRAC) and applies:
		return maxi(roundi(hp * CommanderThreatData.frac_at(d.get_meta(CommanderKit.FRAC), mode) * band), 1)
	var bd := BigHit.DATA
	var base := int(d.get_meta(&"damage_base", d.damage))
	if bd == null or base < bd.min_damage or d.kind == EnemyAttackData.Kind.SHOOT or not applies:
		return d.damage
	var t := clampf(float(base - bd.min_damage) / maxf(float(bd.top_damage - bd.min_damage), 1.0), 0.0, 1.0)
	var frac := lerpf(BigHit._at(bd.frac_low_by_level, mode), BigHit._at(bd.frac_high_by_level, mode), t) * band
	return maxi(d.damage, roundi(hp * frac))


## 공격 피해 (BossFrame.hit_damage, 적 노드 없이). pilsal = 필살 사슬 고리.
static func damage(e: EnemyData, d: EnemyAttackData, hp: int, mode: int, pilsal: bool) -> int:
	var f := e.boss_feel.frame if e.boss_feel else null
	if f == null:
		return big_hit(e, d, hp, mode)
	var band := float(d.get_meta(&"band_damage", 1.0))
	if pilsal:
		return roundi(hp * BossFrame.chain_frac(f, d) * BossFrame.level_mult(f, mode))
	if d.frame_hp_frac > 0.0:
		return maxi(d.damage, roundi(hp * d.frame_hp_frac * band))
	if f.big_hit_frac > 0.0 and BigHit.is_big(d):
		return maxi(d.damage, roundi(hp * f.big_hit_frac * band))
	return d.damage


## 양옆 띠가 깔리는 공격인가: 제 표시가 양옆 띠(FLANKS)거나, 제 표시 없이 우두머리의 빠질 길 막기가 붙는다 (BossMark.marks_for와 같은 차례).
static func has_flanks(e: EnemyData, d: EnemyAttackData) -> bool:
	var m := d.marks if d.marks else BossMark.flanks_for(e.boss_feel, d)
	return m != null and m.place == BossMarkData.Place.FLANKS


## 가운데가 처음부터 보이는 공격인가 (TellShowData.middle_told와 같은 규칙): 양옆 띠, 또는 둘레 원이 깔리고 가운데도 친다.
static func has_beside(e: EnemyData, d: EnemyAttackData) -> bool:
	return has_flanks(e, d) or (d.marks != null and d.marks.place in [BossMarkData.Place.AROUND, BossMarkData.Place.AHEAD] and (d.kind != EnemyAttackData.Kind.SLAM or d.radius > 0.0))


## 바닥 예고 보이기 (TellShowData): now = 내내, late = 맞기 late_window초 전부터만, none = 바닥 없음 (몸짓·소리만).
static func floor_mode(d: EnemyAttackData, diff: int, told := false) -> String:
	if told:
		return "now"  # 곁에 표시가 깔리면 가운데도 처음부터 (TellShowData.middle_told)
	var ts := TellShowData.get_default()
	var m := ts.mode_for(diff)
	if m == TellShowData.Mode.LATE and not ts.keeps_floor(d):
		return "late"
	if m == TellShowData.Mode.NONE and not ts.keeps_floor(d):
		return "none"
	return "now"


## 한 고리 줄. idx = 사슬 안 차례 (0 = 머리).
static func row(e: EnemyData, d: EnemyAttackData, hero: HeroData, diff: int, dist: float, idx: int, pilsal: bool) -> Dictionary:
	var w := TellShowData.get_default().windup_for(d, diff)
	if idx == 0 and d.kind != EnemyAttackData.Kind.SHOOT and e.boss_feel and e.boss_feel.frame:
		w += d.late_hold  # 늦게 치기 (BossFrameRead.late, 사슬 머리만)
	if d.leap and d.leap_behind_px <= 0.0:
		w = minf(w, d.leap_lock)  # 그림자가 따라오다 끝 leap_lock초만 멈춤
	var mob := DodgeBuild.mobile(e)
	var px := DodgeGeom.exit_cached(d, dist, mob, BossMark.flanks_for(e.boss_feel, d))  # 게임과 같은 규칙 (no_lane_flanks면 없음)
	if d.kind == EnemyAttackData.Kind.SHOOT:
		w += dist / maxf(d.projectile_speed, 1.0)  # 탄이 날아오는 시간
	var t := DodgeGeom.exit_time(px, hero.move_speed, hero.move_accel_time)
	var sl := swing_slow(hero)
	var th := DodgeGeom.exit_time_hitting(px, hero.move_speed, hero.move_accel_time, sl.x, sl.y)
	var m: Array[float] = []
	var mh: Array[float] = []
	for r in REACTIONS:
		m.append(maxf(DodgeGeom.margin(w, r, t), -9.99))
		mh.append(maxf(DodgeGeom.margin(w, r, th), -9.99))
	var dmg := damage(e, d, hero.max_hp, diff, pilsal)
	return {"name": label(d), "idx": idx, "kind": d.kind, "windup": w, "px": px, "exit": t, "m": m, "m_hit": mh, "exit_hit": th, "dmg": dmg,
		"hits": ceili(float(hero.max_hp) / maxf(dmg, 1.0)), "threat": px > 0.0 and dmg > 0, "floor": floor_mode(d, diff, has_beside(e, d)),
		"min_range": d.min_range, "marks": d.marks != null, "draw": d.draw_name != "", "rate": 0.0, "pilsal": pilsal,
		"repeat": d.chain_repeat}


## 손 평타 느려짐 (초, 배): 던지는 탭(kit.ranged_taps, 세종)은 slow_for를 부르지 않는다 (auto_attack.gd manual_strike).
static func swing_slow(hero: HeroData) -> Vector2:
	if hero.kit and hero.kit.ranged_taps:
		return Vector2(0.0, 1.0)
	var at := hero.attack if hero.attack else BasicAttackData.new()
	return Vector2(at.swing_slow_time, at.swing_move_mult)


## 체력 구간 목록 spans ([{span, list}])의 줄들 (같은 줄은 비율을 더함).
static func rows_for(e: EnemyData, spans: Array, hero: HeroData, diff: int, dist: float) -> Array:
	var total := 0.0
	for s in spans:
		total += float(s["span"])
	var by_key := {}
	var out: Array = []
	for s in spans:
		var list: Array = s["list"]
		var w := weights(e, list, dist, diff)
		var mean := 0.0
		for a in w:
			mean += float(w[a]) * cycle(chain(a), diff)
		if mean <= 0.0:
			continue
		for a in w:
			var rate := float(s["span"]) / maxf(total, 0.001) * float(w[a]) / mean
			var links := chain(a)
			for i in links.size():
				var r := row(e, links[i], hero, diff, dist, i, false)
				r["root"] = label(a)
				var key := "%s|%s|%d|%.2f|%.0f|%d" % [r["root"], r["name"], i, r["windup"], r["px"], r["dmg"]]
				if by_key.has(key):
					by_key[key]["rate"] = float(by_key[key]["rate"]) + rate
				else:
					r["rate"] = rate
					by_key[key] = r
					out.append(r)
	return out


## 제 박자: 체력 구간 몫으로 고른 공격 한 바퀴 평균 (예고 + 기다림, 초).
static func beat(e: EnemyData, spans: Array, dist: float, diff: int) -> float:
	var total := 0.0
	var s := 0.0
	for sp in spans:
		var w := weights(e, sp["list"], dist, diff)
		var mean := 0.0
		for a in w:
			mean += float(w[a]) * cycle(chain(a), diff)
		s += float(sp["span"]) * mean
		total += float(sp["span"])
	return s / total if total > 0.0 else 0.0


## 필살 사슬 줄 (boss_feel.big_beat).
static func pilsal_rows(e: EnemyData, hero: HeroData, diff: int, dist: float) -> Array:
	var out: Array = []
	var bb := e.boss_feel.big_beat if e.boss_feel else null
	if bb == null or bb.attack == null:
		return out
	var links := chain(bb.attack)
	for i in links.size():
		var r := row(e, links[i], hero, diff, dist, i, true)
		r["root"] = "pilsal"
		out.append(r)
	return out


## 묶음 넷. rows는 rows_for 결과, prow는 필살 줄.
static func summary(rows: Array, prow: Array, hero: HeroData, key := "m") -> Dictionary:
	var s := {"mean": [0.0, 0.0, 0.0], "min": [INF, INF, INF], "need": [0.0, 0.0, 0.0], "n": 0}
	var rate := 0.0
	var hits := 0.0
	var hits_min := 999
	var late := 0.0
	var burst := {}
	for r in rows:
		if not bool(r["threat"]):
			continue
		var k := float(r["rate"])
		rate += k
		s["n"] = int(s["n"]) + 1
		hits += k * int(r["hits"])
		hits_min = mini(hits_min, int(r["hits"]))
		if r["floor"] != "now":
			late += k
		for j in REACTIONS.size():
			var m: float = r[key][j]
			s["mean"][j] += k * m
			s["min"][j] = minf(s["min"][j], m)
			if m < 0.0:
				s["need"][j] += k
				if j == 1:
					burst[r["root"]] = int(burst.get(r["root"], 0)) + 1
	for j in REACTIONS.size():
		s["mean"][j] = s["mean"][j] / rate if rate > 0.0 else NAN
		if is_inf(s["min"][j]):
			s["min"][j] = NAN
	s["need_share"] = [0.0, 0.0, 0.0]
	for j in REACTIONS.size():
		s["need_share"][j] = s["need"][j] / rate if rate > 0.0 else 0.0
	s["dash_vs_recharge"] = float(s["need"][1]) * hero.dash_recharge_time  # 1 넘으면 충전보다 자주 내닫아야 함
	var b := 0
	for k in burst:
		b = maxi(b, int(burst[k]))
	s["burst"] = b
	s["hits"] = hits / rate if rate > 0.0 else NAN
	s["hits_min"] = hits_min
	s["threats_10s"] = rate * 10.0
	s["late_share"] = late / rate if rate > 0.0 else 0.0
	var pm := INF
	var pneed := 0
	var phits := 999
	for r in prow:
		if bool(r["threat"]):
			pm = minf(pm, float(r["m"][1]))
			pneed += 1 if float(r["m"][1]) < 0.0 else 0
			phits = mini(phits, int(r["hits"]))
	s["pilsal"] = "%s dash=%d/%d hits_min=%d" % ["na" if is_inf(pm) else "%.2f" % pm, pneed, prow.size(), phits]
	return s


static func fmt(s: Dictionary) -> String:
	var mm := ""
	for j in REACTIONS.size():
		mm += " m%02d=%.2f/%.2f" % [roundi(REACTIONS[j] * 100), s["mean"][j], s["min"][j]]
	return "%s dash_need=%.2f/%.2f/%.2f dash_vs_recharge=%.2f burst=%d hits_to_down=%.1f/%d threats_10s=%.1f n_threat=%d floor_late=%.2f pilsal_m35=%s" % [
		mm, s["need_share"][0], s["need_share"][1], s["need_share"][2], s["dash_vs_recharge"], s["burst"], s["hits"], s["hits_min"],
		s["threats_10s"], s["n"], s["late_share"], s["pilsal"]]


static func fmt_row(r: Dictionary) -> String:
	var fl := ""
	for f in ["marks", "draw", "pilsal", "repeat"]:
		if bool(r[f]):
			fl += "," + f
	if float(r["min_range"]) > 0.0:
		fl += ",min_range%d" % int(r["min_range"])
	return "root=%s atk=%s idx=%d kind=%d windup=%.2f exit_px=%.0f exit_s=%.2f m25=%.2f m35=%.2f m50=%.2f dmg=%d hits=%d rate10=%.2f floor=%s flags=%s" % [
		r["root"], r["name"], r["idx"], r["kind"], r["windup"], minf(float(r["px"]), 9999.0), minf(float(r["exit"]), 99.0),
		r["m"][0], r["m"][1], r["m"][2], r["dmg"], r["hits"], float(r["rate"]) * 10.0, r["floor"], fl.trim_prefix(",")]
